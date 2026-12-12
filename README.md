# ProxiBase ERP

A Kampala-focused electric-mobility operations dashboard for fleet, riders, trackers, trips, and maintenance.

## Run locally

```sh
npm ci
npm run dev
```

Dark mode is the default. Use the sun/moon control in the top bar to switch themes; the preference is saved in the browser. Without Supabase environment values, the dashboard uses clearly marked Kampala demo data. For a live local connection, create `.env.local` (never commit it) with:

```sh
VITE_SUPABASE_URL=https://<project-ref>.supabase.co
VITE_SUPABASE_ANON_KEY=<publishable-key>
```

The schema is in `supabase/migrations/202612120001_proxibase_core.sql`. It creates branches, riders, EV fleet, trackers, trips, maintenance orders, and tracker telemetry with authenticated-only row-level security. Team accounts are invited through Supabase Auth; public sign-up is disabled. Never place a Supabase service-role/secret key in the browser.

## Deployments

- **Vercel:** Vite build command `npm run build`; output directory `dist`. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` to the project environments.
- **GitHub Pages:** `.github/workflows/deploy-pages.yml` builds the active branch and publishes to `/Kickers/`; it uses the Supabase project URL and public publishable key, overridable with repository Actions variables `SUPABASE_URL` and `SUPABASE_ANON_KEY`.

## Supabase

The `proxicore-point` Supabase project is healthy. ProxiBase tables have been applied and verified with RLS enabled; branch defaults are Kampala, UG. Auth email/password is enabled, public registration is disabled, and redirect URLs include the GitHub Pages deployment and local development. The live fleet view reads vehicle/rider/branch data and plots GPS coordinates stored on fleet vehicle records; tracker events can be ingested into `tracker_events` by a device integration.
