create extension if not exists "pgcrypto";

do $$
begin
  create type public.user_role as enum ('child', 'parent', 'admin');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.age_band as enum ('under_13', 'teen', 'adult', 'unknown');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.consent_status as enum ('pending', 'granted', 'revoked');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.session_status as enum ('started', 'completed', 'abandoned');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.reward_source as enum ('lesson', 'quiz', 'game', 'streak', 'admin');
exception
  when duplicate_object then null;
end $$;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role public.user_role not null default 'child',
  age_band public.age_band not null default 'unknown',
  country_code char(2) not null default 'IN',
  avatar_key text,
  parental_consent_status public.consent_status not null default 'pending',
  consented_by uuid references auth.users(id) on delete set null,
  consented_at timestamptz,
  last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint users_display_name_length check (char_length(display_name) <= 80),
  constraint users_country_code_format check (country_code ~ '^[A-Z]{2}$'),
  constraint users_consent_pair check (
    (parental_consent_status = 'granted' and consented_by is not null and consented_at is not null)
    or parental_consent_status <> 'granted'
  )
);

create trigger set_users_updated_at
before update on public.users
for each row execute function public.set_updated_at();

create table if not exists public.parent_child_relations (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.users(id) on delete cascade,
  child_id uuid not null references public.users(id) on delete cascade,
  status public.consent_status not null default 'pending',
  consent_token_hash text,
  consent_requested_at timestamptz not null default now(),
  consent_granted_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint parent_child_distinct check (parent_id <> child_id),
  constraint parent_child_unique unique (parent_id, child_id),
  constraint parent_child_granted_timestamp check (
    (status = 'granted' and consent_granted_at is not null)
    or status <> 'granted'
  )
);

create index if not exists parent_child_relations_child_id_idx
on public.parent_child_relations(child_id);

create trigger set_parent_child_relations_updated_at
before update on public.parent_child_relations
for each row execute function public.set_updated_at();

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  module text not null,
  summary text not null default '',
  age_min smallint not null default 9,
  age_max smallint not null default 13,
  xp_reward integer not null default 20,
  coin_reward integer not null default 5,
  sort_order integer not null default 0,
  is_published boolean not null default false,
  content jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint lessons_age_range check (age_min >= 0 and age_max >= age_min),
  constraint lessons_rewards_non_negative check (xp_reward >= 0 and coin_reward >= 0)
);

create trigger set_lessons_updated_at
before update on public.lessons
for each row execute function public.set_updated_at();

create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  prompt text not null,
  options jsonb not null,
  xp_reward integer not null default 15,
  coin_reward integer not null default 3,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint quizzes_options_array check (jsonb_typeof(options) = 'array'),
  constraint quizzes_rewards_non_negative check (xp_reward >= 0 and coin_reward >= 0)
);

create trigger set_quizzes_updated_at
before update on public.quizzes
for each row execute function public.set_updated_at();

create table if not exists public.quiz_answers (
  quiz_id uuid primary key references public.quizzes(id) on delete cascade,
  correct_option smallint not null,
  explanation text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint quiz_answers_correct_option_range check (correct_option >= 0)
);

create trigger set_quiz_answers_updated_at
before update on public.quiz_answers
for each row execute function public.set_updated_at();

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  selected_option smallint not null,
  is_correct boolean not null,
  xp_awarded integer not null default 0,
  coins_awarded integer not null default 0,
  created_at timestamptz not null default now(),
  constraint quiz_attempt_rewards_non_negative check (xp_awarded >= 0 and coins_awarded >= 0)
);

create index if not exists quiz_attempts_user_id_created_at_idx
on public.quiz_attempts(user_id, created_at desc);

create table if not exists public.achievements (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title text not null,
  description text not null,
  badge_icon text not null default 'workspace_premium',
  xp_threshold integer,
  coin_threshold integer,
  streak_threshold integer,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_achievements_updated_at
before update on public.achievements
for each row execute function public.set_updated_at();

create table if not exists public.user_achievements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  achievement_id uuid not null references public.achievements(id) on delete cascade,
  awarded_at timestamptz not null default now(),
  metadata jsonb not null default '{}'::jsonb,
  constraint user_achievements_unique unique (user_id, achievement_id)
);

create table if not exists public.wallets (
  user_id uuid primary key references public.users(id) on delete cascade,
  coin_balance integer not null default 0,
  lifetime_coins integer not null default 0,
  lifetime_xp integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint wallets_non_negative check (
    coin_balance >= 0 and lifetime_coins >= 0 and lifetime_xp >= 0
  )
);

