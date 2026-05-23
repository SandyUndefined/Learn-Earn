# Phase 1 Backend

This backend foundation uses Supabase Auth, Postgres, Storage, RLS, and Edge
Functions. Flutter should call Supabase directly for reads covered by RLS, and
call Edge Functions for reward-bearing writes.

## Local Prerequisites

Install the Supabase CLI before running migrations locally:

```sh
brew install supabase/tap/supabase
```

Then start the local stack:

```sh
supabase start
supabase db reset
supabase functions serve submit-quiz
supabase functions serve complete-game-session
supabase functions serve claim-daily-quest
supabase functions serve complete-lesson
supabase functions serve ai-tutor
supabase functions serve parental-consent
```

## Schema

Core PRD tables:

- `users`
- `parent_child_relations`
- `lessons`
- `quizzes`
- `achievements`
- `wallets`
- `streaks`
- `game_sessions`
- `leaderboards`
- `daily_quests`
- `unlockables`
- `friendships`
- `notification_preferences`
- `notification_events`
- `lesson_progress`
- `cms_events`
- `ai_tutor_sessions`
- `ai_tutor_messages`
- `parent_controls`
- `weekly_reports`
- `app_metrics_daily`
- `moderation_cases`
- `admin_audit_events`
- `api_rate_limits`

Supporting tables:

- `quiz_answers` keeps answer keys out of normal child reads.
- `quiz_attempts` stores quiz history.
- `user_achievements` stores awarded badges.
- `wallet_transactions` makes XP and coin awards auditable and idempotent.
- `user_daily_quests` tracks per-user daily quest completion.
- `user_unlockables` stores unlocked cosmetics, maps, and modules.
- `lesson_progress` tracks lesson block progress, quiz score, and completion
  rewards.
- `cms_events` audits admin lesson and quiz content operations.
- `ai_tutor_sessions` and `ai_tutor_messages` store child-safe Money Mentor
  chat history in Supabase.
- `parent_controls` stores session limits, notifications, and learning goals.
- `weekly_reports` stores parent-facing weekly summaries and insights.
- `app_metrics_daily` stores internal DAU, MAU, retention, lesson completion,
  and game engagement metrics.
- `moderation_cases` tracks internal safety, consent, and AI review queues.
- `admin_audit_events` records sensitive internal admin actions.
- `api_rate_limits` protects Edge Functions from excessive per-user calls.

## Reward Flow

Reward-bearing client actions should not mutate wallets directly.

1. Flutter calls `submit-quiz`, `complete-game-session`, `claim-daily-quest`,
   `complete-lesson`, or `ai-tutor` with the user's JWT.
2. The Edge Function validates the JWT with Supabase Auth.
3. The function computes or validates the reward server-side.
4. The function calls `award_learning_reward` using the service-role key.
5. The database updates wallet totals, streaks, and eligible badges in one path.

Leaderboards are rebuilt through `refresh_global_leaderboard`, also restricted to
the service role. This keeps ranking writes out of the Flutter client.

## COPPA-Safe Defaults

- Child profiles use `age_band`, not date of birth.
- Parent consent is explicit via `parent_child_relations`.
- Children can read their own progress; parents can read linked child progress.
- Reward and consent mutations require Edge Functions and server-side checks.
- Storage buckets are private except published lesson assets.
- Service-role keys must never be shipped in Flutter.

## Edge Function Environment

Set these secrets in Supabase:

```sh
supabase secrets set \
  SUPABASE_URL=... \
  SUPABASE_ANON_KEY=... \
  SUPABASE_SERVICE_ROLE_KEY=... \
  GEMINI_API_KEY=...
```

Optional:

```sh
supabase secrets set \
  GEMINI_MODEL=gemini-2.5-flash \
  RATE_LIMIT_PER_MINUTE=60
```

Deploy:

```sh
supabase functions deploy submit-quiz
supabase functions deploy complete-game-session
supabase functions deploy claim-daily-quest
supabase functions deploy complete-lesson
supabase functions deploy ai-tutor
supabase functions deploy parental-consent
```
