do $$
begin
  create type public.ai_tutor_role as enum ('user', 'assistant', 'system');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type public.ai_tutor_intent as enum (
    'ask_question',
    'explain_concept',
    'generate_quiz',
    'coaching'
  );
exception
  when duplicate_object then null;
end $$;

create table if not exists public.ai_tutor_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  title text not null default 'Money Mentor chat',
  language text not null default 'en_hinglish',
  safety_version text not null default 'child_finance_v1',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  archived_at timestamptz,
  constraint ai_tutor_sessions_language_check check (language in ('en_hinglish'))
);

create index if not exists ai_tutor_sessions_user_id_created_at_idx
on public.ai_tutor_sessions(user_id, created_at desc);

create trigger set_ai_tutor_sessions_updated_at
before update on public.ai_tutor_sessions
for each row execute function public.set_updated_at();

create table if not exists public.ai_tutor_messages (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.ai_tutor_sessions(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  role public.ai_tutor_role not null,
  intent public.ai_tutor_intent,
  content text not null,
  safety_flags text[] not null default '{}',
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint ai_tutor_messages_content_length check (char_length(content) <= 4000)
);

create index if not exists ai_tutor_messages_session_id_created_at_idx
on public.ai_tutor_messages(session_id, created_at);

alter table public.ai_tutor_sessions enable row level security;
alter table public.ai_tutor_messages enable row level security;

create policy "Users and parents can read ai tutor sessions"
on public.ai_tutor_sessions for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

create policy "Users and parents can read ai tutor messages"
on public.ai_tutor_messages for select
to authenticated
using (user_id = auth.uid() or public.is_parent_of(user_id) or public.is_admin());

revoke all on table public.ai_tutor_sessions from anon, authenticated;
grant select on table public.ai_tutor_sessions to authenticated;

revoke all on table public.ai_tutor_messages from anon, authenticated;
grant select on table public.ai_tutor_messages to authenticated;