create trigger set_wallets_updated_at
before update on public.wallets
for each row execute function public.set_updated_at();

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  source public.reward_source not null,
  source_id uuid,
  xp_delta integer not null default 0,
  coin_delta integer not null default 0,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint wallet_transactions_idempotent_source unique (user_id, source, source_id),
  constraint wallet_transactions_non_negative_rewards check (xp_delta >= 0 and coin_delta >= 0)
);

create index if not exists wallet_transactions_user_id_created_at_idx
on public.wallet_transactions(user_id, created_at desc);

create table if not exists public.streaks (
  user_id uuid primary key references public.users(id) on delete cascade,
  current_count integer not null default 0,
  longest_count integer not null default 0,
  last_activity_on date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint streaks_non_negative check (current_count >= 0 and longest_count >= 0)
);

create trigger set_streaks_updated_at
before update on public.streaks
for each row execute function public.set_updated_at();

create table if not exists public.game_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  game_type text not null,
  status public.session_status not null default 'started',
  score integer not null default 0,
  duration_seconds integer not null default 0,
  xp_awarded integer not null default 0,
  coins_awarded integer not null default 0,
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint game_sessions_non_negative check (
    score >= 0
    and duration_seconds >= 0
    and xp_awarded >= 0
    and coins_awarded >= 0
  )
);

create index if not exists game_sessions_user_id_started_at_idx
on public.game_sessions(user_id, started_at desc);

create trigger set_game_sessions_updated_at
before update on public.game_sessions
for each row execute function public.set_updated_at();

create table if not exists public.leaderboards (
  id uuid primary key default gen_random_uuid(),
  period text not null,
  scope text not null default 'global',
  user_id uuid not null references public.users(id) on delete cascade,
  xp integer not null default 0,
  coins integer not null default 0,
  rank integer not null,
  generated_at timestamptz not null default now(),
  constraint leaderboards_unique_rank unique (period, scope, rank),
  constraint leaderboards_unique_user unique (period, scope, user_id),
  constraint leaderboards_non_negative check (xp >= 0 and coins >= 0 and rank > 0)
);

create or replace function public.current_user_role()
returns public.user_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.users where id = auth.uid()
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_user_role() = 'admin', false)
$$;

create or replace function public.is_parent_of(child uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.parent_child_relations relation
    where relation.parent_id = auth.uid()
      and relation.child_id = child
      and relation.status = 'granted'
      and relation.revoked_at is null
  )
$$;

