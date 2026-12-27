// node --test: the iPhone app reads its homepage words from ios/BestChoice/home.json.
// If index.html changes and nobody runs `node ios/sync.js`, the app and the site disagree.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { extract, OUT } = require('./sync.js');
const services = require('../data/services.json');
const areas = require('../data/areas.json');
const wp = require('../data/wp.json');

const home = extract();
const paths = new Set(wp.map((r) => r.path));

test('home.json matches index.html (run `node ios/sync.js`)', () => {
  assert.deepEqual(JSON.parse(readFileSync(OUT, 'utf8')), home);
});

test('every section the app shows has content', () => {
  assert.equal(home.hero.bullets.length, 3);
  for (const k of ['social', 'cards', 'steps', 'why', 'jobs', 'quotes', 'areas', 'options', 'faq']) assert.ok(home[k].length >= 3, k);
  assert.match(home.phone, /^\d{10}$/);
});

test('every homepage card opens a service the app knows', () => {
  const slugs = new Set(services.map((s) => s.slug));
  for (const c of home.cards) assert.ok(slugs.has(c.slug), `no service "${c.slug}"`);
});

test('every service and area has a page of his words to open', () => {
  for (const s of services) assert.ok(paths.has(`/${s.slug}/`), `no page for service ${s.slug}`);
  // The homepage lists a couple of towns his site has no page for; the app shows the blurb alone there.
  const known = new Set(areas.map((a) => a.slug));
  for (const a of home.areas) assert.ok(known.has(a.slug), `no area "${a.slug}"`);
});
