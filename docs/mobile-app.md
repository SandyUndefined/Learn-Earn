# Phase 2 Mobile App Foundation

The Flutter app uses a feature-first structure under `apps/learn_earn/lib/src`.

## Architecture

- `app` - bootstrap, root app, and GoRouter navigation.
- `core` - config, analytics, and Supabase providers.
- `features` - onboarding, auth, parent onboarding, child profile, and home tabs.
- `features/gamification` - XP, levels, daily quests, rewards, leaderboard,
  and friends data/UI.
- `features/games` - Flame mini-games, game session submission, and game reward
  summaries.
- `features/learning` - lesson catalog, adaptive recommendation, lesson player,
  quiz flow, and progress sync.
- `features/ai_tutor` - Money Mentor chat, safe Gemini-backed finance guidance,
  and text-to-speech.
- `shared` - reusable loading, empty, and page widgets.

State management is Riverpod. Navigation is GoRouter with a stateful tab shell.
Backend access is routed through repositories so feature UI does not depend on
Supabase directly.

## Gamification Loop

The app renders a complete engagement loop from `GamificationRepository`:

- XP and level progression from `app_core`.
- Coins, achievements, and unlockables in the Rewards tab.
- Daily quests in Home and Quests tabs.
- Leaderboard and basic friend states in the Social tab.
- Daily quest completion calls the `claim-daily-quest` Edge Function when
  Supabase is configured, or uses local sample data in offline/dev mode.

Notification events and preferences are stored in Supabase. Push delivery should
be connected through Firebase Cloud Messaging after `flutterfire configure`.

## Learning Flow

The Learn tab loads lessons from Supabase when configured and falls back to
sample content locally. Lessons support:

- Story blocks.
- Flashcards.
- Interactive prompt blocks.
- End-of-lesson quizzes.
- Adaptive recommendations based on quiz score and streak.
- Completion rewards through the `complete-lesson` Edge Function.

Admin CMS operations are represented by the `lessons`, `quizzes`,
`quiz_answers`, storage `lesson-assets`, and `cms_events` tables. Admin UI can be
added on top of the same tables without changing the mobile learning player.

## AI Tutor

Money Mentor supports English + Hinglish modes for:

- Asking finance questions.
- Explaining concepts.
- Generating mini quizzes.
- Motivational coaching.

Flutter calls the Supabase `ai-tutor` Edge Function. Gemini is never called from
the app directly. Chat history is stored in `ai_tutor_sessions` and
`ai_tutor_messages`. If Supabase is not configured, the app shows local safe
fallback replies for development.

Set `GEMINI_API_KEY` as a Supabase secret when ready. The function also supports
`GEMINI_MODEL`, defaulting to `gemini-2.5-flash`. Text-to-speech uses
`flutter_tts` with the `en-IN` voice setting.

## Mini-Games

The Games tab contains three playable Flame games:

- Saving Challenge: tap falling coins and avoid impulse buys.
- Budget Simulator: buy needs, manage wants, and preserve savings.
- Investment Simulator: allocate tokens across assets and watch risk affect the
  portfolio.

Each game uses Flame for rendering, animation, timing, and tap handling. Sound
effects use Flutter system sounds, so no external audio assets are required yet.
Completed sessions call the existing `complete-game-session` Edge Function when
Supabase is configured and otherwise calculate a local reward for development.

## Runtime Config

Run with Supabase and PostHog enabled:

```sh
flutter run \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=POSTHOG_PROJECT_TOKEN=... \
  --dart-define=POSTHOG_HOST=https://us.i.posthog.com
```

Firebase initialization is enabled by default and fails closed when native
Firebase options are not configured. Disable it locally with:

```sh
flutter run --dart-define=ENABLE_FIREBASE=false
```

## Firebase

Install FlutterFire CLI and bind the app to a Firebase project:

```sh
dart pub global activate flutterfire_cli
flutterfire configure
```

After configuration, Firebase Analytics receives screen and event tracking, and
Crashlytics receives Flutter/platform error reports.

For production hardening, Firebase analytics and Crashlytics are disabled by
default. Enable them only after consent and store disclosures are ready:

```sh
--dart-define=ENABLE_FIREBASE=true
```

Reward-bearing lesson, quest, game, and AI tutor calls fail soft during network
loss so the app remains usable with local fallback data.

## Auth

Auth is connected through `supabase_flutter`. The login/signup screens call
Supabase Auth directly through `AuthRepository`. Child profile creation writes
the `users` profile row created by the Phase 1 backend trigger.
