#!/usr/bin/env python3
"""Blend two open fonts, outline by outline, into Best Choice Sans.

blend.py <A.ttf> <B.ttf> <out.ttf> [t]     t = how much of B (0..1)

A is Choice Display Bold (the shop's headings, cut from Barlow Condensed), B is Inter Bold (an open
font close to San Francisco, whose own licence does not allow changes). For each letter: both
outlines are walked at even steps, matched point to point where they have the same place and
direction, mixed, and drawn again as clean lines and curves. Letters built differently in the two
fonts are taken from A, widened to match.
"""
import sys, math
import numpy as np
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.fontBuilder import FontBuilder

A, B, OUT = sys.argv[1:4]
T = float(sys.argv[4]) if len(sys.argv) > 4 else 0.5
STYLE = sys.argv[5] if len(sys.argv) > 5 else 'Bold'
WEIGHT = {'Regular': 400, 'SemiBold': 600, 'Bold': 700}[STYLE]
UPM, N = 1000, 360
CHARS = [chr(c) for c in range(0x20, 0x7F)] + list("\u00a0\u00a9\u00ae\u00b7\u00e9\u00e8\u00e0\u00e7\u00f1\u00fc\u00f6\u00e4\u00c9\u2013\u2014\u2018\u2019\u201c\u201d\u2022\u2026\u2122")


class Face:
    def __init__(self, path):
        self.f = TTFont(path)
        self.k = UPM / self.f["head"].unitsPerEm
        self.gs, self.cmap = self.f.getGlyphSet(), self.f.getBestCmap()
        os2 = self.f["OS/2"]
        self.cap, self.xh = os2.sCapHeight * self.k, os2.sxHeight * self.k

    def glyph(self, ch):
        name = self.cmap.get(ord(ch))
        if name is None:
            return None
        pen = DecomposingRecordingPen(self.gs)
        self.gs[name].draw(pen)
        return self.gs[name].width * self.k, segments(pen.value, self.k)


def segments(rec, k):
    """Contours as lists of ('L', p0, p1) and ('C', p0, c1, c2, p1)."""
    out, cur, p0, start = [], [], None, None
    v = lambda p: np.array(p, float) * k
    def quad(p, q, r):
        cur.append(("C", p, p + (q - p) * 2 / 3, r + (q - r) * 2 / 3, r))
    for op, a in rec:
        if op == "moveTo":
            cur, p0 = [], v(a[0]); start = p0
        elif op == "lineTo":
            p = v(a[0])
            if np.linalg.norm(p - p0) > 0.01: cur.append(("L", p0, p))
            p0 = p
        elif op == "curveTo":
            c1, c2, p = map(v, a); cur.append(("C", p0, c1, c2, p)); p0 = p
        elif op == "qCurveTo":
            pts = [v(x) if x is not None else None for x in a]
            if pts[-1] is None:                      # a ring with no on-curve point
                offs = pts[:-1]; start = p0 = (offs[-1] + offs[0]) / 2; pts = offs + [p0]
            offs, end = pts[:-1], pts[-1]
            for i, q in enumerate(offs):
                r = end if i == len(offs) - 1 else (q + offs[i + 1]) / 2
                quad(p0, q, r); p0 = r
            if not offs:
                if np.linalg.norm(end - p0) > 0.01: cur.append(("L", p0, end))
                p0 = end
        elif op in ("closePath", "endPath"):
            if np.linalg.norm(start - p0) > 0.01: cur.append(("L", p0, start))
            if cur: out.append(cur)
    return out


def bez(s, t):
    t = t[:, None]
    if s[0] == "L": return s[1] + (s[2] - s[1]) * t
    _, p, a, b, q = s
    return (1 - t) ** 3 * p + 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t * t * b + t ** 3 * q


def area(p):
    x, y = p[:, 0], p[:, 1]
    return 0.5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)


