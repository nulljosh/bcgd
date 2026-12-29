# BCGD website

Redesign of bcgaragedoors.ca for Best Choice Garage Doors, live at bcgd.jaybulb.com. Static HTML. Split out of `labs/bcgd/src/web` on 2026-11-21. The client's real WordPress site is a separate thing (see the BCGD migration notes in memory); this repo never deploys to bcgaragedoors.ca.

- `index.html` is hand-maintained and the single source of styles, header and footer
- `node build.js` builds the whole site into `dist/` (gitignored). Never edit `dist/`
- `data/wp.json`, `img/wp/` and `files/` are his own posts and pages, pulled by `python3 scripts/import-wp.py`. Don't hand-edit them, the next run overwrites them. Run it again to pick up new posts
- `shop/` is the stock and jobs app (App Store name Doorstock, ASC 6791106082) and its dashboard, merged in from the old doorstock repo on 2026-12-28. Read `shop/CLAUDE.md` first
- `support/` holds the shop app's App Store support and privacy pages. Don't delete it
- `ios/` is the customer app for iPhone and Mac (SwiftUI, xcodegen, iOS 16+): call, or book in three steps. Keep it that simple
- The app icon is `brand/app-icon.svg`; `scripts/icon.sh` makes every size from it
- `app/web/` is the same app for Android, Windows, Linux and any browser, one self-contained page that installs. `ios/app.test.js` keeps both booking like the website form; change words in both
- Tests: `node --test` builds the site, then checks every internal link and that every address on his site exists here
- `ios/BestChoice/MacWindow.swift` is the Mac layout (sidebar and wide window)

## Read before

- `docs/switch.md`: replacing his real site with this one (and undoing it)
- `docs/brand.md`: colours and fonts, matched to his site

## Deploy

Cloudflare Pages project `bcgd` (proxied CNAME to `bcgd.pages.dev`), not Vercel. Uses wrangler's cached OAuth; `npx wrangler login` if expired.

```bash
node --test && npx wrangler pages deploy dist --project-name=bcgd --branch=main --commit-dirty=true
```

`app/` holds the trailer and moving pictures behind `/app/`, the download page for the apps. Ours only: `noindex` and left out of the switch build. The Mac download is the zip on the latest GitHub release.

## Leads

The booking form posts to `https://api.jaybulb.com/rest/bcgd_leads` (jaybulb-api, Cloudflare Worker + D1). Anyone can add a lead, only the owner can read them. The email field goes inside `message`, the table has no column for it. A sent form lands on `/thank-you/`, like his. The dashboard in `shop/src/dashboard` imports the rows.

A new app version also needs a line in `docs/changelog.md`, a GitHub release `app-X.Y` with `scripts/release-mac.sh`'s zip, and fresh pictures in `app/`.

## Rules

- No emojis, gradients or drop shadows. Sans-serif only
- Never apply the jaybulb.com portfolio look here
