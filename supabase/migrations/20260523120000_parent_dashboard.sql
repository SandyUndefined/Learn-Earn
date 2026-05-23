create table if not exists public.parent_controls (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.users(id) on delete cascade,
  child_id uuid not null references public.users(id) on delete cascade,
  daily_session_limit_minutes integer not null default 30,
  notifications_enabled boolean not null default true,
  weekly_goal_lessons integer not null default 5,
  quiz_accuracy_goal numeric(4,3) not null default 0.800,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint parent_controls_unique unique (parent_id, child_id),
  constraint parent_controls_limit_range check (
    daily_session_limit_minutes between 10 and 120
  ),
  constraint parent_controls_goal_range check (
    weekly_goal_lessons between 1 and 20
    and quiz_accuracy_goal >= 0.5
    and quiz_accuracy_goal <= 1
  )
);

create index if not exists parent_controls_child_id_idx
on public.parent_controls(child_id);

create trigger set_parent_controls_updated_at
before update on public.parent_controls
for each row execute function public.set_updated_at();

create table if not exists public.weekly_reports (
  id uuid primary key default gen_random_uuid(),
  child_id uuid not null references public.users(id) on delete cascade,
  week_start date not null,
  week_label text not null default '',
  lessons_completed integer not null default 0,
  quiz_accuracy numeric(4,3) not null default 0,
  minutes_learned integer not null default 0,
  streak_days integer not null default 0,
  strengths text[] not null default '{}',
  weaknesses text[] not null default '{}',
  parent_summary text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint weekly_reports_unique unique (child_id, week_start),
  constraint weekly_reports_non_negative check (
    lessons_completed >= 0
    and minutes_learned >= 0
    and streak_days >= 0
    and quiz_accuracy >= 0
    and quiz_accuracy <= 1
  )
);

create index if not exists weekly_reports_child_id_week_start_idx
on public.weekly_reports(child_id, week_start desc);

create trigger set_weekly_reports_updated_at
before update on public.weekly_reports
for each row execute function public.set_updated_at();

create or replace function public.refresh_weekly_report(
  p_child_id uuid,
  p_week_start date default date_trunc('week', current_date)::date
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  report_id uuid;
  lesson_count integer;
  avg_quiz numeric(4,3);
  minutes_count integer;
  streak_count integer;
begin
  select count(*)
  into lesson_count
  from public.lesson_progress
  where user_id = p_child_id
    and completed_at >= p_week_start
    and completed_at < p_week_start + 7;

  select coalesce(avg(quiz_score), 0)::numeric(4,3)
  into avg_quiz
  from public.lesson_progress
  where user_id = p_child_id
    and last_activity_at >= p_week_start
    and last_activity_at < p_week_start + 7;

  select coalesce(sum(duration_seconds), 0)::integer / 60
  into minutes_count
  from public.game_sessions
  where user_id = p_child_id
    and started_at >= p_week_start
    and started_at < p_week_start + 7;

  select coalesce(current_count, 0)
  into streak_count
  from public.streaks
  where user_id = p_child_id;

  insert into public.weekly_reports (
    child_id,
    week_start,
    week_label,
    lessons_completed,
    quiz_accuracy,
    minutes_learned,
    streak_days,
    strengths,
    weaknesses,
    parent_summary
  )
  values (
    p_child_id,
    p_week_start,
    'Week of ' || to_char(p_week_start, 'Mon DD'),
    coalesce(lesson_count, 0),
    coalesce(avg_quiz, 0),
    coalesce(minutes_count, 0),
    coalesce(streak_count, 0),
    case
      when coalesce(avg_quiz, 0) >= 0.8 then array['Quiz accuracy', 'Concept recall']
      else array['Learning consistency']
    end,
    case
      when coalesce(avg_quiz, 0) < 0.8 then array['Quiz confidence', 'Review weak topics']
      else array['Maintain weekly goal']
    end,
    'Review weekly goals and celebrate consistent effort.'
  )
  on conflict (child_id, week_start) do update set
    lessons_completed = excluded.lessons_completed,
    quiz_accuracy = excluded.quiz_accuracy,
    minutes_learned = excluded.minutes_learned,
    streak_days = excluded.streak_days,
    strengths = excluded.strengths,
    weaknesses = excluded.weaknesses,
    parent_summary = excluded.parent_summary,
    updated_at = now()
  returning id into report_id;

  return report_id;
end;
$$;

revoke all on function public.refresh_weekly_report(uuid, date)
from public, anon, authenticated;
grant execute on function public.refresh_weekly_report(uuid, date)
to service_role;

alter table public.parent_controls enable row level security;
alter table public.weekly_reports enable row level security;

create policy "Parents can read controls for linked children"
on public.parent_controls for select
to authenticated
using (
  parent_id = auth.uid()
  or public.is_parent_of(child_id)
  or public.is_admin()
);

create policy "Parents can manage controls for linked children"
on public.parent_controls for all
to authenticated
using (
  parent_id = auth.uid()
  and public.is_parent_of(child_id)
)
with check (
  parent_id = auth.uid()
  and public.is_parent_of(child_id)
);

create policy "Parents can read weekly reports for linked children"
on public.weekly_reports for select
to authenticated
using (public.is_parent_of(child_id) or public.is_admin());

revoke all on table public.parent_controls from anon, authenticated;
grant select, insert, update on table public.parent_controls to authenticated;

revoke all on table public.weekly_reports from anon, authenticated;
grant select on table public.weekly_reports to authenticated;
