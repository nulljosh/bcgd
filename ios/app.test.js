// node --test: the iPhone, Mac and web apps book the same way the website's form does.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const read = (p) => readFileSync(`${__dirname}/../${p}`, 'utf8');

const site = read('index.html');
const web = read('app/web/index.html');
const swift = read('ios/BestChoice/Flow.swift');
const shop = read('ios/BestChoice/App.swift');

const options = [...site.match(/<select name="service"[\s\S]*?<\/select>/)[0].matchAll(/<option>(.*?)<\/option>/g)].map((m) => m[1]);
const pairs = (source, pattern) => [...source.matchAll(pattern)].map((m) => `${m[1]} > ${m[2]}`);
const inWeb = pairs(web, /words: '([^']+)', service: '([^']+)'/g);
const inSwift = pairs(swift, /words: "([^"]+)", service: "([^"]+)"/g);

test('every problem books a service the website form has', () => {
  assert.ok(inWeb.length >= 6);
  for (const pair of inWeb) assert.ok(options.includes(pair.split(' > ')[1]), pair);
});

test('the web app and the iPhone app offer the same problems', () => {
  assert.deepEqual(inWeb, inSwift);
});

test('every app calls the number on the website', () => {
  const phone = site.match(/href="tel:\+?1?(\d{10})"/)[1];
  assert.ok(web.includes(`const PHONE = '${phone}'`), 'web');
  assert.ok(shop.includes(`phone = "${phone}"`), 'iPhone and Mac');
});
