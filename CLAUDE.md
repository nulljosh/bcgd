# BCGD website

Redesign of bcgaragedoors.ca for Best Choice Garage Doors, live at bcgd.jaybulb.com. Static HTML. Split out of `labs/bcgd/src/web` on 2026-11-21. The client's real WordPress site is a separate thing (see the BCGD migration notes in memory); this repo never deploys to bcgaragedoors.ca.

- `index.html` is hand-maintained and the single source of styles, header and footer
- `node build.js` builds the whole site into `dist/` (gitignored). Never edit `dist/`
- `data/wp.json`, `img/wp/` and `files/` are his own posts and pages, pulled by `python3 scripts/import-wp.py`. Don't hand-edit them, the next run overwrites them. Run it again to pick up new posts
- `support/` is Doorstock's App Store support page. Don't delete it
- `ios/` is the customer app for iPhone and Mac (SwiftUI, xcodegen, iOS 16+): call, or book in three steps. Keep it that simple
- The app icon is `brand/app-icon.svg`; `scripts/icon.sh` makes every size from it
- `app/web/` is the same app for Android, Windows, Linux and any browser, one self-contained page that installs. `ios/app.test.js` keeps both booking like the website form; change words in both
- Tests: `node --test` builds the site, then checks every internal link and that every address on his site exists here

## The switch

Pages with his words have a canonical to bcgaragedoors.ca, so this copy never competes with him on Google. `SITE=https://bcgaragedoors.ca node build.js` makes the version that replaces his site, in `dist-switch/`: his address everywhere, his two working Google tags, a privacy page that says so, and an `.htaccess`.

Put it on his existing Hostinger hosting. Don't move the nameservers: his email runs through webnames.ca on the same domain, and a DNS move can cut it off.

1. Full backup from the Hostinger panel, files and database. The public copy in labs `_attic/` has no database.
2. The API must let bcgaragedoors.ca post to `bcgd_leads` (`LEAD_ORIGINS` in jaybulb-api), or the form fails there.
3. Move WordPress out of `public_html`, but leave `wp-content/uploads` so old picture links keep working.
4. Upload `dist-switch/`, `.htaccess` included. Clear the LiteSpeed cache.
5. Send one test booking, open an ad link with `?gclid=test`, resubmit the sitemap in Search Console.

To undo it, move WordPress back.

`/lp/garage-door-repair-services/` is where his Google ads land. It shows the ad line's own number on purpose.

## Deploy

Cloudflare Pages project `bcgd` (proxied CNAME to `bcgd.pages.dev`), not Vercel. Uses wrangler's cached OAuth; `npx wrangler login` if expired.

```bash
node --test && npx wrangler pages deploy dist --project-name=bcgd --branch=main --commit-dirty=true
```

`app/` holds the trailer and moving pictures behind `/app/`, the download page for the apps. Ours only: `noindex` and left out of the switch build. The Mac download is the zip on the latest GitHub release.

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

Fonts: Choice Display (headings) and Open Sans (body), both self-hosted in `fonts/`. Naming a font without loading it silently falls back to system. The apps use the same two: `ios/BestChoice/Fonts/` holds them as .ttf, loaded in `App.swift`.

## Rules

- No emojis, gradients or drop shadows. Sans-serif only
- Never apply the jaybulb.com portfolio look here
