# Phase 7 Parent Dashboard

The parent dashboard is a separate Next.js web app at `apps/parent-dashboard`.
It is intentionally separate from the Flutter child mobile app.

## Stack

- Next.js App Router
- TypeScript
- Tailwind CSS
- shadcn-style UI components built on Radix primitives
- Supabase Auth and RLS-backed reads

## Run

```sh
cd apps/parent-dashboard
npm install
npm run dev -- --hostname 127.0.0.1 --port 8081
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

The dashboard falls back to sample data when Supabase is not configured or no
parent session exists.

The app includes a Next.js `proxy.ts` with noindex headers, CSP, frame
protection, static asset caching, and lightweight request throttling. Configure
`WEB_RATE_LIMIT_PER_MINUTE` in hosting when needed.

## Features

- Parent magic-link login.
- Child progress overview.
- XP, streak, lessons, quiz accuracy, coins, and weekly time metrics.
- Strengths and weaknesses.
- Weekly parent reports.
- Session limits.
- Notification toggle.
- Weekly lesson goals.
- Quiz accuracy goals.
