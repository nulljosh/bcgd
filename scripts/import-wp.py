#!/usr/bin/env python3
"""Pull the posts and pages of bcgaragedoors.ca into data/wp.json and img/wp/.

    python3 scripts/import-wp.py

Read only on his side. Safe to run again: new posts are added, images already
here are kept. Needs cwebp for the images (brew install webp).
"""
import concurrent.futures as cf, html, json, re, subprocess, tempfile, urllib.request
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = 'https://bcgaragedoors.ca'
IMG = ROOT / 'img/wp'
# Drafts, ad landing pages and numbered leftovers that aren't in his sitemap.
SKIP = re.compile(r'^/$|^/lp/|\d/$|-old/$|^/garage-door-rollers-2/$')
KEEP = {'h2', 'h3', 'h4', 'p', 'ul', 'ol', 'li', 'strong', 'em', 'table', 'thead', 'tbody', 'tr', 'th', 'td', 'details', 'summary', 'br'}
RENAME = {'h1': 'h2', 'b': 'strong', 'i': 'em', 'h5': 'h4', 'h6': 'h4'}
DROP = {'script', 'style', 'svg', 'noscript', 'form', 'iframe', 'button', 'select', 'textarea'}


def get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (Macintosh) Safari/605.1.15'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def path_of(url):
    return re.sub(r'^https?://(www\.)?bcgaragedoors\.ca/?', '/', url)


def local(src):
    """Name of our copy. Drops WordPress's -300x207 so every size shares one file."""
    name = re.sub(r'-\d+x\d+(?=\.\w+$)', '', src.split('?')[0].rsplit('/', 1)[-1])
    return re.sub(r'[^a-z0-9]+', '-', name.rsplit('.', 1)[0].lower()).strip('-') + '.webp'


class Clean(HTMLParser):
    """Keep the words and their structure, drop Elementor's wrappers and styling."""
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out, self.skip, self.links, self.images = [], 0, [], {}

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        tag = RENAME.get(tag, tag)
        if tag in DROP: self.skip += 1
        if self.skip: return
        if tag in KEEP: self.out.append(f'<{tag}>')
        elif tag == 'a':
            href = (a.get('href') or '').strip()
            if re.match(r'https?://(www\.)?bcgaragedoors\.ca', href) and '/wp-content/' not in href:
                href = re.sub(r'/{2,}', '/', path_of(href))
            ok = re.match(r'(https?:|/|tel:|mailto:)', href)
            self.links.append(bool(ok))
            if ok:
                ext = ' target="_blank" rel="noopener"' if href.startswith('http') else ''
                self.out.append(f'<a href="{html.escape(href)}"{ext}>')
        elif tag == 'img':
            src = a.get('data-lazy-src') or a.get('data-src') or a.get('src') or ''
            if src.startswith('http') and '/wp-content/uploads/' in src and not src.endswith('.svg'):
                self.images[local(src)] = re.sub(r'-\d+x\d+(?=\.\w+$)', '', src)
                self.out.append(f'<img src="/img/wp/{local(src)}" alt="{html.escape(a.get("alt") or "")}">')

    def handle_endtag(self, tag):
        tag = RENAME.get(tag, tag)
        if tag in DROP: self.skip = max(0, self.skip - 1); return
        if self.skip: return
        if tag in KEEP and tag != 'br': self.out.append(f'</{tag}>')
        elif tag == 'a' and self.links and self.links.pop(): self.out.append('</a>')
        elif tag == 'div': self.out.append('\n')

    def handle_data(self, d):
        if not self.skip: self.out.append(html.escape(d, quote=False))


