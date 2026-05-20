alter type public.reward_source add value if not exists 'daily_quest';

do $$
begin
  create type public.daily_quest_type as enum ('lesson', 'quiz', 'game', 'safety');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.friendship_status as enum ('pending', 'accepted', 'blocked');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.notification_channel as enum ('push', 'email', 'in_app');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.daily_quests (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title text not null,
  description text not null default '',
  quest_type public.daily_quest_type not null default 'lesson',
  xp_reward integer not null default 30,
  coin_reward integer not null default 8,
  target_count integer not null default 1,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint daily_quests_rewards_non_negative check (
    xp_reward >= 0 and coin_reward >= 0 and target_count > 0
  )
);

create trigger set_daily_quests_updated_at
before update on public.daily_quests
for each row execute function public.set_updated_at();

create table if not exists public.user_daily_quests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  daily_quest_id uuid not null references public.daily_quests(id) on delete cascade,
  quest_on date not null default current_date,
  progress_count integer not null default 0,
  completed_at timestamptz,
  reward_claimed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_daily_quests_unique unique (user_id, daily_quest_id, quest_on),
  constraint user_daily_quests_progress_non_negative check (progress_count >= 0)
);

create index if not exists user_daily_quests_user_id_quest_on_idx
on public.user_daily_quests(user_id, quest_on desc);

create trigger set_user_daily_quests_updated_at
before update on public.user_daily_quests
for each row execute function public.set_updated_at();

create table if not exists public.unlockables (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title text not null,
  description text not null default '',
  unlockable_type text not null default 'cosmetic',
  required_level integer not null default 1,
  is_active boolean not null default true,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint unlockables_required_level_positive check (required_level > 0)
);

create trigger set_unlockables_updated_at
before update on public.unlockables
for each row execute function public.set_updated_at();

create table if not exists public.user_unlockables (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  unlockable_id uuid not null references public.unlockables(id) on delete cascade,
  unlocked_at timestamptz not null default now(),
  constraint user_unlockables_unique unique (user_id, unlockable_id)
);

create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.users(id) on delete cascade,
  addressee_id uuid not null references public.users(id) on delete cascade,
  status public.friendship_status not null default 'pending',
  requested_at timestamptz not null default now(),
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint friendships_distinct_users check (requester_id <> addressee_id),
  constraint friendships_unique_pair unique (requester_id, addressee_id)
);

create index if not exists friendships_addressee_id_idx
on public.friendships(addressee_id);

create trigger set_friendships_updated_at
before update on public.friendships
for each row execute function public.set_updated_at();

create table if not exists public.notification_preferences (
  user_id uuid primary key references public.users(id) on delete cascade,
  push_enabled boolean not null default true,
  daily_quest_reminders boolean not null default true,
  streak_reminders boolean not null default true,
  quiet_hours_start time,
  quiet_hours_end time,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_notification_preferences_updated_at
before update on public.notification_preferences
for each row execute function public.set_updated_at();

create table if not exists public.notification_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  channel public.notification_channel not null default 'in_app',
  title text not null,
  body text not null,
  metadata jsonb not null default '{}'::jsonb,
  scheduled_for timestamptz not null default now(),
  sent_at timestamptz,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists notification_events_user_id_created_at_idx
on public.notification_events(user_id, created_at desc);

create or replace function public.handle_new_auth_user_gamification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notification_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_gamification on auth.users;
create trigger on_auth_user_created_gamification
after insert on auth.users
for each row execute function public.handle_new_auth_user_gamification();

insert into public.daily_quests (
  code,
  title,
  description,
  quest_type,
  xp_reward,
  coin_reward
)
values
  ('daily_story', 'Finish one story quest', 'Complete one short money story.', 'lesson', 30, 8),
  ('daily_safety', 'Answer a safety quiz', 'Practice spotting a digital payment risk.', 'quiz', 20, 5),
  ('daily_game', 'Play a mini-game', 'Complete one simulator round.', 'game', 18, 4)
on conflict (code) do update set
  title = excluded.title,
  description = excluded.description,
  quest_type = excluded.quest_type,
  xp_reward = excluded.xp_reward,
  coin_reward = excluded.coin_reward,
  updated_at = now();

insert into public.unlockables (
  code,
  title,
  description,
  unlockable_type,
  required_level
)
values
  ('avatar_cape', 'Hero Cape', 'Avatar accessory for consistent learners.', 'avatar_accessory', 2),
  ('budget_city', 'Budget City', 'A simulator map for spending decisions.', 'game_map', 3),
  ('investor_lab', 'Investor Lab', 'Advanced investing story quests.', 'module', 4)
on conflict (code) do update set
  title = excluded.title,
  description = excluded.description,
  unlockable_type = excluded.unlockable_type,
  required_level = excluded.required_level,
  updated_at = now();

insert into public.achievements (
  code,
  title,
  description,
  badge_icon,
  streak_threshold
)
values
  ('streak_7', 'Weekly Streak', 'Learn seven days in a row.', 'local_fire_department', 7)
on conflict (code) do update set
  title = excluded.title,
  description = excluded.description,
  badge_icon = excluded.badge_icon,
  streak_threshold = excluded.streak_threshold,
  updated_at = now();

alter table public.daily_quests enable row level security;
alter table public.user_daily_quests enable row level security;
alter table public.unlockables enable row level security;
alter table public.user_unlockables enable row level security;
alter table public.friendships enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.notification_events enable row level security;

create policy "Active daily quests are readable"
on public.daily_quests for select
to authenticated
using (is_active or public.is_admin());

create policy "Admins manage daily quests"
on public.daily_quests for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Users and parents can read daily quest progress"
on public.user_daily_quests for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Active unlockables are readable"
on public.unlockables for select
to authenticated
using (is_active or public.is_admin());

create policy "Admins manage unlockables"
on public.unlockables for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Users and parents can read unlocked items"
on public.user_unlockables for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Friendships are visible to participants"
on public.friendships for select
to authenticated
using (
  requester_id = auth.uid()
  or addressee_id = auth.uid()
  or public.is_admin()
);

create policy "Users can request friendships"
on public.friendships for insert
to authenticated
with check (requester_id = auth.uid() and status = 'pending');

create policy "Addressees can respond to friendships"
on public.friendships for update
to authenticated
using (addressee_id = auth.uid() or public.is_admin())
with check (addressee_id = auth.uid() or public.is_admin());

create policy "Users can read notification preferences"
on public.notification_preferences for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users can update notification preferences"
on public.notification_preferences for update
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "Users and parents can read notification events"
on public.notification_events for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

revoke all on table public.daily_quests from anon, authenticated;
grant select on table public.daily_quests to authenticated;

revoke all on table public.user_daily_quests from anon, authenticated;
grant select on table public.user_daily_quests to authenticated;

revoke all on table public.unlockables from anon, authenticated;
grant select on table public.unlockables to authenticated;

revoke all on table public.user_unlockables from anon, authenticated;
grant select on table public.user_unlockables to authenticated;

revoke all on table public.friendships from anon, authenticated;
grant select, insert, update on table public.friendships to authenticated;

revoke all on table public.notification_preferences from anon, authenticated;
grant select, update on table public.notification_preferences to authenticated;

revoke all on table public.notification_events from anon, authenticated;
grant select on table public.notification_events to authenticated;
