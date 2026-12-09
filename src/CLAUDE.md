# Doorstock source

- `ios/`: SwiftUI iPhone app (4 tabs, local copy, optional shop sync on jaybulb-api)
- `macos/`: SwiftUI Mac app, same screens, bottom nav bar
- `dashboard/`: Vite + React 19 dashboard. Inventory, jobs pipeline, website leads, Supabase auth, backup/restore
- `landing/`: Doorstock landing page

## Website leads

The `bcgd` site's booking form inserts into `bcgd_leads` on the shared `spark` Supabase project (`tjsxsqlxjmanwvmywwvw`). RLS grants anon INSERT only. The dashboard signs in (`shop@bcgaragedoors.ca`), polls every 60s, turns new rows into `Lead` jobs and flips them to `Imported`.

## Deploy the dashboard

Cloudflare Pages, not Vercel. `bcgd-dashboard.jaybulb.com` is a proxied CNAME to `bcgd-dashboard.pages.dev`; a `vercel --prod` here hits an orphaned project and changes nothing. Deploys use wrangler's cached OAuth (`npx wrangler login` if expired). `CLOUDFLARE_DNS_TOKEN` in secrets is DNS-scoped and cannot deploy Pages.

```bash
cd dashboard && npm install && npm run dev   # Vite on :5180
npm run build && npx wrangler pages deploy dist --project-name=bcgd-dashboard --branch=main --commit-dirty=true
```

## Rules

- Match the client's real site: palette and fonts in `bcgd/CLAUDE.md`. `portfolio-tokens.css` at the repo root is for heyitsmejosh.com, never this client
- No emojis, gradients or drop shadows. Sans-serif only
- Spring physics on interactive elements: `cubic-bezier(0.34, 1.56, 0.64, 1)`