def clean(raw):
    c = Clean(); c.feed(raw)
    h = re.sub(r'\s+', ' ', ''.join(c.out))
    h = re.sub(r'<(h[2-4])>\s*<strong>(.*?)</strong>\s*</\1>', r'<\1>\2</\1>', h)
    h = re.sub(r'(<summary>)\s*<h\d>(.*?)</h\d>\s*(</summary>)', r'\1\2\3', h)
    for _ in range(4):  # empty wrappers nest a few deep
        h = re.sub(r'<(p|li|ul|ol|h[2-4]|strong|em|td|a|details|summary)(?: [^>]*)?>(?:\s|<br>)*</\1>', lambda m: '<td></td>' if m[1] == 'td' else ' ', h)
    h = re.sub(r'\s*(</?(?:h[2-4]|p|ul|ol|li|table|thead|tbody|tr|td|th|details|summary)>)\s*', r'\1', h)
    h = re.sub(r'(</(?:h[2-4]|p|ul|ol|table|details)>)', r'\1\n', h)
    return h.strip(), c.images


BLOCK = re.compile(r'<(/?)(h[2-4]|p|ul|ol|table|details)>|<img[^>]*>')


def tidy(h, ids):
    """Fix what Elementor leaves behind once its styling is gone."""
    # The call and book buttons repeat between every section; our template has its own.
    h = re.sub(r'<a href="[^"]*"[^>]*>\s*(CALL ANYTIME[^<]*|Book a Service|Schedule Your Service Today)\s*</a>', ' ', h, flags=re.I)
    h = re.sub(r'<h\d>\s*For your Garage Door Maintenance &amp; Repair Needs\s*</h\d>', '', h)
    h = re.sub(r'<img src="/img/wp/call-best-choice-garage-door-repairs.webp"[^>]*>', '', h)
    h = re.sub(r'<a [^>]*href="[^"]*/wp-content/[^"]*\.(?:webp|png|jpe?g)"[^>]*>(.*?)</a>', r'\1', h)
    # Links: old ?p= ids, doubled or missing slashes, his ad pages, one stray number.
    h = re.sub(r'href="/\?p=(\d+)"', lambda m: f'href="{ids.get(int(m[1]), "/blogs/")}"', h)
    h = re.sub(r'href="/lp/[^"]*"', 'href="/contact/"', h)
    h = re.sub(r'href="(/[\w/-]*?)/*"', lambda m: f'href="{m[1].rstrip("/")}/"', h)
    h = re.sub(r'href="tel:[^"]*"', 'href="tel:6042400180"', h)
    h = re.sub(r'(<a [^>]*>)\s+', r'\1', re.sub(r'\s+</a>', '</a>', h))
    # Loose text between blocks becomes a paragraph.
    out, depth, last = [], 0, 0
    def loose(t):
        t = t.strip()
        if t: out.append(f'<p>{t}</p>' if re.sub('<[^>]+>', '', t).strip() else '')
    for m in BLOCK.finditer(h):
        if m[0].startswith('<img'):
            if depth == 0: loose(h[last:m.start()]); out.append(m[0]); last = m.end()
        elif not m[1]:
            if depth == 0: loose(h[last:m.start()]); last = m.start()
            depth += 1
        else:
            depth -= 1
            if depth == 0: out.append(h[last:m.end()]); last = m.end()
    loose(h[last:])
    h = '\n'.join(x for x in out if x)
    # Three or more headings in a row with nothing under them are really a list.
    h = re.sub(r'(?:<h([34])>(?:(?!</h).)*</h\1>\s*){3,}(?=<h2|<p|<img|$)', lambda m: listify(m[0]) + '\n', h)
    # A heading with an empty section under it is just a bold line.
    h = re.sub(r'<h2>((?:(?!</h2>).)*)</h2>(?=\s*(?:<h2>|$))|<h3>((?:(?!</h3>).)*)</h3>(?=\s*(?:<h2>|$))', lambda m: f'<p><strong>{m[1] or m[2]}</strong></p>', h)
    # A paragraph of nothing but links (his area lists) is a list too.
    h = re.sub(r'<p>((?:<a [^>]*>[^<]*</a>\s*){4,})</p>', lambda m: '<ul>' + re.sub(r'(<a [^>]*>[^<]*</a>)\s*', r'<li>\1</li>', m[1]) + '</ul>', h)
    return h


