// Pulls the homepage's own words out of index.html into ios/BestChoice/home.json, so the
// app says what the website says. Run `node ios/sync.js` after editing the homepage;
// ios/home.test.js fails if the two drift apart.
const { readFileSync, writeFileSync } = require('node:fs');
const { join } = require('node:path');

const ROOT = join(__dirname, '..');
const OUT = join(__dirname, 'BestChoice', 'home.json');

const text = (h) => h.replace(/<svg[\s\S]*?<\/svg>/g, '').replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim()
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#x27;|&#39;/g, "'").replace(/&amp;/g, '&');

function extract() {
  const html = readFileSync(join(ROOT, 'index.html'), 'utf8');
  const main = html.slice(html.indexOf('<main'), html.indexOf('<!-- FOOTER -->'));
  const between = (a, b) => {
    const i = main.indexOf(a);
    const j = main.indexOf(b, i + a.length);
    if (i === -1 || j === -1) throw new Error(`index.html: could not find ${a}`);
    return main.slice(i, j);
  };
  const all = (chunk, re, map) => [...chunk.matchAll(re)].map(map);
  const pairs = (chunk) => all(chunk, /<h3>([\s\S]*?)<\/h3>\s*<p>([\s\S]*?)<\/p>/g, (m) => ({ title: text(m[1]), text: text(m[2]) }));

  const hero = between('<!-- HERO', '<!-- INDUSTRY LEADING -->');
  const lead = between('<!-- INDUSTRY LEADING -->', '<div class="sx-btns">');
  const services = between('class="sx-services', '<!-- PROCESS -->');
  const home = {
    phone: text(main.match(/href="tel:(\d+)"/)[1]),
    email: main.match(/href="mailto:([^"]+)"/)[1],
    hero: {
      title: text(hero.match(/<h1>([\s\S]*?)<\/h1>/)[1]),
      sub: text(hero.match(/<p class="sx-hero-sub">([\s\S]*?)<\/p>/)[1]),
      bullets: all(hero.match(/<ul class="sx-bullets">([\s\S]*?)<\/ul>/)[1], /<li>([\s\S]*?)<\/li>/g, (m) => text(m[1])),
    },
    lead: {
      title: text(lead.match(/<h2>([\s\S]*?)<\/h2>/)[1]),
      text: text(lead.match(/<p>([\s\S]*?)<\/p>/)[1]),
    },
    leadImage: main.match(/<div class="sx-lead-photo"><img src="img\/([^"]+)"/)[1],
    three: (() => {
      const c = between('<!-- THREE GENERATIONS -->', '<!-- SERVICES -->');
      return { title: text(c.match(/<h2>([\s\S]*?)<\/h2>/)[1]), text: text(c.match(/<p>([\s\S]*?)<\/p>/)[1]) };
    })(),
    video: (() => {
      const [, caption, id, image] = hero.match(/<div class="sx-hero-video"><p>([\s\S]*?)<\/p><button[^>]*data-yt="([^"]+)"[^>]*><img src="img\/([^"]+)"/);
      return { caption: text(caption), id, image };
    })(),
    social: [...new Set(all(html, /href="(https:\/\/(?:facebook|instagram|twitter|youtube)\.com\/[^"]+)"/g, (m) => m[1]))],
    servicesTitle: text(services.match(/<h2[^>]*>([\s\S]*?)<\/h2>/)[1]),
    cards: all(services, /<a class="sx-card" href="\/([^"/]+)\/">[\s\S]*?<h3>([\s\S]*?)<\/h3><p>([\s\S]*?)<\/p>/g,
      (m) => ({ slug: m[1], title: text(m[2]), text: text(m[3]) })),
    steps: pairs(between('<!-- PROCESS -->', '<!-- WHY -->')),
    why: pairs(between('<!-- WHY -->', '<!-- JOB PHOTOS -->')),
    jobs: all(between('<!-- JOB PHOTOS -->', '<!-- REVIEWS -->'), /<img src="img\/([^"]+)"[^>]*alt="([^"]*)"[^>]*><figcaption>([\s\S]*?)<\/figcaption>/g,
      (m) => ({ image: m[1], alt: text(m[2]), caption: text(m[3]) })),
    quotes: all(between('<!-- REVIEWS -->', '<!-- AREAS -->'), /<p class="review-text">([\s\S]*?)<\/p><div class="review-author">([\s\S]*?)<\/div>/g,
      (m) => ({ text: text(m[1]).replace(/^"|"$/g, ''), name: text(m[2]) })),
    areas: all(between('<!-- AREAS -->', '<!-- MAP -->'), /<a href="\/service-areas\/([^"/]+)\/">([\s\S]*?)<\/a>/g, (m) => ({ slug: m[1], name: text(m[2]) })),
    options: all(main.match(/<select name="service"[\s\S]*?<\/select>/)[0], /<option>([\s\S]*?)<\/option>/g, (m) => text(m[1])),
    faq: all(main, /<summary class="faq-question">([\s\S]*?)<\/summary><div class="faq-answer-inner">([\s\S]*?)<\/div>/g, (m) => ({ q: text(m[1]), a: text(m[2]) })),
  };
  for (const [k, v] of Object.entries(home)) {
    if (Array.isArray(v) && v.length === 0) throw new Error(`index.html: nothing found for ${k}`);
  }
  return home;
}

module.exports = { extract, OUT };

if (require.main === module) {
  writeFileSync(OUT, JSON.stringify(extract(), null, 2) + '\n');
  console.log(`wrote ${OUT}`);
}
