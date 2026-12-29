# Architecture

This repo holds the software for Best Choice Garage Doors: a redesigned website, a small booking app for customers, and Doorstock, a stock and jobs app for the shop. The website is static HTML with its own build script, the apps are SwiftUI, and the office dashboard is React. The redesign runs at bcgd.jaybulb.com and does not replace the company's own site yet.

## How it runs

- Website: `build.js` turns one hand written page plus JSON data into the whole site.
- Customer app, iPhone and Mac: call, or book a visit in three steps.
- Customer app, Android, Windows, Linux and browsers: the same flow as one installable web page.
- Doorstock, iPhone and Mac: parts on the shelf, jobs, the day's route and label scanning.
- Dashboard: a web view of the same kind of records for the office.

## Website files

| File | What it does |
|---|---|
| `index.html` | The hand made page that gives every other page its styles, header and footer |
| `build.js` | Builds the whole site: service pages, area pages and posts |
| `data/services.json`, `areas.json` | Words for the service and area pages |
| `data/wp.json`, `img/wp/` | Pages and posts copied from the company's WordPress site |
| `scripts/import-wp.py` | Fetches that copy again |
| `sw.js`, `_redirects`, `_headers` | Offline cache, old addresses and headers |
| `site.test.js`, `data.test.js` | Check links, pictures, old addresses and data |

## App files

| File | What it does |
|---|---|
| `ios/BestChoice/Flow.swift`, `App.swift` | The customer app's booking steps and look |
| `ios/BestChoice/MacWindow.swift` | The wider Mac layout |
| `app/web/index.html` | The web version of the customer app |
| `shop/src/ios/BCGD/` | Doorstock screens, data model, scanning and sync |
| `shop/src/macos/Sources/` | The Mac copy of those screens, checked in CI to match |
| `shop/src/dashboard/src/` | The React dashboard |

## Bookings and data

The site and the customer apps send a booking to one table through a shared API at api.jaybulb.com, whose code lives outside this repo. Doorstock and the dashboard read those leads and turn them into jobs.

Doorstock works signed out, with everything on the device. In a shared shop it sends stock counts as differences, so two people counting at once both count, then pulls what changed elsewhere. The sign-in token is kept in the Keychain. The dashboard keeps parts and history in the browser.

## Build and test

`node build.js` builds the site and `node --test` builds and checks it. The apps are generated with XcodeGen. `test.yml` runs the site tests, `ios.yml` walks the customer app in a simulator, and `shop.yml` checks and builds Doorstock.

## Deploy

The built site is deployed to Cloudflare Pages with `wrangler pages deploy`. Building with `SITE` set to the company's real address writes a separate copy for a future switch, described in `docs/switch.md`.