def walk(contour):
    """Even steps around a contour that always land on its corners. Returns points, directions, corner flags."""
    dirs = lambda s: ((s[2] - s[1], s[2] - s[1]) if s[0] == "L" else
                      (next(d for d in (s[2] - s[1], s[3] - s[1], s[4] - s[1]) if np.linalg.norm(d) > 1e-6),
                       next(d for d in (s[4] - s[3], s[4] - s[2], s[4] - s[1]) if np.linalg.norm(d) > 1e-6)))
    u = lambda d: d / np.linalg.norm(d)
    fine = [bez(s, np.linspace(0, 1, 65)) for s in contour]
    lens = [np.sum(np.linalg.norm(np.diff(f, axis=0), axis=1)) for f in fine]
    total = sum(lens)
    pts, tan, corner = [], [], []
    for i, s in enumerate(contour):
        n = max(2, round(N * lens[i] / total))
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(fine[i], axis=0), axis=1))])
        at = np.linspace(0, d[-1], n + 1)[:-1]
        p = np.stack([np.interp(at, d, fine[i][:, j]) for j in (0, 1)], 1)
        g = np.gradient(fine[i], axis=0); g = np.stack([np.interp(at, d, g[:, j]) for j in (0, 1)], 1)
        g /= np.maximum(np.linalg.norm(g, axis=1)[:, None], 1e-9)
        inn, outt = u(dirs(contour[i - 1])[1]), u(dirs(s)[0])
        turn = math.degrees(math.acos(max(-1, min(1, float(inn @ outt)))))
        flag = np.zeros(n, bool); flag[0] = turn > 24
        if flag[0]: g[0] = u(inn + outt) if np.linalg.norm(inn + outt) > 1e-6 else outt
        pts.append(p); tan.append(g); corner.append(flag)
    return np.concatenate(pts), np.concatenate(tan), np.concatenate(corner)


def match(a, b):
    """Pair two closed walks in order (dynamic time warping), trying several starting points."""
    (pa, ta, ca), (pb, tb, cb) = a, b
    norm = lambda p: (p - p.min(0)) / np.maximum(np.ptp(p, axis=0), 1)
    qa, qb = norm(pa), norm(pb)
    base = (np.sum((qa[:, None] - qb[None]) ** 2, 2) * 6 + (1 - ta @ tb.T) * 0.9
            + 0.35 * (ca[:, None] != cb[None]))
    # start on the corner of A (or its lowest left point) that B answers best
    starts = np.flatnonzero(ca) if ca.any() else np.array([np.argmin(qa.sum(1))])
    i0 = starts[np.argmin(base[starts].min(1))]
    order = np.argsort(base[i0])
    best = None
    tried = []
    for j0 in order:
        if len(tried) >= 4: break
        if any(min(abs(j0 - x), len(pb) - abs(j0 - x)) < 12 for x in tried): continue
        tried.append(j0)
        C = np.roll(np.roll(base, -i0, 0), -j0, 1)
        C = np.concatenate([C, C[:, :1]], 1); C = np.concatenate([C, C[:1]], 0)
        n, m = C.shape
        D = np.full((n, m), np.inf); D[0, 0] = C[0, 0]; step = np.zeros((n, m), np.int8)
        for i in range(n):
            for j in range(m):
                if i == j == 0: continue
                o = (D[i-1, j-1] if i and j else np.inf, D[i-1, j] + 0.02 if i else np.inf, D[i, j-1] + 0.02 if j else np.inf)
                k = 0 if o[0] <= o[1] and o[0] <= o[2] else 1 if o[1] <= o[2] else 2
                D[i, j] = C[i, j] + o[k]; step[i, j] = k
        if best is None or D[-1, -1] < best[0]:
            path, i, j = [], n - 1, m - 1
            while i or j:
                path.append((i, j)); k = step[i, j]
                i, j = (i - 1, j - 1) if k == 0 else (i - 1, j) if k == 1 else (i, j - 1)
            path.append((0, 0)); path.reverse()
            best = (D[-1, -1], [((i + i0) % len(pa), (j + j0) % len(pb)) for i, j in path[:-1]])
    return best