def listify(run):
    heads = re.findall(r'<h[34]>(.*?)</h[34]>', run)
    return '<ul>' + ''.join(f'<li>{x.strip()}</li>' for x in heads) + '</ul>'


def meta(url):
    """His own search title and description, which the API doesn't give."""
    page = get(url).decode('utf8', 'replace')
    t = re.search(r'<title>(.*?)</title>', page, re.S)
    d = re.search(r'<meta name="description" content="([^"]*)"', page)
    return html.unescape(t[1]).strip() if t else '', html.unescape(d[1]).strip() if d else ''


def fetch_pdfs(rows):
    for row in rows:
        for url in set(re.findall(r'href="(https?://[^"]*/wp-content/[^"]*\.pdf)"', row['body'])):
            name = url.rsplit('/', 1)[-1].lower()
            (ROOT / 'files').mkdir(exist_ok=True)
            (ROOT / 'files' / name).write_bytes(get(url))
            row['body'] = row['body'].replace(f'href="{url}" target="_blank" rel="noopener"', f'href="/files/{name}"')


def fetch_image(name, src):
    out = IMG / name
    if out.exists(): return
    with tempfile.NamedTemporaryFile() as f:
        f.write(get(src)); f.flush()
        subprocess.run(['cwebp', '-quiet', '-q', '78', '-resize', '1200', '0', '-resize_mode', 'down_only', f.name, '-o', str(out)], check=True)


def main():
    IMG.mkdir(parents=True, exist_ok=True)
    raw = []
    for kind, per in (('posts', 50), ('pages', 10)):
        n = 1
        while True:
            try: batch = json.loads(get(f'{SITE}/wp-json/wp/v2/{kind}?per_page={per}&page={n}&_embed=wp:featuredmedia'))
            except urllib.error.HTTPError as e:
                if e.code == 400: break  # past the last page
                raise
            raw += [(kind, p) for p in batch]
            if len(batch) < per: break
            n += 1
    ids = {p['id']: path_of(p['link']) for _, p in raw}
    rows, images = [], {}
    for kind, p in raw:
        path = path_of(p['link'])
        if SKIP.search(path): continue
        content = p['content']['rendered']
        # The page's own h1 beats the menu name WordPress calls the title.
        h1 = re.search(r'<h1[^>]*>(.*?)</h1>', content, re.S)
        if h1: content = content.replace(h1[0], '', 1)
        body, imgs = clean(content)
        body = tidy(body, ids)
        row = {'path': path, 'kind': kind[:-1], 'h1': html.unescape(re.sub('<[^>]+>', '', h1[1] if h1 else p['title']['rendered'])).strip(),
               'date': p['date'][:10], 'modified': p['modified'][:10], 'url': p['link'], 'body': body}
        fm = (p.get('_embedded', {}).get('wp:featuredmedia') or [{}])[0]
        if fm.get('source_url'):
            row['image'], row['alt'] = local(fm['source_url']), fm.get('alt_text') or ''
            imgs[row['image']] = fm['source_url']
        images.update(imgs); rows.append(row)
    with cf.ThreadPoolExecutor(4) as ex:
        for row, (t, d) in zip(rows, ex.map(lambda r: meta(r['url']), rows)):
            row['title'], row['description'] = t, d; del row['url']
        jobs = {ex.submit(fetch_image, n, s): n for n, s in images.items()}
        bad = [f'{jobs[j]}: {j.exception()}' for j in cf.as_completed(jobs) if j.exception()]
    fetch_pdfs(rows)
    rows.sort(key=lambda r: (r['kind'], r['path']))
    (ROOT / 'data/wp.json').write_text(json.dumps(rows, indent=1, ensure_ascii=False) + '\n')
    print(f"{sum(r['kind'] == 'post' for r in rows)} posts, {sum(r['kind'] == 'page' for r in rows)} pages, {len(images)} images", *bad, sep='\n')


if __name__ == '__main__':
    main()
