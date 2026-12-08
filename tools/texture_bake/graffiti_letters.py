"""Hand-drawn vector stroke alphabet for graffiti text (no font files, no downloads).

Each glyph is one or more strokes (polylines) in a unit square (0,0 top-left to 1,1 bottom-right).
Round letters (O, C, G, Q, S, B, D, P, R, U, J, digits) are built from sampled circular arcs;
angular letters (A, V, W, X, Z, M, N, K...) are straight polylines, some drawn as a single
continuous zigzag stroke. `arc()` and `quad()` sample curves into the polylines; `layout_word`
places a string of glyphs with slant, a baseline wave, letter overlap and per-letter jitter, and
`rasterize` draws the resulting strokes onto a numpy mask with round caps/joins (so fat strokes
merge into throw-up blobs) and optional per-stroke width variation.
"""
import numpy as np


def arc(cx, cy, r, a0, a1, n=12):
    """A circular arc from a0 to a1 degrees (0=east, 90=south, matches screen y-down) sampled
    into n points: a curve, not a hand-typed polygon."""
    t = np.radians(np.linspace(a0, a1, n))
    return [(cx + r * np.cos(a), cy + r * np.sin(a)) for a in t]


def quad(p0, p1, p2, n=10):
    """A quadratic Bezier (p1 is the control point) sampled into n points."""
    ts = np.linspace(0, 1, n)
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0],
              (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]) for t in ts]


def s_curve(amp=0.3, n=20):
    """A flowing S (or, upside down, a Z) sampled from a sine, not two fiddly arcs."""
    ts = np.linspace(0, 1, n)
    return [(0.5 + amp * np.sin(2 * np.pi * t + np.pi / 2), t) for t in ts]


def star(cx, cy, r_out, r_in, n=5):
    pts = []
    for i in range(n * 2 + 1):
        r = r_out if i % 2 == 0 else r_in
        a = np.radians(-90 + i * (360 / (n * 2)))
        pts.append((cx + r * np.cos(a), cy + r * np.sin(a)))
    return pts


L = lambda *pts: list(pts)  # a straight polyline through the given points, no sampling needed

# Marks (10_art_direction.md asked for a few beyond letters): used as flourishes, not keyed by text.
SYMBOLS = {
    'heart': [arc(0.28, 0.32, 0.22, 165, 405, 10) + [(0.5, 0.92)] + list(reversed(arc(0.72, 0.32, 0.22, 135, 375, 10)))],
    'crown': [L((0.04, 0.9), (0.04, 0.35), (0.25, 0.65), (0.5, 0.1), (0.75, 0.65), (0.96, 0.35), (0.96, 0.9),
                (0.04, 0.9))],
    'arrow': [L((0.04, 0.5), (0.9, 0.5)), L((0.62, 0.2), (0.96, 0.5), (0.62, 0.8))],
    'star': [star(0.5, 0.5, 0.46, 0.19)],
}