# --- drawing again: lines where it is straight, fitted curves elsewhere ---------------------------------------

def fit(p, t0, t1, tol, out, depth=0):
    """Schneider's curve fit, splitting where one cubic is not enough."""
    n = len(p)
    chord = np.linalg.norm(p[-1] - p[0])
    if n < 3 or chord < 0.5:
        out.append(("C", p[0], p[0] + t0 * chord / 3, p[-1] + t1 * chord / 3, p[-1])); return
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); s /= s[-1]
    for _ in range(12):
        b0, b1, b2, b3 = (1 - s) ** 3, 3 * s * (1 - s) ** 2, 3 * s * s * (1 - s), s ** 3
        a1, a2 = b1[:, None] * t0, b2[:, None] * t1
        r = p - (b0 + b1)[:, None] * p[0] - (b2 + b3)[:, None] * p[-1]
        c = np.array([[np.sum(a1 * a1), np.sum(a1 * a2)], [np.sum(a1 * a2), np.sum(a2 * a2)]])
        x = np.array([np.sum(a1 * r), np.sum(a2 * r)])
        det = np.linalg.det(c)
        al = np.linalg.solve(c, x) if abs(det) > 1e-6 else np.array([chord / 3] * 2)
        if min(al) < chord * 0.02: al = np.array([chord / 3] * 2)
        cu = ("C", p[0], p[0] + t0 * al[0], p[-1] + t1 * al[1], p[-1])
        q = bez(cu, s); err = np.linalg.norm(q - p, axis=1)
        if err.max() < tol: out.append(cu); return
        d1 = np.gradient(q, axis=0) / np.maximum(np.gradient(s), 1e-9)[:, None]
        s = np.clip(s - np.sum((q - p) * d1, 1) / np.maximum(np.sum(d1 * d1, 1), 1e-9), 0, 1)
        s = np.maximum.accumulate(s); s[0], s[-1] = 0, 1
    if depth > 6: out.append(cu); return
    # split where the curve runs level or upright if it can, as a type designer would
    d = np.gradient(p, axis=0); k = None
    for ax in (1, 0):
        z = np.flatnonzero(np.diff(np.sign(d[:, ax])) != 0)
        z = z[(z > n * 0.15) & (z < n * 0.85)]
        if len(z): k = int(z[np.argmin(abs(z - n / 2))]); flat = np.array([1.0, 0]) if ax else np.array([0, 1.0]); break
    if k is None: k = int(np.clip(err.argmax(), 2, n - 3)) if n > 5 else n // 2; flat = None
    w = max(1, min(4, k, n - 1 - k)); t = p[k + w] - p[k - w]
    if flat is not None: t = flat * (np.sign(t @ flat) or 1)
    t = t / max(np.linalg.norm(t), 1e-9)
    fit(p[:k + 1], t0, -t, tol, out, depth + 1); fit(p[k:], t, t1, tol, out, depth + 1)


def redraw(p, corner):
    keep = np.linalg.norm(p - np.roll(p, 1, 0), axis=1) > 0.05
    keep |= corner; p, corner = p[keep], corner[keep]
    n = len(p)
    if not corner.any():                            # a ring: start at its lowest point
        s = int(np.argmin(p[:, 1])); p = np.roll(p, -s, 0); ring = np.vstack([p, p[:1]])
        out = []; k = int(np.argmax(p[:, 1])); r = np.array([1.0, 0]) * (np.sign(p[3, 0] - p[0, 0]) or 1)
        fit(ring[:k + 1], r, r, 0.9, out); fit(ring[k:], -r, -r, 0.9, out)
        return out
    ids = np.flatnonzero(corner); out = []
    if len(ids) < 2:                                # one corner makes a run that ends where it starts: add a second anchor
        corner = corner.copy(); corner[int(np.argmax(np.linalg.norm(p - p[ids[0]], axis=1)))] = True
        ids = np.flatnonzero(corner)
    for a, b in zip(ids, np.append(ids[1:], ids[0] + n)):
        run = p[np.arange(a, b + 1) % n]
        out += piece(run)
    return out


