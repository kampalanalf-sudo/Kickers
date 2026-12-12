# ProxiBase ERP

A React/Vite electric-mobility operations dashboard for fleet, rider, tracker, trip, and maintenance workflows.

## Run locally

```sh
npm ci
npm run dev
```

Without Supabase environment values, the dashboard runs with clearly marked demo data. To connect a local instance, create `.env.local` (never commit it) with:

```sh
VITE_SUPABASE_URL=https://<project-ref>.supabase.co
VITE_SUPABASE_ANON_KEY=<publishable-key>
```

Apply the schema in `supabase/migrations/202612120001_proxibase_core.sql` to the target Supabase project. The migration creates branches, riders, EV fleet, trackers, trips, maintenance orders, and tracker telemetry, with row-level security requiring an authenticated Supabase user. Add team accounts from Supabase Auth; the app uses email/password sign-in and does not provide public registration. The publishable key is intended for browser use; never use a service-role/secret key in the frontend.

## GitHub Pages

`.github/workflows/deploy-pages.yml` builds and deploys this Vite app from `arena/54554346-kickers`. It sets the Pages base path to `/Kickers/` and uses the ProxiBase Supabase project URL and publishable client key (overridable with repository Actions variables `SUPABASE_URL` and `SUPABASE_ANON_KEY`). Enable **Settings → Pages → Build and deployment → GitHub Actions** in the repository if it is not already enabled.

## Supabase connection status

The existing Supabase project `proxicore-point` was restored. The `proxibase_core` migration was accepted by Supabase and creates the operations schema; email/password auth is enabled, public sign-up is disabled, and redirect URLs are configured for the intended Pages URL and local development. RLS allows operational access only to authenticated team accounts. The browser app can display live fleet rows and GPS points and add a vehicle once a team account signs in.

During setup, Supabase reported the database as healthy but its direct SQL query and Auth/REST health checks were still intermittently unavailable. If the app cannot sign in or load fleet records, check project health in Supabase and retry after Auth/REST recover. Invite team accounts from Supabase Auth; public registration is disabled.