# Letterforms: lists of strokes (each a polyline of (x, y) points in the unit glyph square).
GLYPHS = {
    'A': [L((0.05, 1.0), (0.5, 0.0), (0.95, 1.0)), L((0.2, 0.6), (0.8, 0.6))],
    'B': [L((0.12, 0.02), (0.12, 0.98)), arc(0.12, 0.27, 0.25, -95, 95, 9), arc(0.12, 0.73, 0.27, -95, 95, 9)],
    'C': [arc(0.52, 0.5, 0.42, 50, 310, 14)],
    'D': [L((0.12, 0.02), (0.12, 0.98)), arc(0.12, 0.5, 0.45, -85, 85, 12)],
    'E': [L((0.12, 0.0), (0.12, 1.0)), L((0.12, 0.0), (0.85, 0.0)), L((0.12, 0.5), (0.68, 0.5)),
          L((0.12, 1.0), (0.85, 1.0))],
    'F': [L((0.12, 0.0), (0.12, 1.0)), L((0.12, 0.0), (0.85, 0.0)), L((0.12, 0.5), (0.68, 0.5))],
    'G': [arc(0.5, 0.5, 0.42, 30, 320, 14), L((0.52, 0.55), (0.9, 0.55)), L((0.9, 0.55), (0.9, 0.78))],
    'H': [L((0.1, 0.0), (0.1, 1.0)), L((0.9, 0.0), (0.9, 1.0)), L((0.1, 0.5), (0.9, 0.5))],
    'I': [L((0.5, 0.0), (0.5, 1.0)), L((0.28, 0.02), (0.72, 0.02)), L((0.28, 0.98), (0.72, 0.98))],
    'J': [L((0.68, 0.0), (0.68, 0.72))] + [arc(0.42, 0.72, 0.26, 0, 150, 10)],
    'K': [L((0.1, 0.0), (0.1, 1.0)), L((0.92, 0.0), (0.1, 0.52)), L((0.1, 0.52), (0.92, 1.0))],
    'L': [L((0.12, 0.0), (0.12, 1.0)), L((0.12, 1.0), (0.85, 1.0))],
    'M': [L((0.04, 1.0), (0.04, 0.0), (0.5, 0.6), (0.96, 0.0), (0.96, 1.0))],
    'N': [L((0.08, 1.0), (0.08, 0.0), (0.92, 1.0), (0.92, 0.0))],
    'O': [arc(0.5, 0.5, 0.44, 0, 360, 22)],
    'P': [L((0.12, 0.02), (0.12, 0.98)), arc(0.12, 0.28, 0.3, -90, 95, 10)],
    'Q': [arc(0.5, 0.48, 0.42, 0, 360, 20), L((0.55, 0.68), (0.95, 1.02))],
    'R': [L((0.12, 0.02), (0.12, 0.98)), arc(0.12, 0.28, 0.3, -90, 95, 10), L((0.2, 0.56), (0.85, 1.0))],
    'S': [s_curve(0.32, 18)],
    'T': [L((0.05, 0.0), (0.95, 0.0)), L((0.5, 0.0), (0.5, 1.0))],
    'U': [L((0.08, 0.0), (0.08, 0.62))] + [arc(0.5, 0.62, 0.42, 180, 360, 12)] + [L((0.92, 0.62), (0.92, 0.0))],
    'V': [L((0.05, 0.0), (0.5, 1.0), (0.95, 0.0))],
    'W': [L((0.0, 0.0), (0.27, 1.0), (0.5, 0.4), (0.73, 1.0), (1.0, 0.0))],
    'X': [L((0.05, 0.0), (0.95, 1.0)), L((0.95, 0.0), (0.05, 1.0))],
    'Y': [L((0.05, 0.0), (0.5, 0.5), (0.95, 0.0)), L((0.5, 0.5), (0.5, 1.0))],
    'Z': [L((0.05, 0.0), (0.95, 0.0), (0.05, 1.0), (0.95, 1.0))],
    '0': [arc(0.5, 0.5, 0.44, 0, 360, 22)],
    '1': [L((0.28, 0.2), (0.5, 0.0), (0.5, 1.0)), L((0.25, 1.0), (0.75, 1.0))],
    '2': [arc(0.5, 0.26, 0.3, 190, 10, 10), L((0.82, 0.35), (0.08, 1.0)), L((0.08, 1.0), (0.92, 1.0))],
    '3': [arc(0.42, 0.25, 0.28, -100, 100, 10), arc(0.42, 0.75, 0.28, -100, 100, 10)],
    '4': [L((0.65, 0.0), (0.08, 0.7), (0.92, 0.7)), L((0.65, 0.0), (0.65, 1.0))],
    '5': [L((0.85, 0.0), (0.12, 0.0), (0.12, 0.5)), arc(0.35, 0.72, 0.32, 190, 440, 12)],
    '6': [arc(0.42, 0.35, 0.3, 90, 230, 8), arc(0.5, 0.65, 0.33, 0, 360, 16)],
    '7': [L((0.08, 0.0), (0.92, 0.0), (0.35, 1.0))],
    '8': [arc(0.5, 0.27, 0.24, 0, 360, 14), arc(0.5, 0.73, 0.28, 0, 360, 14)],
    '9': [arc(0.5, 0.35, 0.33, 0, 360, 16), arc(0.58, 0.63, 0.3, 270, 410, 8)],
    '!': [L((0.5, 0.0), (0.5, 0.65)), L((0.5, 0.85), (0.5, 0.92))],
    '?': [arc(0.5, 0.28, 0.28, -80, 120, 10), L((0.5, 0.56), (0.5, 0.66)), L((0.5, 0.85), (0.5, 0.92))],
    '+': [L((0.5, 0.1), (0.5, 0.9)), L((0.1, 0.5), (0.9, 0.5))],
    '.': [L((0.5, 0.9), (0.5, 0.96))],
    '-': [L((0.15, 0.5), (0.85, 0.5))],
    ' ': [],
}