def cross2(u, v):
    return u[0] * v[..., 1] - u[1] * v[..., 0]


def piece(run):
    chord = run[-1] - run[0]; L = np.linalg.norm(chord)
    if L < 0.05: return []
    off = np.abs(cross2(chord / L, run - run[0]))
    if off.max() < 0.9 or len(run) < 4: return [("L", run[0], run[-1])]
    # peel straight ends (a stem running into a bowl) off the curve between them
    def straight(r):
        best = 0
        for k in range(6, len(r)):
            c = r[k] - r[0]; l = np.linalg.norm(c)
            if l < 1 or np.abs(cross2(c / l, r[:k + 1] - r[0])).max() > 0.45: break
            best = k
        return best if best and np.linalg.norm(r[best] - r[0]) > 28 else 0
    a, b = straight(run), straight(run[::-1]); e = len(run) - 1 - b
    if a >= e - 3: a, e = (a, len(run) - 1) if a > b else (0, e)
    out, mid = [], run[a:e + 1]
    if a: out.append(("L", run[0], run[a]))
    w = min(3, len(mid) - 1)
    u = lambda d: d / max(np.linalg.norm(d), 1e-9)
    t0 = u(run[a] - run[0]) if a else u(mid[w] - mid[0])
    t1 = u(run[e] - run[-1]) if e < len(run) - 1 else u(mid[-1 - w] - mid[-1])
    for q in (t0, t1):                              # nearly level or upright means level or upright
        for ax in (0, 1):
            if abs(q[ax]) < 0.05: q[ax] = 0
    fit(mid, u(t0), u(t1), 0.9, out)
    if e < len(run) - 1: out.append(("L", run[e], run[-1]))
    return out


# --- put it together ------------------------------------------------------------------------------------------

fa, fb = Face(A), Face(B)
CAP = round(fa.cap * (1 - T) + fb.cap * T); XH = round(fa.xh * (1 - T) + fb.xh * T)
stats, glyphs, widths, cmap = {"blended": [], "from A": []}, {}, {}, {}


def key(c):
    p = np.concatenate([bez(s, np.linspace(0, 1, 9)) for s in c]); return area(p), p.mean(0)


def scale(cs, sx, sy):
    k = np.array([sx, sy]); return [[(s[0], *[q * k for q in s[1:]]) for s in c] for c in cs]


def draw(contours):
    pen = TTGlyphPen(None); q = Cu2QuPen(pen, 0.6, reverse_direction=False)
    r = lambda p: (float(p[0]), float(p[1]))
    for c in contours:
        if not c: continue
        q.moveTo(r(c[0][1]))
        for s in c: q.lineTo(r(s[2])) if s[0] == "L" else q.curveTo(r(s[2]), r(s[3]), r(s[4]))
        q.closePath()
    return pen.glyph()


