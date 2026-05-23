# Phase 8 Admin Panel

The admin panel is an internal Next.js web app at `apps/admin-panel`.
It is separate from both the Flutter mobile app and the parent dashboard.

## Stack

- Next.js App Router
- TypeScript
- Tailwind CSS
- shadcn-style UI components built on Radix primitives
- Supabase Auth and admin-only RLS policies

## Run

```sh
cd apps/admin-panel
npm install
npm run dev -- --hostname 127.0.0.1 --port 8082
```

With Supabase:

```sh
cp .env.example .env.local
```

Set:

```sh
NEXT_PUBLIC_SUPABASE_URL=...
NEXT_PUBLIC_SUPABASE_ANON_KEY=...
```

Only users with `users.role = 'admin'` can read live operational data. Without
Supabase configuration or an admin session, the interface renders sample data.

The app includes a Next.js `proxy.ts` with noindex headers, CSP, frame
protection, static asset caching, and lightweight request throttling. Configure
`WEB_RATE_LIMIT_PER_MINUTE` in hosting when needed.

## Features

- Admin magic-link login.
- User management overview.
- Lesson management overview.
- Analytics for retention, DAU, MAU, lesson completion, and game engagement.
- Moderation queue with status updates.
- Admin metrics, moderation cases, and audit event schema.
