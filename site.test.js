// Builds the site, then walks it: every internal link, picture and file must exist.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { join } = require('node:path');
const { execFileSync } = require('node:child_process');

execFileSync('node', [join(__dirname, 'build.js')]);
const DIST = join(__dirname, 'dist');
const pages = fs.readdirSync(DIST, { recursive: true }).filter(f => f.endsWith('.html')).map(f => [f, fs.readFileSync(join(DIST, f), 'utf8')]);
const redirects = fs.readFileSync(join(DIST, '_redirects'), 'utf8').split('\n').map(l => l.split(/\s+/)[0]);
const exists = (p) => redirects.includes(p) || [p, p + 'index.html', p + '.html'].some(f => { try { return fs.statSync(join(DIST, f)).isFile(); } catch { return false; } });

test('no internal link, picture or file is broken', () => {
  const bad = new Set();
  for (const [f, h] of pages) for (const [, u] of h.matchAll(/(?:href|src)="(\/(?!\/)[^"#?]*)/g)) if (!exists(decodeURI(u))) bad.add(`${f} -> ${u}`);
  assert.deepEqual([...bad], []);
});

test('every address on his site still works on ours', () => {
  const wp = require('./data/wp.json');
  assert.deepEqual(wp.map(r => r.path).filter(p => !exists(p)), []);
});

test('each page has one h1, a title, a description and alt text', () => {
  for (const [f, h] of pages) {
    // app/web is one page that draws its own screens, a heading each.
    if (/^(brand|support|app\/web)\//.test(f)) continue;
    assert.equal((h.match(/<h1[ >]/g) || []).length, 1, `${f} h1`);
    assert.match(h, /<title>[^<]+<\/title>/, f);
    assert.match(h, /<meta name="description" content="[^"]+"/, f);
    assert.doesNotMatch(h, /<img(?![^>]*\balt=)[^>]*>/, `${f} has a picture without alt`);
    for (const [, j] of h.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)) JSON.parse(j);
  }
});

test('the switch-day build points only at bcgaragedoors.ca and carries his tags', () => {
  execFileSync('node', [join(__dirname, 'build.js')], { env: { ...process.env, SITE: 'https://bcgaragedoors.ca' } });
  const out = join(__dirname, 'dist-switch');
  const files = fs.readdirSync(out, { recursive: true }).filter(f => f.endsWith('.html') && !/^(brand|support)\//.test(f));
  // app/ is our preview of the customer app and stays off his domain.
  assert.equal(files.length, pages.filter(([f]) => !/^(brand|support|app)\//.test(f)).length);
  for (const f of files) {
    const h = fs.readFileSync(join(out, f), 'utf8');
    assert.doesNotMatch(h, /bcgd\.jaybulb\.com/, f);
    assert.equal((h.match(/GTM-T2JQX798/g) || []).length, 1, `${f} tag manager`);
    assert.equal((h.match(/gtag\('config','G-QBFJZW8VSF'\)/g) || []).length, 1, `${f} analytics`);
  }
  const locs = fs.readFileSync(join(out, 'sitemap.xml'), 'utf8').match(/<loc>https:\/\/bcgaragedoors\.ca\//g);
  assert.ok(locs.length >= 100, `only ${locs.length} urls in the sitemap`);
  assert.ok(fs.existsSync(join(out, '.htaccess')));
});

test('the copy on jaybulb.com carries none of his tags', () => {
  for (const [f, h] of pages) assert.doesNotMatch(h, /googletagmanager/, f);
});

test('until switch day our homepage points Google at his', () => {
  const home = (dir) => fs.readFileSync(join(__dirname, dir, 'index.html'), 'utf8');
  assert.match(home('dist'), /<link rel="canonical" href="https:\/\/bcgaragedoors\.ca\/">/);
  assert.match(home('dist-switch'), /<link rel="canonical" href="https:\/\/bcgaragedoors\.ca\/">/);
  assert.doesNotMatch(fs.readFileSync(join(DIST, 'sitemap.xml'), 'utf8'), /<loc>https:\/\/bcgd\.jaybulb\.com\/<\/loc>/);
});

test('service and area pages carry the shop address', () => {
  const { services, areas } = { services: require('./data/services.json'), areas: require('./data/areas.json') };
  for (const f of [...services.map(s => `${s.slug}/index.html`), ...areas.map(a => `service-areas/${a.slug}/index.html`)]) {
    assert.match(fs.readFileSync(join(DIST, f), 'utf8'), /"streetAddress": ?"20690 40th Ave".*"latitude": ?49\.0747/s, f);
  }
});

test('old addresses his WordPress forwards still land on a real page, here and on switch day', () => {
  const ht = fs.readFileSync(join(__dirname, 'switch.htaccess'), 'utf8');
  for (const line of fs.readFileSync(join(__dirname, '_redirects'), 'utf8').trim().split('\n')) {
    const [from, to] = line.split(/\s+/);
    assert.ok(exists(to), `${from} goes to ${to}, which is missing`);
    const rule = [...ht.matchAll(/^RewriteRule \^(\S+) (\S+) \[R=30/gm)].find(([, p]) => new RegExp('^' + p).test(from.slice(1)));
    assert.equal(rule?.[2], to, `${from} in switch.htaccess`);
  }
});
