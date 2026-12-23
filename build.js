#!/usr/bin/env node
// Builds the whole site into dist/. index.html is the one hand-made page: every
// other page borrows its <style>, header and footer. The words come from
// data/*.json. data/wp.json is his own site, pulled by scripts/import-wp.py.
//
//   node build.js
//
// ponytail: string slicing, not a template engine. If index.html ever gains a
// build step of its own, revisit.

import { readFileSync, writeFileSync, mkdirSync, rmSync, cpSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(fileURLToPath(import.meta.url));
const OUT = join(ROOT, 'dist');
// Where this copy lives, and the real site. On the day we switch, set SITE to
// REAL: every canonical, the sitemap and the structured data follow.
const SITE = 'https://bcgd.jaybulb.com';
const REAL = 'https://bcgaragedoors.ca';

const read = (f) => readFileSync(join(ROOT, f), 'utf8');
const json = (f) => JSON.parse(read(f));
const index = read('index.html').replaceAll('https://bcgd.jaybulb.com', SITE);
const services = json('data/services.json');
const areas = json('data/areas.json');
const wp = new Map(json('data/wp.json').map(r => [r.path, r]));
const posts = [...wp.values()].filter(r => r.kind === 'post').sort((a, b) => b.date.localeCompare(a.date));

rmSync(OUT, { recursive: true, force: true });
mkdirSync(OUT);
for (const f of ['brand', 'files', 'fonts', 'img', 'icon.svg', 'icon-192.png', 'icon-512.png', 'icon-512-maskable.png', 'manifest.webmanifest', 'sw.js', 'support', '_redirects', '_headers']) {
  cpSync(join(ROOT, f), join(OUT, f), { recursive: true });
}
writeFileSync(join(OUT, 'index.html'), index);

function slice(start, end, label) {
  const a = index.indexOf(start);
  const b = index.indexOf(end, a + 1);
  if (a === -1 || b === -1) throw new Error(`Could not locate ${label} in index.html`);
  return index.slice(a, b);
}

// Hashed name, because sw.js serves assets from cache and would never see an edit.
const css = slice('<style>', '</style>', 'stylesheet').slice('<style>'.length)
  .replace(/\/\*[\s\S]*?\*\//g, '').replace(/\s+/g, ' ');
const cssFile = `/site.${createHash('sha256').update(css).digest('hex').slice(0, 8)}.css`;
writeFileSync(join(OUT, cssFile), css);

// Sub-pages live in folders, so make the shared chunks root-relative. Their
// "book" buttons go to the contact page instead of the homepage's own form.
const rootRelative = (html) => html
  .replace(/(src|href)="img\//g, '$1="/img/')
  .replaceAll('href="/#contact"', 'href="/contact/"');
const HEADER = rootRelative(slice('<a class="skip"', '<main', 'header')).replace(' class="is-active"', '');
const FOOTER = rootRelative(slice('<!-- FOOTER -->', '</body>', 'footer'));
const BUTTONS = rootRelative(slice('<div class="sx-btns">', '</div>', 'buttons') + '</div>');
const FORM = slice('<div class="booking-form">', '<!-- FAQ -->', 'booking form').split('</form>')[0] + '</form></div>';
const INFO = slice('<dl class="sx-info">', '</dl>', 'contact details') + '</dl>';
const MAP = slice('<iframe class="sx-map"', '</iframe>', 'map') + '</iframe>';
const HEADTAGS = slice('<link rel="manifest"', '</head>', 'head tags');

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const text = (h) => h.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim()
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#x27;/g, "'").replace(/&amp;/g, '&');
const pills = (links) => `<ul class="sx-pills">${links.map(l => `<li><a href="${l.href}">${esc(l.label)}</a></li>`).join('')}</ul>`;
const day = (d) => new Date(`${d}T12:00:00Z`).toLocaleDateString('en-CA', { year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' });

// Width and height stop the page jumping while pictures load.
function webpSize(file) {
  const b = readFileSync(join(ROOT, file));
  const kind = b.toString('latin1', 12, 16);
  if (kind === 'VP8X') return [b.readUIntLE(24, 3) + 1, b.readUIntLE(27, 3) + 1];
  if (kind === 'VP8L') { const n = b.readUInt32LE(21); return [(n & 0x3fff) + 1, ((n >> 14) & 0x3fff) + 1]; }
  return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
}
const img = (name, alt, attrs = 'loading="lazy"') => {
  const [w, h] = webpSize(`img/wp/${name}`);
  return `<img src="/img/wp/${name}" alt="${alt}" width="${w}" height="${h}" ${attrs}>`;
};
const prose = (body) => body
  .replace(/<img src="\/img\/wp\/([^"]+)" alt="([^"]*)">/g, (_, n, alt) => img(n, alt))
  // Three or more heading-and-line pairs in a row sit side by side, like his cards.
  .replace(/(?:<h3>(?:(?!<\/h3>).)*<\/h3>\n<p>(?:(?!<\/p>).){1,320}<\/p>\n?){3,}/gs, (m) => `<div class="sx-duo">${m.replace(/<h3>/g, '<div><h3>').replace(/<\/p>/g, '</p></div>')}</div>`)
  .replace(/<table>/g, '<div class="sx-tbl" tabindex="0" role="region" aria-label="Table"><table>').replace(/<\/table>/g, '</table></div>')
  // WordPress writes header rows as plain cells.
  .replace(/<table>(<tbody>)?<tr>(.*?)<\/tr>/gs, (_, tb = '', row) => `<table>${tb}<tr>${row.replace(/<td>/g, '<th scope="col">').replace(/<\/td>/g, '</th>')}</tr>`);

const paths = ['/'];

// source: this page carries his words, so until the switch Google is told his
// page is the original and ours never competes with it.
function page({ path, title, description, h1, lead = '', eyebrow = '', trail = [], image, jsonLd = {}, body, source = false, noindex = false }) {
  const url = SITE + path;
  const canonical = (source ? REAL : SITE) + path;
  if (canonical === url && !noindex) paths.push(path);
  const crumbs = [{ href: '/', label: 'Home' }, ...trail, { href: path, label: h1 }];
  const faqs = [...body.matchAll(/<details><summary>(.*?)<\/summary>(.*?)<\/details>/gs)];
  const graph = [
    { ...jsonLd },
    { '@type': 'BreadcrumbList', itemListElement: crumbs.map((c, i) => ({ '@type': 'ListItem', position: i + 1, name: c.label, item: SITE + c.href })) },
    ...(faqs.length ? [{ '@type': 'FAQPage', mainEntity: faqs.map(([, q, a]) => ({ '@type': 'Question', name: text(q), acceptedAnswer: { '@type': 'Answer', text: text(a) } })) }] : []),
  ].filter(g => g['@type']);
  const og = `${SITE}${image ? `/img/wp/${image}` : '/img/best-choice-garage-img-24.jpg'}`;
  const html = `<!DOCTYPE html>
<html lang="en-CA">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="description" content="${esc(description)}">
    <title>${esc(title)}</title>
    ${noindex ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${canonical}">`}
    <meta property="og:type" content="${jsonLd['@type'] === 'BlogPosting' ? 'article' : 'website'}">
    <meta property="og:site_name" content="Best Choice Garage Doors">
    <meta property="og:url" content="${url}">
    <meta property="og:title" content="${esc(title)}">
    <meta property="og:description" content="${esc(description)}">
    <meta property="og:image" content="${og}">
    <meta name="twitter:card" content="summary_large_image">
    <link rel="preload" href="/fonts/OpenSans.woff2" as="font" type="font/woff2" crossorigin>
    <link rel="preload" href="/img/planks-carbon-oak.webp" as="image">
    <link rel="preload" href="/fonts/ChoiceDisplay-Bold.woff2" as="font" type="font/woff2" crossorigin>
    <link rel="stylesheet" href="${cssFile}">
    <script type="application/ld+json">${JSON.stringify({ '@context': 'https://schema.org', '@graph': graph }).replace(/</g, '\\u003c')}</script>
    ${HEADTAGS}</head>
<body>
    ${HEADER.replace(`<li><a href="${path}">`, `<li><a href="${path}" class="is-active" aria-current="page">`)}
    <main id="main">
    <section class="sx-subhero${jsonLd['@type'] === 'BlogPosting' ? ' sx-subhero--post' : ''}">
        <div class="sx-wrap">
            <nav class="breadcrumb" aria-label="Breadcrumb">${crumbs.slice(0, -1).map(c => `<a href="${c.href}">${esc(c.label)}</a> <span aria-hidden="true">/</span> `).join('')}<span aria-current="page">${esc(h1)}</span></nav>
            <h1>${esc(h1)}</h1>
            ${lead ? `<p>${esc(lead)}</p>` : ''}${eyebrow}
            ${BUTTONS}
        </div>
    </section>

    <section class="sx-subbody">
        <div class="sx-wrap">
${body}
        </div>
    </section>
    </main>
${FOOTER}
</body>
</html>
`;
  const file = join(OUT, path.endsWith('/') ? `${path}index.html` : path.replace(/(\.html)?$/, '.html'));
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, html);
}

// One of his pages in our layout. Extra parts go above or below his words.
function his(path, { before = '', after = '', words = true, ...rest } = {}) {
  const r = wp.get(path);
  if (!r) throw new Error(`${path} is missing from data/wp.json`);
  page({
    path, title: r.title, description: r.description, h1: r.h1, source: true,
    jsonLd: { '@type': 'WebPage', name: r.h1, url: SITE + path },
    ...rest,
    body: [before, words && r.body ? `<div class="sx-prose">${prose(r.body)}</div>` : '', after].filter(Boolean).join('\n'),
  });
}

const BUSINESS = { '@type': 'LocalBusiness', '@id': `${SITE}/#business`, name: 'Best Choice Garage Doors', telephone: '+1-604-240-0180' };
const serviceLinks = services.map(s => ({ href: `/${s.slug}/`, label: s.name }));
const areaLinks = areas.map(a => ({ href: `/service-areas/${a.slug}/`, label: a.name.replace(/^the /, '') }));
const more = (heading, links) => `<div class="sx-more sx-center"><h2>${heading}</h2>${pills(links)}</div>`;
const tiles = (items) => `<div class="sx-tiles">${items.map(i => `<div class="sx-tile"><p>${esc(i)}</p></div>`).join('')}</div>`;
const link = (l, p) => `<a class="sx-tile" href="${l.href}"><h2 class="sx-tile-h">${esc(l.label)}</h2><p>${esc(p)}</p></a>`;

const AREA = { href: '/service-areas/', label: 'Service Areas' };
const SERVICE = { href: '/services/', label: 'Services' };
const BLOG = { href: '/blogs/', label: 'Blog' };

for (const s of services) {
  const path = `/${s.slug}/`;
  his(path, {
    lead: s.lead, trail: [SERVICE],
    before: `<div class="sx-prose sx-signs"><h2>Signs you need this</h2>${tiles(s.signs)}</div>`,
    after: more('Other repairs we handle', serviceLinks.filter(l => l.href !== path)),
    jsonLd: { '@type': 'Service', name: s.name, serviceType: s.name, description: s.lead, areaServed: areas.map(a => ({ '@type': 'City', name: a.name })), provider: BUSINESS },
  });
}

for (const a of areas) {
  const path = `/service-areas/${a.slug}/`;
  const parts = {
    lead: a.blurb, trail: [AREA],
    after: more('Other areas we serve', areaLinks.filter(l => l.href !== path)),
    jsonLd: { ...BUSINESS, url: SITE + path, areaServed: { '@type': 'City', name: a.name, containedInPlace: { '@type': 'AdministrativeArea', name: 'British Columbia' } } },
  };
  if (wp.has(path)) his(path, parts);
  else page({ // Vancouver: ours only, he has no page for the city itself.
    ...parts, path,
    title: `Garage Door Repair in ${a.name}, BC | Best Choice`,
    description: `Family-owned garage door repair serving ${a.name}, BC. 30+ years and 24/7 emergency service. Call (604) 240-0180.`,
    h1: `Garage Door Repair in ${a.name}, BC`,
    body: `<h2>What we do in ${a.name}</h2>${tiles(['Springs and cables', 'Rollers, hinges and track', 'Remotes and keypads', '24/7 emergency repair'])}${parts.after}`,
  });
}

his('/services/', { before: `<div class="sx-tiles">${services.map((s, i) => link(serviceLinks[i], s.lead)).join('')}</div><div class="sx-gap"></div>` });
his('/service-areas/', {
  lead: 'Based in Langley, working all over the Lower Mainland.',
  before: `<div class="sx-tiles">${areas.map((a, i) => link(areaLinks[i], wp.get(areaLinks[i].href)?.description ?? a.blurb)).join('')}</div><div class="sx-gap"></div>`, after: MAP,
});
his('/about-us/', {});
his('/tips/', { after: more('More from the blog', posts.slice(0, 6).map(p => ({ href: p.path, label: p.h1 }))) });
his('/specials/', {});
his('/contact/', {
  words: false,
  lead: 'Questions, or want a free estimate? Call, email or send the form. We answer any time, day or night.',
  before: `<div class="sx-split sx-contact"><div><h2>Reach us any time</h2>${INFO}</div>${FORM}</div>${MAP}`,
  after: more('We proudly serve', areaLinks),
});
his('/thank-you/', { noindex: true });

const reviews = json('data/reviews.json');
const stars = '<div class="review-stars" role="img" aria-label="5 out of 5 stars">★★★★★</div>';
his('/reviews/', {
  words: false,
  lead: 'Thirty years of people telling their neighbours about us.',
  before: `<div class="reviews-grid">${reviews.map(r => `<figure class="review-card">${stars}<blockquote class="review-text">${esc(r.text)}</blockquote><figcaption class="review-author">${esc(r.name)}</figcaption></figure>`).join('')}</div>
    <div class="sx-more sx-center"><h2>Had us out? Tell people how it went.</h2>${pills([{ href: 'https://g.co/kgs/Hwo4qVZ', label: 'Google' }, { href: 'https://yelp.com/biz/best-choice-garage-door-langley-2', label: 'Yelp' }, { href: 'https://facebook.com/bestchoicegarage/', label: 'Facebook' }])}</div>`,
});

const card = (p) => `<a class="sx-tile" href="${p.path}">${img(p.image, '')}<h2 class="sx-tile-h">${esc(p.h1)}</h2><time datetime="${p.date}">${day(p.date)}</time></a>`;
his('/blogs/', { words: false, lead: 'Straight answers about garage doors, from the people who fix them.', before: `<div class="sx-tiles sx-posts">${posts.map(card).join('')}</div>` });

posts.forEach((p, i) => his(p.path, {
  trail: [BLOG], image: p.image,
  eyebrow: `<p class="sx-date"><time datetime="${p.date}">${day(p.date)}</time></p>`,
  before: img(p.image, esc(p.alt), 'class="sx-post-img" fetchpriority="high"'),
  after: `<div class="sx-more"><h2 class="sx-center">Keep reading</h2><div class="sx-tiles">${[1, 2, 3].map(n => card(posts[(i + n) % posts.length])).join('')}</div></div>`,
  jsonLd: {
    '@type': 'BlogPosting', headline: p.h1, description: p.description, image: `${SITE}/img/wp/${p.image}`,
    datePublished: p.date, dateModified: p.modified, mainEntityOfPage: SITE + p.path,
    author: { '@type': 'Organization', name: 'Best Choice Garage Doors', url: `${SITE}/` }, publisher: BUSINESS,
  },
}));

// Our own, not his: it describes what this site really does with your details.
page({
  path: '/privacy', title: 'Privacy Policy | Best Choice Garage Doors',
  description: 'How Best Choice Garage Doors handles the details you send through the booking form.',
  h1: 'Privacy Policy', body: `<div class="sx-prose">${read('data/privacy.html')}</div>`,
});

// Cloudflare Pages serves this with a real 404 status. Without it, unknown
// paths return 200 with the homepage, which reads as a soft-404 to crawlers.
page({
  path: '/404.html', noindex: true,
  title: 'Page not found | Best Choice Garage Doors',
  description: 'That page does not exist. Call (604) 240-0180 for garage door repair in Langley and the Lower Mainland.',
  h1: 'Page not found',
  lead: 'That page does not exist, but the door still needs fixing. Call us and we will sort it out.',
  body: more('Try one of these', serviceLinks),
});

const today = new Date().toISOString().slice(0, 10);
writeFileSync(join(OUT, 'sitemap.xml'), `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${paths.map(p => `  <url><loc>${SITE}${p}</loc><lastmod>${wp.get(p)?.modified ?? today}</lastmod></url>`).join('\n')}
</urlset>
`);
writeFileSync(join(OUT, 'robots.txt'), `User-agent: *\nAllow: /\n\nSitemap: ${SITE}/sitemap.xml\n`);

console.log(`Built ${services.length} services, ${areas.length} areas, ${posts.length} posts. ${paths.length} urls in the sitemap.`);
