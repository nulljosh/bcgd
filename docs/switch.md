# The switch

Pages with his words have a canonical to bcgaragedoors.ca, so this copy never competes with him on Google. `SITE=https://bcgaragedoors.ca node build.js` makes the version that replaces his site, in `dist-switch/`: his address everywhere, his two working Google tags, a privacy page that says so, and an `.htaccess`.

Put it on his existing Hostinger hosting. Don't move the nameservers: his email runs through webnames.ca on the same domain, and a DNS move can cut it off.

1. Full backup from the Hostinger panel, files and database. The public copy in labs `_attic/` has no database.
2. The API must let bcgaragedoors.ca post to `bcgd_leads` (`LEAD_ORIGINS` in jaybulb-api), or the form fails there.
3. Move WordPress out of `public_html`, but leave `wp-content/uploads` so old picture links keep working.
4. Upload `dist-switch/`, `.htaccess` included. Clear the LiteSpeed cache.
5. Send one test booking, open an ad link with `?gclid=test`, resubmit the sitemap in Search Console.

To undo it, move WordPress back.

`/lp/garage-door-repair-services/` is where his Google ads land. It shows the shop's own number; the old ad-tracking number was dropped on 2026-12-28.