create or replace function public.is_parent_of_user_id(child_id_text text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select case
    when child_id_text ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then public.is_parent_of(child_id_text::uuid)
    else false
  end
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role public.user_role;
  requested_age_band public.age_band;
begin
  requested_role := coalesce((new.raw_user_meta_data ->> 'role')::public.user_role, 'child');
  requested_age_band := coalesce((new.raw_user_meta_data ->> 'age_band')::public.age_band, 'unknown');

  insert into public.users (id, display_name, role, age_band)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    requested_role,
    requested_age_band
  )
  on conflict (id) do nothing;

  insert into public.wallets (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  insert into public.streaks (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

create or replace function public.award_learning_reward(
  p_user_id uuid,
  p_source public.reward_source,
  p_source_id uuid,
  p_xp integer,
  p_coins integer,
  p_metadata jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  inserted_transaction public.wallet_transactions%rowtype;
  wallet public.wallets%rowtype;
  streak public.streaks%rowtype;
  today date := current_date;
  awarded_badges jsonb := '[]'::jsonb;
begin
  if p_xp < 0 or p_coins < 0 then
    raise exception 'Rewards cannot be negative';
  end if;

  insert into public.wallet_transactions (
    user_id,
    source,
    source_id,
    xp_delta,
    coin_delta,
    metadata
  )
  values (p_user_id, p_source, p_source_id, p_xp, p_coins, coalesce(p_metadata, '{}'::jsonb))
  on conflict (user_id, source, source_id) do nothing
  returning * into inserted_transaction;

  select * into wallet from public.wallets where user_id = p_user_id;
  select * into streak from public.streaks where user_id = p_user_id;

  if inserted_transaction.id is null then
    return jsonb_build_object(
      'duplicate', true,
      'wallet', to_jsonb(wallet),
      'streak', to_jsonb(streak),
      'badges', awarded_badges
    );
  end if;

  insert into public.wallets (user_id, coin_balance, lifetime_coins, lifetime_xp)
  values (p_user_id, p_coins, p_coins, p_xp)
  on conflict (user_id) do update set
    coin_balance = public.wallets.coin_balance + excluded.coin_balance,
    lifetime_coins = public.wallets.lifetime_coins + excluded.lifetime_coins,
    lifetime_xp = public.wallets.lifetime_xp + excluded.lifetime_xp,
    updated_at = now()
  returning * into wallet;

  insert into public.streaks (user_id, current_count, longest_count, last_activity_on)
  values (p_user_id, 1, 1, today)
  on conflict (user_id) do update set
    current_count = case
      when public.streaks.last_activity_on = today then public.streaks.current_count
      when public.streaks.last_activity_on = today - 1 then public.streaks.current_count + 1
      else 1
    end,
    longest_count = greatest(
      public.streaks.longest_count,
      case
        when public.streaks.last_activity_on = today then public.streaks.current_count
        when public.streaks.last_activity_on = today - 1 then public.streaks.current_count + 1
        else 1
      end
    ),
    last_activity_on = today,
    updated_at = now()
  returning * into streak;

  with eligible as (
    select achievement.id
    from public.achievements achievement
    where achievement.is_active
      and (achievement.xp_threshold is null or wallet.lifetime_xp >= achievement.xp_threshold)
      and (achievement.coin_threshold is null or wallet.lifetime_coins >= achievement.coin_threshold)
      and (achievement.streak_threshold is null or streak.current_count >= achievement.streak_threshold)
  ),
  inserted as (
    insert into public.user_achievements (user_id, achievement_id, metadata)
    select p_user_id, eligible.id, jsonb_build_object('source', p_source, 'source_id', p_source_id)
    from eligible
    on conflict (user_id, achievement_id) do nothing
    returning achievement_id
  )
  select coalesce(jsonb_agg(to_jsonb(achievement)), '[]'::jsonb)
  into awarded_badges
  from inserted
  join public.achievements achievement on achievement.id = inserted.achievement_id;

  return jsonb_build_object(
    'duplicate', false,
    'wallet', to_jsonb(wallet),
    'streak', to_jsonb(streak),
    'badges', awarded_badges
  );
end;
$$;

revoke all on function public.award_learning_reward(uuid, public.reward_source, uuid, integer, integer, jsonb)
from public, anon, authenticated;
grant execute on function public.award_learning_reward(uuid, public.reward_source, uuid, integer, integer, jsonb)
to service_role;

create or replace function public.refresh_global_leaderboard(
  p_period text,
  p_scope text default 'global',
  p_limit integer default 100
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  inserted_count integer := 0;
begin
  if p_limit <= 0 or p_limit > 500 then
    raise exception 'Leaderboard limit must be between 1 and 500';
  end if;

  delete from public.leaderboards
  where period = p_period
    and scope = p_scope;

  insert into public.leaderboards (period, scope, user_id, xp, coins, rank)
  select
    p_period,
    p_scope,
    ranked.user_id,
    ranked.lifetime_xp,
    ranked.lifetime_coins,
    ranked.rank
  from (
    select
      wallet.user_id,
      wallet.lifetime_xp,
      wallet.lifetime_coins,
      row_number() over (
        order by wallet.lifetime_xp desc, wallet.lifetime_coins desc, wallet.updated_at asc
      )::integer as rank
    from public.wallets wallet
    join public.users app_user on app_user.id = wallet.user_id
    where app_user.role = 'child'
      and app_user.parental_consent_status = 'granted'
  ) ranked
  where ranked.rank <= p_limit;

  get diagnostics inserted_count = row_count;
  return inserted_count;
end;
$$;

revoke all on function public.refresh_global_leaderboard(text, text, integer)
from public, anon, authenticated;
grant execute on function public.refresh_global_leaderboard(text, text, integer)
to service_role;

insert into public.achievements (
  code,
  title,
  description,
  badge_icon,
  xp_threshold,
  coin_threshold,
  streak_threshold
)
values
  ('first_reward', 'First Win', 'Earn your first Learn&Earn reward.', 'workspace_premium', 1, null, null),
  ('xp_100', 'XP Explorer', 'Collect 100 XP through lessons, quizzes, or games.', 'bolt', 100, null, null),
  ('coins_100', 'Coin Saver', 'Collect 100 coins.', 'savings', null, 100, null),
  ('streak_3', 'Three-Day Streak', 'Complete learning activities three days in a row.', 'local_fire_department', null, null, 3)
on conflict (code) do update set
  title = excluded.title,
  description = excluded.description,
  badge_icon = excluded.badge_icon,
  xp_threshold = excluded.xp_threshold,
  coin_threshold = excluded.coin_threshold,
  streak_threshold = excluded.streak_threshold,
  updated_at = now();

alter table public.users enable row level security;
alter table public.parent_child_relations enable row level security;
alter table public.lessons enable row level security;
alter table public.quizzes enable row level security;
alter table public.quiz_answers enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.achievements enable row level security;
alter table public.user_achievements enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.streaks enable row level security;
alter table public.game_sessions enable row level security;
alter table public.leaderboards enable row level security;

create policy "Users can read themselves, parents can read children"
on public.users for select
to authenticated
using (id = auth.uid() or public.is_parent_of(id) or public.is_admin());

create policy "Users can insert their profile"
on public.users for insert
to authenticated
with check (id = auth.uid());

create policy "Users can update safe profile fields"
on public.users for update
to authenticated
using (id = auth.uid() or public.is_admin())
with check (id = auth.uid() or public.is_admin());

create policy "Relations visible to parent child and admin"
on public.parent_child_relations for select
to authenticated
using (parent_id = auth.uid() or child_id = auth.uid() or public.is_admin());

create policy "Parents can request child relation"
on public.parent_child_relations for insert
to authenticated
with check (parent_id = auth.uid() and status = 'pending');

create policy "Published lessons are readable"
on public.lessons for select
to authenticated
using (is_published or public.is_admin());

create policy "Admins manage lessons"
on public.lessons for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Active quizzes are readable"
on public.quizzes for select
to authenticated
using (
  public.is_admin()
  or (
    is_active
    and exists (
      select 1 from public.lessons
      where lessons.id = quizzes.lesson_id
        and lessons.is_published
    )
  )
);

create policy "Admins manage quizzes"
on public.quizzes for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Only admins can read quiz answers"
on public.quiz_answers for select
to authenticated
using (public.is_admin());

create policy "Admins manage quiz answers"
on public.quiz_answers for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Users and parents can read quiz attempts"
on public.quiz_attempts for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Achievements are readable"
on public.achievements for select
to authenticated
using (is_active or public.is_admin());

create policy "Admins manage achievements"
on public.achievements for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Users and parents can read earned achievements"
on public.user_achievements for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users and parents can read wallets"
on public.wallets for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users and parents can read wallet transactions"
on public.wallet_transactions for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users and parents can read streaks"
on public.streaks for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users and parents can read game sessions"
on public.game_sessions for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users can start game sessions"
on public.game_sessions for insert
to authenticated
with check (
  user_id = auth.uid()
  and status = 'started'
  and xp_awarded = 0
  and coins_awarded = 0
);

create policy "Authenticated users can read leaderboards"
on public.leaderboards for select
to authenticated
using (true);

revoke all on table public.users from anon, authenticated;
grant select, insert on table public.users to authenticated;
grant update (display_name, avatar_key, last_seen_at) on table public.users to authenticated;

revoke all on table public.parent_child_relations from anon, authenticated;
grant select, insert on table public.parent_child_relations to authenticated;

revoke all on table public.lessons from anon, authenticated;
grant select on table public.lessons to authenticated;

revoke all on table public.quizzes from anon, authenticated;
grant select on table public.quizzes to authenticated;

revoke all on table public.quiz_answers from anon, authenticated;
grant select on table public.quiz_answers to authenticated;

revoke all on table public.quiz_attempts from anon, authenticated;
grant select on table public.quiz_attempts to authenticated;

revoke all on table public.achievements from anon, authenticated;
grant select on table public.achievements to authenticated;

revoke all on table public.user_achievements from anon, authenticated;
grant select on table public.user_achievements to authenticated;

revoke all on table public.wallets from anon, authenticated;
grant select on table public.wallets to authenticated;

revoke all on table public.wallet_transactions from anon, authenticated;
grant select on table public.wallet_transactions to authenticated;

revoke all on table public.streaks from anon, authenticated;
grant select on table public.streaks to authenticated;

revoke all on table public.game_sessions from anon, authenticated;
grant select, insert on table public.game_sessions to authenticated;

revoke all on table public.leaderboards from anon, authenticated;
grant select on table public.leaderboards to authenticated;

grant usage on schema public to anon, authenticated;
grant usage on schema public to service_role;
