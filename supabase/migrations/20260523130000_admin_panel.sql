do $$
begin
  create type public.moderation_case_status as enum (
    'open',
    'reviewing',
    'resolved',
    'dismissed'
  );
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.moderation_case_severity as enum ('low', 'medium', 'high');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.app_metrics_daily (
  metric_date date primary key,
  dau integer not null default 0,
  mau integer not null default 0,
  retention_rate numeric(5,4) not null default 0,
  lesson_completion_rate numeric(5,4) not null default 0,
  game_engagement_rate numeric(5,4) not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint app_metrics_non_negative check (
    dau >= 0
    and mau >= 0
    and retention_rate >= 0
    and retention_rate <= 1
    and lesson_completion_rate >= 0
    and lesson_completion_rate <= 1
    and game_engagement_rate >= 0
    and game_engagement_rate <= 1
  )
);

create trigger set_app_metrics_daily_updated_at
before update on public.app_metrics_daily
for each row execute function public.set_updated_at();

create table if not exists public.moderation_cases (
  id uuid primary key default gen_random_uuid(),
  subject_type text not null,
  subject_id text not null,
  reason text not null,
  status public.moderation_case_status not null default 'open',
  severity public.moderation_case_severity not null default 'medium',
  assigned_to uuid references public.users(id) on delete set null,
  created_by uuid references public.users(id) on delete set null,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint moderation_cases_subject_length check (
    char_length(subject_type) <= 80
    and char_length(subject_id) <= 160
  )
);

create index if not exists moderation_cases_status_created_at_idx
on public.moderation_cases(status, created_at desc);

create trigger set_moderation_cases_updated_at
before update on public.moderation_cases
for each row execute function public.set_updated_at();

create table if not exists public.admin_audit_events (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid references public.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint admin_audit_action_length check (
    char_length(action) <= 120
    and char_length(entity_type) <= 80
  )
);

create index if not exists admin_audit_events_entity_idx
on public.admin_audit_events(entity_type, entity_id, created_at desc);

create or replace function public.refresh_admin_daily_metrics(
  p_metric_date date default current_date
)
returns date
language plpgsql
security definer
set search_path = public
as $$
declare
  start_day timestamptz := p_metric_date::timestamptz;
  end_day timestamptz := (p_metric_date + 1)::timestamptz;
  month_start timestamptz := date_trunc('month', p_metric_date)::timestamptz;
  active_today integer;
  active_month integer;
  returning_users integer;
  completed_lessons integer;
  started_lessons integer;
  game_users integer;
begin
  select count(*)
  into active_today
  from public.users
  where last_seen_at >= start_day
    and last_seen_at < end_day;

  select count(*)
  into active_month
  from public.users
  where last_seen_at >= month_start
    and last_seen_at < end_day;

  select count(*)
  into returning_users
  from public.users
  where last_seen_at >= start_day - interval '7 days'
    and last_seen_at < end_day
    and created_at < start_day - interval '7 days';

  select count(*)
  into completed_lessons
  from public.lesson_progress
  where completed_at >= start_day
    and completed_at < end_day;

  select count(*)
  into started_lessons
  from public.lesson_progress
  where started_at >= start_day - interval '7 days'
    and started_at < end_day;

  select count(distinct user_id)
  into game_users
  from public.game_sessions
  where started_at >= start_day - interval '7 days'
    and started_at < end_day;

  insert into public.app_metrics_daily (
    metric_date,
    dau,
    mau,
    retention_rate,
    lesson_completion_rate,
    game_engagement_rate
  )
  values (
    p_metric_date,
    coalesce(active_today, 0),
    coalesce(active_month, 0),
    case
      when coalesce(active_month, 0) = 0 then 0
      else (coalesce(returning_users, 0)::numeric / active_month)::numeric(5,4)
    end,
    case
      when coalesce(started_lessons, 0) = 0 then 0
      else (coalesce(completed_lessons, 0)::numeric / started_lessons)::numeric(5,4)
    end,
    case
      when coalesce(active_month, 0) = 0 then 0
      else (coalesce(game_users, 0)::numeric / active_month)::numeric(5,4)
    end
  )
  on conflict (metric_date) do update set
    dau = excluded.dau,
    mau = excluded.mau,
    retention_rate = excluded.retention_rate,
    lesson_completion_rate = excluded.lesson_completion_rate,
    game_engagement_rate = excluded.game_engagement_rate,
    updated_at = now();

  return p_metric_date;
end;
$$;

revoke all on function public.refresh_admin_daily_metrics(date)
from public, anon, authenticated;
grant execute on function public.refresh_admin_daily_metrics(date)
to service_role;

alter table public.app_metrics_daily enable row level security;
alter table public.moderation_cases enable row level security;
alter table public.admin_audit_events enable row level security;

create policy "Only admins can read daily app metrics"
on public.app_metrics_daily for select
to authenticated
using (public.is_admin());

create policy "Only admins can read moderation cases"
on public.moderation_cases for select
to authenticated
using (public.is_admin());

create policy "Only admins can manage moderation cases"
on public.moderation_cases for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

create policy "Only admins can read audit events"
on public.admin_audit_events for select
to authenticated
using (public.is_admin());

create policy "Only admins can insert audit events"
on public.admin_audit_events for insert
to authenticated
with check (public.is_admin());

revoke all on table public.app_metrics_daily from anon, authenticated;
grant select on table public.app_metrics_daily to authenticated;

revoke all on table public.moderation_cases from anon, authenticated;
grant select, insert, update on table public.moderation_cases to authenticated;

revoke all on table public.admin_audit_events from anon, authenticated;
grant select, insert on table public.admin_audit_events to authenticated;
