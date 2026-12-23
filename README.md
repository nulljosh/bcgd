<div align="center">

<img src="icon.svg" alt="BC Garage Doors" width="80" />

![License: MIT](https://img.shields.io/badge/license-MIT-1B5959)

[bcgd.jaybulb.com](https://bcgd.jaybulb.com)

</div>

A redesign of [bcgaragedoors.ca](https://bcgaragedoors.ca), the site for Best Choice Garage Doors, a family repair shop in Langley, BC. This is the proposed replacement. The shop's real site is still the WordPress one.

## Features

- Call and book buttons on every page, with a booking form that saves the request
- A page for each of the 12 repairs and 15 cities
- Plain static HTML, no framework and no packages to install

## Build

`index.html` is written by hand and holds the styles, header and footer. The service and city pages are made from it and the files in `data/`.

```bash
node build.js   # rebuild the pages and sitemap.xml
node --test     # run the tests
```

## Related

[Doorstock](https://github.com/nulljosh/doorstock) tracks the stock and jobs, and picks up the bookings made here.

## License

MIT
