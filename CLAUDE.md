# BCGD website

Redesign of bcgaragedoors.ca for Best Choice Garage Doors, live at bcgd.jaybulb.com. Static HTML. Split out of `labs/bcgd/src/web` on 2026-11-21. The client's real WordPress site is a separate thing (see the BCGD migration notes in memory); this repo never deploys to bcgaragedoors.ca.

- `index.html` is hand-maintained and the single source of styles, header and footer
- `node build.js` builds the whole site into `dist/` (gitignored). Never edit `dist/`
- `data/wp.json`, `img/wp/` and `files/` are his own posts and pages, pulled by `python3 scripts/import-wp.py`. Don't hand-edit them, the next run overwrites them. Run it again to pick up new posts
- `support/` is Doorstock's App Store support page. Don't delete it
- Tests: `node --test` builds the site, then checks every internal link and that every address on his site exists here

## The switch

Pages with his words have a canonical to bcgaragedoors.ca, so this copy never competes with him on Google. On the day it replaces his site, set `SITE` to `REAL` in `build.js`. Still to add then: his Google Ads, Analytics and Tag Manager tags, and update `privacy.html` to say so.

## Deploy

Cloudflare Pages project `bcgd` (proxied CNAME to `bcgd.pages.dev`), not Vercel. Uses wrangler's cached OAuth; `npx wrangler login` if expired.

```bash
node --test && npx wrangler pages deploy dist --project-name=bcgd --branch=main --commit-dirty=true
```

## Leads

The booking form posts to `https://api.jaybulb.com/rest/bcgd_leads` (jaybulb-api, Cloudflare Worker + D1). Anyone can add a lead, only the owner can read them. The email field goes inside `message`, the table has no column for it. A sent form lands on `/thank-you/`, like his. Doorstock's dashboard imports the rows.

## Brand

Match the client's real site (its Elementor palette, verified 2026-08-28). Tokens in `brand/tokens.css`.

| Token | Value | Role |
|-------|-------|------|
| primary | `#1B5959` | header, links, h1 |
| secondary | `#134040` | h2, deep accent |
| text | `#3A3E40` | body copy |
| sage | `#8DA6A6` | muted accent |
| page bg | `#F2F2F2` | page background |

Fonts: Choice Display (headings) and Open Sans (body), both self-hosted in `fonts/`. Naming a font without loading it silently falls back to system.

## Rules

- No emojis, gradients or drop shadows. Sans-serif only
- Never apply the jaybulb.com portfolio look here