def stroke_mask(yy, xx, p0, p1, thickness):
    """Boolean mask of a straight stroke from p0 to p1, `thickness` px wide, round caps (a
    clamped point-to-segment distance gives a capsule, which is what lets consecutive strokes
    in a path merge into one smooth shape for the throw-up bubble letters)."""
    (x0, y0), (x1, y1) = p0, p1
    dx, dy = x1 - x0, y1 - y0
    t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
    dist = np.hypot(xx - (x0 + t * dx), yy - (y0 + t * dy))
    return dist <= max(thickness, 1.0) / 2


def layout_word(text, x0, y0, w, h, rng, slant=0.0, wave=0.0, overlap=0.15, jitter=0.0):
    """Places `text` inside box (x0, y0, w, h) in local cell px. Returns (strokes, xmin, xmax,
    last_point): `strokes` is a list of point-lists in cell-space, ready for `rasterize`; slant
    is a shear in degrees, wave is a per-letter baseline offset in px, overlap shrinks the
    per-letter advance so neighbours run into each other, jitter nudges every point a little."""
    n = max(len(text), 1)
    slot = w / n
    advance = slot * (1 - overlap)
    gw = slot * 1.2
    pivot_y = y0 + h / 2
    shear = np.tan(np.radians(slant))
    strokes = []
    xmin, xmax = x0 + w, x0
    last_point = (x0, y0 + h)
    cursor = x0
    for i, ch in enumerate(text):
        gy0 = y0 + (wave * np.sin(i * 1.3 + 0.4) if wave else 0.0)
        if ch != ' ':
            for raw in GLYPHS.get(ch.upper(), []):
                pts = [(cursor + px * gw + shear * (pivot_y - (gy0 + py * h)), gy0 + py * h) for px, py in raw]
                if jitter:
                    pts = [(x + rng.uniform(-jitter, jitter), y + rng.uniform(-jitter, jitter)) for x, y in pts]
                strokes.append(pts)
                xmin = min(xmin, min(p[0] for p in pts))
                xmax = max(xmax, max(p[0] for p in pts))
                last_point = pts[-1]
        cursor += advance
    if xmax <= xmin:
        xmin, xmax = x0, x0 + w * 0.3
    return strokes, xmin, xmax, last_point


def rasterize(mask, yy, xx, strokes, thickness, rng=None, width_jitter=0.0, connect=False):
    """ORs every stroke into `mask`. width_jitter varies thickness per stroke (hand pressure);
    connect draws a thin link from the end of one stroke to the start of the next (one
    continuous-looking signature instead of separate stamped letters)."""
    prev_end = None
    for s in strokes:
        if len(s) < 2:
            continue
        th = thickness * (rng.uniform(1 - width_jitter, 1 + width_jitter) if (rng is not None and width_jitter) else 1.0)
        if connect and prev_end is not None:
            mask |= stroke_mask(yy, xx, prev_end, s[0], thickness * 0.55)
        for a, b in zip(s[:-1], s[1:]):
            mask |= stroke_mask(yy, xx, a, b, th)
        prev_end = s[-1]


def rasterize_symbol(mask, yy, xx, name, cx, cy, r, thickness):
    for s in SYMBOLS[name]:
        pts = [(cx + (px - 0.5) * 2 * r, cy + (py - 0.5) * 2 * r) for px, py in s]
        for a, b in zip(pts[:-1], pts[1:]):
            mask |= stroke_mask(yy, xx, a, b, thickness)
