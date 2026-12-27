<div align="center">

<img src="icon.svg" alt="BC Garage Doors" width="80" />

![License: MIT](https://img.shields.io/badge/license-MIT-1B5959)

[bcgd.jaybulb.com](https://bcgd.jaybulb.com)

</div>

A redesign of [bcgaragedoors.ca](https://bcgaragedoors.ca), the site for Best Choice Garage Doors, a family repair shop in Langley, BC. This is the proposed replacement. The shop's real site is still the WordPress one.

## Features

- Call and book buttons on every page, with a booking form that saves the request
- A page for each of the 15 repairs and 18 areas, plus all 59 blog posts
- Every address on the current site works here too
- Plain static HTML, no framework and no packages to install
- An iPhone app in `ios/` with the same words, pictures and booking form

## Build

`index.html` is written by hand and holds the styles, header and footer. Every other page is made from it and the files in `data/`.

```bash
node build.js                  # build the site into dist/
node --test                    # build it, then check every link
python3 scripts/import-wp.py   # pull new posts from the current site
node ios/sync.js               # copy homepage words into the app
```

The app: `cd ios && xcodegen`, then open `BestChoice.xcodeproj`.

## Related

[Doorstock](https://github.com/nulljosh/doorstock) tracks the stock and jobs, and picks up the bookings made here.

## License

MIT