for ch in CHARS:
    a, b = fa.glyph(ch), fb.glyph(ch)
    if b is None and a is None: continue
    if a is None: a = b
    if b is None: b = a
    name = "space" if ch == " " else f"uni{ord(ch):04X}"
    w = a[0] * (1 - T) + b[0] * T
    ca, cb = a[1], b[1]
    ok = len(ca) == len(cb) and len(ca) > 0
    pairs = []
    if ok:
        left = [(key(c), c) for c in cb]
        for c in sorted(ca, key=lambda c: -abs(key(c)[0])):
            (ar, m) = key(c)
            left.sort(key=lambda x: np.linalg.norm((x[0][1] - m) * [1, 1]) + (1e6 if np.sign(x[0][0]) != np.sign(ar) else 0))
            pairs.append((c, left.pop(0)[1]))
        ok = all(np.sign(key(x)[0]) == np.sign(key(y)[0]) for x, y in pairs)
    new = []
    if ok:
        for x, y in pairs:
            wa, wb = walk(x), walk(y); cost, path = match(wa, wb)
            if cost / len(path) > 0.34: ok = False; break
            i, j = np.array(path).T
            p = wa[0][i] * (1 - T) + wb[0][j] * T
            # a corner stays a corner when both have it; where only one does, trust the matched pair's majority shape
            corner = wa[2][i] & wb[2][j]
            near = lambda f, idx, n: np.array([f[(k + np.arange(-2, 3)) % n].any() for k in idx])
            corner |= (wa[2][i] & near(wb[2], j, len(wb[2]))) | (wb[2][j] & near(wa[2], i, len(wa[2])))
            c2 = np.flatnonzero(corner)                # one corner, not three in a row
            for u, v in zip(c2, c2[1:]):
                if v - u <= 3 and np.linalg.norm(p[u] - p[v]) < 6: corner[v] = False
            r = redraw(p, corner)
            # the gate: every outline must keep the size and place its two sources have, or the letter is not blended
            want_area = key(x)[0] * (1 - T) + key(y)[0] * T
            box = lambda c: np.concatenate([np.concatenate([bez(s, np.linspace(0, 1, 17)) for s in c]).min(0), np.concatenate([bez(s, np.linspace(0, 1, 17)) for s in c]).max(0)])
            if not r or not (0.85 < key(r)[0] / want_area < 1.18) or np.abs(box(r) - (box(x) * (1 - T) + box(y) * T)).max() > 30:
                ok = False; break
            new.append(r)
    if not ok and ca:
        new = scale(ca, w / a[0], CAP / fa.cap)
    stats["blended" if ok else "from A"].append(ch)
    glyphs[name], widths[name], cmap[ord(ch)] = draw(new), round(w), name

order = [".notdef"] + list(glyphs)
glyphs[".notdef"], widths[".notdef"] = TTGlyphPen(None).glyph(), 500
fb_ = FontBuilder(UPM, isTTF=True)
fb_.setupGlyphOrder(order); fb_.setupCharacterMap(cmap); fb_.setupGlyf(glyphs)
fb_.setupHorizontalMetrics({g: (widths[g], fb_.font["glyf"][g].xMin if glyphs[g].numberOfContours else 0) for g in order})
fb_.setupHorizontalHeader(ascent=960, descent=-240)
fb_.setupNameTable({"familyName": "Best Choice Sans", "styleName": STYLE, "psName": "BestChoiceSans-" + STYLE, "fullName": "Best Choice Sans " + STYLE,
                    "uniqueFontIdentifier": "BestChoiceSans-" + STYLE + "-1.0", "version": "Version 1.000",
                    "copyright": "Copyright 2017 The Barlow Project Authors, Copyright 2016 The Inter Project Authors. Blended for Best Choice Garage Doors, 2026.",
                    "licenseDescription": "SIL Open Font License, Version 1.1", "licenseInfoURL": "https://openfontlicense.org"})
fb_.setupOS2(sTypoAscender=960, sTypoDescender=-240, sTypoLineGap=0, usWinAscent=1000, usWinDescent=260, sCapHeight=CAP, sxHeight=XH, usWeightClass=WEIGHT, fsSelection=(0x20 if STYLE == "Bold" else 0x40) | 0x80)
fb_.setupPost()
fb_.font["head"].macStyle = 1 if STYLE == "Bold" else 0
fb_.save(OUT)
print(f"cap {CAP} x {XH}; blended {len(stats['blended'])}: {''.join(stats['blended'])}\nfrom A {len(stats['from A'])}: {''.join(stats['from A'])}")
