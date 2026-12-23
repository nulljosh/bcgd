# BCGD website

Redesign of bcgaragedoors.ca for Best Choice Garage Doors, live at bcgd.jaybulb.com. Static HTML. Split out of `labs/bcgd/src/web` on 2026-11-21. The client's real WordPress site is a separate thing (see the BCGD migration notes in memory); this repo never deploys to bcgaragedoors.ca.

- `index.html` is hand-maintained and the single source of styles, header and footer
- `node build.js` regenerates the service and service-area pages plus `sitemap.xml` from `data/*.json`. Run it after editing `index.html` or `data/`
- Tests: `node --test` (CI runs the same)

## Deploy

Cloudflare Pages project `bcgd` (proxied CNAME to `bcgd.pages.dev`), not Vercel. Uses wrangler's cached OAuth; `npx wrangler login` if expired.

```bash
node build.js && npx wrangler pages deploy . --project-name=bcgd --branch=main --commit-dirty=true
```

## Leads

The booking form posts to `https://api.jaybulb.com/rest/bcgd_leads` (jaybulb-api, Cloudflare Worker + D1). Anyone can add a lead, only the owner can read them. Doorstock's dashboard imports the rows.

## Brand

Match the client's real site (its Elementor palette, verified 2026-08-28). Tokens in `brand/tokens.css`.

| Token | Value | Role |
|-------|-------|------|
| primary | `#1B5959` | header, links, h1 |
| secondary | `#134040` | h2, deep accent |
| text | `#3A3E40` | body copy |
| sage | `#8DA6A6` | muted accent |
| page bg | `#F2F2F2` | page background |

Fonts: Choice Display (headings, self-hosted in `fonts/`) and Open Sans (body, Google Fonts `<link>`). Naming a font without loading it silently falls back to system.

## Rules

- No emojis, gradients or drop shadows. Sans-serif only
- Never apply the jaybulb.com portfolio look here
