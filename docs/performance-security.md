# Phase 9 Performance & Security

This phase hardens the Flutter app, parent dashboard, admin panel, and Supabase
backend for production stability.

## Implemented

- Supabase Edge Function rate limiting through `check_rate_limit`.
- Edge Function JSON body limit and `no-store` JSON responses.
- Next.js `proxy.ts` protection for parent and admin web apps.
- Security headers for parent and admin apps:
  - `Content-Security-Policy`
  - `X-Frame-Options`
  - `X-Content-Type-Options`
  - `Referrer-Policy`
  - `Permissions-Policy`
  - `X-Robots-Tag`
- Static asset cache headers for parent and admin apps.
- Firebase analytics and crash reporting are disabled by default and require
  `ENABLE_FIREBASE=true`.
- Flutter reward-bearing calls fail soft when offline.
- Flutter web metadata no longer uses generated starter text.
- Private dashboards are marked `noindex`.

## Deployment Settings

Supabase secrets:

```sh
supabase secrets set RATE_LIMIT_PER_MINUTE=60
```

Next.js environment:

```sh
WEB_RATE_LIMIT_PER_MINUTE=180
NEXT_PUBLIC_SUPABASE_URL=...
NEXT_PUBLIC_SUPABASE_ANON_KEY=...
```

Flutter production build:

```sh
flutter build apk \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=ENABLE_FIREBASE=false
```

Set `ENABLE_FIREBASE=true` only after parental consent and analytics disclosures
are ready.

## Compliance Baseline

COPPA basics:

- Parent consent is modeled through `parent_child_relations`.
- Child accounts use age bands instead of exact birth dates.
- AI tutor prompts are filtered and history is parent-readable through RLS.
- Analytics is opt-in through build configuration.

GDPR basics:

- Keep personal data minimal: display name, role, age band, consent state.
- Export/delete workflows should be implemented before EU launch.
- Admin audit events record sensitive operational actions.
- Private dashboards are noindexed and protected by Supabase Auth/RLS.

App Store basics:

- Do not ship service-role keys in apps.
- Declare analytics, crash reporting, AI features, and child audience settings.
- Provide privacy policy, support URL, and account deletion instructions.
- Gate push notifications and analytics behind consent.

## Remaining Production Work

- Apply Supabase migrations in the target project.
- Configure host-level WAF/rate limiting in front of Next.js.
- Add formal privacy policy, terms, and data deletion request flow.
- Add encrypted offline sync queue if local progress must survive reinstall.
- Run mobile release builds and store preflight checks on real devices.
