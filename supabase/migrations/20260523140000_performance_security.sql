create table if not exists public.api_rate_limits (
  identifier text not null,
  action text not null,
  bucket_start timestamptz not null,
  request_count integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (identifier, action, bucket_start),
  constraint api_rate_limits_positive_count check (request_count > 0),
  constraint api_rate_limits_action_length check (char_length(action) <= 120)
);

create index if not exists api_rate_limits_cleanup_idx
on public.api_rate_limits(bucket_start);

create trigger set_api_rate_limits_updated_at
before update on public.api_rate_limits
for each row execute function public.set_updated_at();

create or replace function public.check_rate_limit(
  p_identifier text,
  p_action text,
  p_limit integer default 60,
  p_window_seconds integer default 60
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  bucket timestamptz;
  new_count integer;
begin
  if p_identifier is null or char_length(trim(p_identifier)) = 0 then
    return false;
  end if;

  if p_limit < 1 or p_window_seconds < 1 then
    return false;
  end if;

  bucket := to_timestamp(
    floor(extract(epoch from now()) / p_window_seconds) * p_window_seconds
  );

  insert into public.api_rate_limits (
    identifier,
    action,
    bucket_start,
    request_count
  )
  values (
    p_identifier,
    left(coalesce(nullif(trim(p_action), ''), 'edge_function'), 120),
    bucket,
    1
  )
  on conflict (identifier, action, bucket_start) do update set
    request_count = public.api_rate_limits.request_count + 1,
    updated_at = now()
  returning request_count into new_count;

  delete from public.api_rate_limits
  where bucket_start < now() - interval '1 day';

  return new_count <= p_limit;
end;
$$;

revoke all on function public.check_rate_limit(text, text, integer, integer)
from public, anon, authenticated;
grant execute on function public.check_rate_limit(text, text, integer, integer)
to service_role;

alter table public.api_rate_limits enable row level security;

revoke all on table public.api_rate_limits from anon, authenticated;
