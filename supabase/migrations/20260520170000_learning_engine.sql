do $$
begin
  create type public.lesson_difficulty as enum ('beginner', 'intermediate', 'advanced');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.lesson_content_type as enum ('story', 'flashcard', 'interactive');
exception
  when duplicate_object then null;
end $$;

alter table public.lessons
add column if not exists difficulty public.lesson_difficulty not null default 'beginner',
add column if not exists estimated_minutes integer not null default 5,
add column if not exists recommendation_tags text[] not null default '{}',
add column if not exists created_by uuid references public.users(id) on delete set null,
add column if not exists published_at timestamptz,
add constraint lessons_estimated_minutes_positive check (estimated_minutes > 0);

create table if not exists public.lesson_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  completed_block_ids text[] not null default '{}',
  quiz_score numeric(4,3) not null default 0,
  started_at timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),
  completed_at timestamptz,
  xp_awarded integer not null default 0,
  coins_awarded integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint lesson_progress_unique unique (user_id, lesson_id),
  constraint lesson_progress_score_range check (quiz_score >= 0 and quiz_score <= 1),
  constraint lesson_progress_rewards_non_negative check (xp_awarded >= 0 and coins_awarded >= 0)
);

create index if not exists lesson_progress_user_id_last_activity_idx
on public.lesson_progress(user_id, last_activity_at desc);

create trigger set_lesson_progress_updated_at
before update on public.lesson_progress
for each row execute function public.set_updated_at();

create table if not exists public.cms_events (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.users(id) on delete set null,
  entity_type text not null,
  entity_id uuid not null,
  action text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists cms_events_entity_idx
on public.cms_events(entity_type, entity_id, created_at desc);

insert into public.lessons (
  slug,
  title,
  module,
  summary,
  difficulty,
  estimated_minutes,
  xp_reward,
  coin_reward,
  sort_order,
  is_published,
  published_at,
  content
)
values
  (
    'needs-vs-wants',
    'Needs vs Wants',
    'money-basics',
    'Help a character choose what matters first.',
    'beginner',
    5,
    25,
    6,
    1,
    true,
    now(),
    jsonb_build_object(
      'blocks',
      jsonb_build_array(
        jsonb_build_object(
          'id', 'story-1',
          'type', 'story',
          'title', 'Mira at the Market',
          'body', 'Mira has Rs. 200. She needs lunch and wants a new sticker pack. Her goal is to save Rs. 50 today.'
        ),
        jsonb_build_object(
          'id', 'flashcard-1',
          'type', 'flashcard',
          'title', 'Need',
          'body', 'A need is something important for health, safety, or school.'
        ),
        jsonb_build_object(
          'id', 'choice-1',
          'type', 'interactive',
          'title', 'Make the Choice',
          'body', 'Choose lunch first, then decide if the sticker pack still fits the budget.',
          'prompt', 'What should Mira buy first?',
          'options', jsonb_build_array('Lunch', 'Sticker pack', 'Nothing')
        )
      )
    )
  ),
  (
    'upi-safety',
    'UPI Safety Signals',
    'smart-spending',
    'Spot safe and unsafe payment requests.',
    'intermediate',
    6,
    30,
    8,
    2,
    true,
    now(),
    jsonb_build_object(
      'blocks',
      jsonb_build_array(
        jsonb_build_object(
          'id', 'story-1',
          'type', 'story',
          'title', 'The Surprise Message',
          'body', 'A message says Kabir won a prize and must share a payment PIN. Kabir pauses and asks a parent.'
        ),
        jsonb_build_object(
          'id', 'flashcard-1',
          'type', 'flashcard',
          'title', 'Payment PIN',
          'body', 'A payment PIN is private. Never share it in chat, calls, or forms.'
        ),
        jsonb_build_object(
          'id', 'choice-1',
          'type', 'interactive',
          'title', 'Safety Check',
          'body', 'A real payment app will not ask for your PIN to receive money.',
          'prompt', 'What should Kabir do?',
          'options', jsonb_build_array('Share the PIN', 'Ask a parent', 'Forward the message')
        )
      )
    )
  )
on conflict (slug) do update set
  title = excluded.title,
  module = excluded.module,
  summary = excluded.summary,
  difficulty = excluded.difficulty,
  estimated_minutes = excluded.estimated_minutes,
  xp_reward = excluded.xp_reward,
  coin_reward = excluded.coin_reward,
  sort_order = excluded.sort_order,
  is_published = excluded.is_published,
  published_at = excluded.published_at,
  content = excluded.content,
  updated_at = now();

with lesson as (
  select id, slug from public.lessons where slug in ('needs-vs-wants', 'upi-safety')
)
insert into public.quizzes (lesson_id, prompt, options, xp_reward, coin_reward, is_active)
select
  lesson.id,
  case
    when lesson.slug = 'upi-safety' then 'What should you do if someone asks for a UPI PIN?'
    else 'Which item is most likely a need?'
  end,
  case
    when lesson.slug = 'upi-safety' then jsonb_build_array('Share it fast', 'Keep it private', 'Post it online')
    else jsonb_build_array('School notebook', 'Extra toy', 'Game skin')
  end,
  10,
  2,
  true
from lesson
where not exists (
  select 1 from public.quizzes existing where existing.lesson_id = lesson.id
);

with quiz as (
  select quizzes.id, lessons.slug
  from public.quizzes
  join public.lessons on lessons.id = quizzes.lesson_id
  where lessons.slug in ('needs-vs-wants', 'upi-safety')
)
insert into public.quiz_answers (quiz_id, correct_option, explanation)
select
  quiz.id,
  case when quiz.slug = 'upi-safety' then 1 else 0 end,
  case
    when quiz.slug = 'upi-safety' then 'A UPI PIN should stay private.'
    else 'A notebook supports schoolwork, so it is a need.'
  end
from quiz
on conflict (quiz_id) do update set
  correct_option = excluded.correct_option,
  explanation = excluded.explanation,
  updated_at = now();

alter table public.lesson_progress enable row level security;
alter table public.cms_events enable row level security;

create policy "Users and parents can read lesson progress"
on public.lesson_progress for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Only admins can read cms events"
on public.cms_events for select
to authenticated
using (public.is_admin());

create policy "Admins can insert cms events"
on public.cms_events for insert
to authenticated
with check (public.is_admin());

revoke all on table public.lesson_progress from anon, authenticated;
grant select on table public.lesson_progress to authenticated;

revoke all on table public.cms_events from anon, authenticated;
grant select, insert on table public.cms_events to authenticated;
