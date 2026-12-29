<div align="center">

<img src="icon.svg" alt="Best Choice Garage Doors" width="80" />

![License: MIT](https://img.shields.io/badge/license-MIT-1B5959)

</div>

A redesign of [bcgaragedoors.ca](https://bcgaragedoors.ca), the site for Best Choice Garage Doors, a family repair shop in Langley, BC. This is the proposed replacement. The shop's real site is still the WordPress one.

## Features

- Call and book buttons on every page, with a booking form that saves the request
- A page for each of the 15 repairs and 18 areas, plus all 59 blog posts
- Every address on the current site works here too
- Plain static HTML, no framework and no packages to install
- A customer app that calls or books in three steps: iPhone and Mac in `ios/`, Android, Windows and Linux in `app/web/`

## The app

Version 1.1. [Download for Mac](https://github.com/nulljosh/bcgd/releases/latest/download/BestChoice-mac.zip). What changed in each version is in `docs/changelog.md`.

It uses Best Choice Sans, our own blend of the shop's two fonts and Inter (`scripts/blend-font.py`, SIL Open Font License).

## Build

`index.html` is written by hand and holds the styles, header and footer. Every other page is made from it and the files in `data/`.

```bash
node build.js                  # build the site into dist/
node --test                    # build it, then check every link
python3 scripts/import-wp.py   # pull new posts from the current site
scripts/release-mac.sh         # signed and notarized Mac app, as a zip
```

The app: `cd ios && xcodegen`, then open `BestChoice.xcodeproj`.

## The shop app

`shop/` is the stock and jobs app for iPhone and Mac, with a web dashboard. It picks up the bookings made here. The App Store still lists it as Doorstock.

## License

MIT
