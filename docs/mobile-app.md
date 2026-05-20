# Phase 2 Mobile App Foundation

The Flutter app uses a feature-first structure under `apps/learn_earn/lib/src`.

## Architecture

- `app` - bootstrap, root app, and GoRouter navigation.
- `core` - config, analytics, and Supabase providers.
- `features` - onboarding, auth, parent onboarding, child profile, and home tabs.
- `features/gamification` - XP, levels, daily quests, rewards, leaderboard,
  and friends data/UI.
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

## Auth

Auth is connected through `supabase_flutter`. The login/signup screens call
Supabase Auth directly through `AuthRepository`. Child profile creation writes
the `users` profile row created by the Phase 1 backend trigger.
