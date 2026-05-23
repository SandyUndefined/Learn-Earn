# Learn&Earn

Product workspace for Learn&Earn, a gamified financial literacy app for
children aged 9-13 in India.

## Workspace

- `apps/learn_earn` - Flutter mobile/web app.
- `apps/parent-dashboard` - Next.js parent web dashboard.
- `apps/admin-panel` - Next.js internal admin system.
- `packages/app_core` - Product/domain constants and shared pure Dart models.
- `packages/app_ui` - Shared Flutter theme and design tokens.
- `supabase` - Backend migrations, storage policies, and Edge Functions.

## Getting Started

```sh
flutter pub get
dart run melos bootstrap
dart run melos run analyze
dart run melos run test
```

Run the app:

```sh
cd apps/learn_earn
flutter run
```

Run the parent dashboard:

```sh
cd apps/parent-dashboard
npm run dev -- --hostname 127.0.0.1 --port 8081
```

Run the admin panel:

```sh
cd apps/admin-panel
npm run dev -- --hostname 127.0.0.1 --port 8082
```

Backend setup is documented in [docs/backend.md](docs/backend.md).
Mobile app setup is documented in [docs/mobile-app.md](docs/mobile-app.md).
Parent dashboard setup is documented in [docs/parent-dashboard.md](docs/parent-dashboard.md).
Admin panel setup is documented in [docs/admin-panel.md](docs/admin-panel.md).
Performance and security hardening is documented in [docs/performance-security.md](docs/performance-security.md).
