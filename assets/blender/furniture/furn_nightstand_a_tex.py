"""Texture for the nightstands (furn_nightstand_a, furn_nightstand_b), round 1.

R4, R6, R8, L-036 and L-043: a read cue per surface, flat values only, wear where hands and glasses go,
the 'interior' bake preset. One sheet, two slots: 'wood' (tinted per flat in game: maple, walnut, dark
oak, honey pine, teak, painted white or cream, HouseInteriorTuning.nightstand_colors) and 'hardware'
(the brass island, never tinted).

  furn_nightstand_a.png  256 x 128 (2 x 1 m) at 128 px/m, islands in furn_nightstand_a_layout.py.
    Wood is drawn light and near neutral so the tint is the colour; grain is flat darker streaks one
    texel high that step a row every so often (straight-grain veneer in band A; knotty pine with
    cathedral arches and two knots in band B). Read cues: grain at 1 m, the top's glass ring (A) and
    cigarette burn (B) at 1 m, edges by the geometry's bevels. Chips are single lighter texels on the
    tops' front edges and the drawer fronts' lower edge, where hands go.
    End grain: short stacked dashes. Brass: flat base, a lit row every 5 texels, a dark bottom band.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_nightstand_a_tex.py
Writes the source to game/assets/textures/props_src/, the bake to game/assets/textures/props/, merges
their entries into props/baked.json and props_src/texel.json, writes furn_nightstand_a_tex.json and
prints the verdict.
"""
import hashlib
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import furn_nightstand_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'
NAME = 'furn_nightstand_a.png'

WOOD = (232, 222, 204)        # tinted in game
GRAIN = (220, 208, 188)
GRAIN_D = (206, 192, 170)
KNOT = (160, 138, 110)
KNOT_C = (128, 104, 78)
CHIP = (246, 240, 228)        # raw wood showing through the finish
RING = (172, 156, 130)        # a glass left on the top
BURN = (84, 64, 48)
BURN_RIM = (156, 128, 98)
END = (214, 200, 178)
END_D = (190, 172, 148)
BRASS = (186, 146, 70)
BRASS_LIT = (232, 202, 124)
BRASS_D = (124, 92, 42)


def rgb(c):
    return np.array(c, np.uint8)


class Sheet:
    """Paints in sheet metres (u right, v up)."""

    def __init__(self):
        self.w, self.h = int(L.SHEET_M[0] * PX), int(L.SHEET_M[1] * PX)
        self.img = np.zeros((self.h, self.w, 3), np.uint8)
        self.img[:] = rgb(WOOD)

    def xy(self, u, v):
        return int(math.floor(u * PX)), self.h - 1 - int(math.floor(v * PX))

    def rect(self, u0, v0, u1, v1, col):
        c0, c1 = int(round(u0 * PX)), int(round(u1 * PX))
        r0, r1 = self.h - int(round(v1 * PX)), self.h - int(round(v0 * PX))
        self.img[max(0, r0):max(0, r1), max(0, c0):max(0, c1)] = rgb(col)

    def dot(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img[y, x] = rgb(col)


def streaks(s, rng, u0, v0, u1, v1, rows, dark_share, step):
    """Grain: one-texel streaks along u that drift a row every `step` texels (never a gradient)."""
    x0, x1 = int(u0 * PX), int(u1 * PX)
    ytop, ybot = s.h - int(v1 * PX), s.h - int(v0 * PX)
    for _ in range(rows):
        y = int(rng.integers(ytop, ybot))
        x = int(rng.integers(x0 - 40, x1))
        length = int(rng.integers(20, 90))
        col = GRAIN_D if rng.random() < dark_share else GRAIN
        drift = int(rng.choice([-1, 1]))
        for k in range(length):
            if x + k >= x1:
                break
            if k and k % step == 0 and rng.random() < 0.5:
                y += drift
            if ytop <= y < ybot and x + k >= x0:
                s.dot(x + k, y, col)


def cathedral(s, rng, cu, cv, width, height, rings):
    """Pine figure: nested arches (flat-sawn growth rings) pointing along u, one texel lines."""
    for r in range(rings):
        h = height * (1 - r / rings)
        w = width * (1 - r / (rings + 1))
        n = int(w * PX * 2)
        for i in range(n):
            t = i / max(1, n - 1)
            u = cu + (t - 0.5) * 2 * w * 0.0 + t * w   # runs along u
            dv = h * (1 - (2 * t - 1) ** 2) ** 0.5 if False else h * (1 - abs(2 * t - 1) ** 1.6)
            for sgn in (1, -1):
                x, y = s.xy(u, cv + sgn * dv * 0.5)
                s.dot(x, y, GRAIN_D if r % 2 == 0 else GRAIN)


def knot(s, u, v):
    x, y = s.xy(u, v)
    for dx, dy in ((-1, 0), (0, 0), (1, 0), (-2, 0), (2, 0), (-1, -1), (0, -1), (1, -1), (-1, 1), (0, 1), (1, 1)):
        s.dot(x + dx, y + dy, KNOT)
    s.dot(x, y, KNOT_C)
    s.dot(x + 1, y, KNOT_C)


def band_a(s, rng):
    u0, v0 = L.BAND['a']
    streaks(s, rng, u0, v0, u0 + L.BAND_U, v0 + L.BAND_V, 260, 0.35, 14)
    # the top's glass ring: an open circle of one texel, broken where the glass was lifted off-centre
    ru, rv, rr = L.A_TOP_RING
    cx, cy = s.xy(u0 + L.TOP_U + ru, v0 + rv)
    n = int(2 * math.pi * rr * PX * 1.5)
    for i in range(n):
        a = 2 * math.pi * i / n
        if 0.2 < a < 1.1:
            continue
        s.dot(cx + int(round(math.cos(a) * rr * PX)), cy + int(round(math.sin(a) * rr * PX)), RING)
    # chips on the top's front edge strip (its front face maps to the island's first 25 mm of v)
    for _ in range(5):
        x, y = s.xy(u0 + L.TOP_U + rng.uniform(0.03, 0.44), v0 + rng.uniform(0.0, 0.02))
        s.dot(x, y, CHIP)
    # the drawer front's lower edge (island at u 0.55): a few chips where fingers pull
    for _ in range(4):
        x, y = s.xy(u0 + 0.55 + rng.uniform(0.12, 0.3), v0 + rng.uniform(0.0, 0.012))
        s.dot(x, y, CHIP)


def band_b(s, rng):
    u0, v0 = L.BAND['b']
    streaks(s, rng, u0, v0, u0 + L.BAND_U, v0 + L.BAND_V, 150, 0.5, 9)
    for cu, cv, w, h in ((0.08, 0.22, 0.26, 0.07), (0.62, 0.12, 0.22, 0.06), (0.66, 0.36, 0.24, 0.06),
                         (1.05, 0.25, 0.28, 0.08)):
        cathedral(s, rng, u0 + cu, v0 + cv, w, h, 3)
    for ku, kv in ((0.28, 0.3), (0.84, 0.08), (1.3, 0.38)):
        knot(s, u0 + ku, v0 + kv)
    # a cigarette burn on the top near its front edge: a dark 2 x 1 core in a brown rim
    bu, bv = L.B_TOP_BURN
    x, y = s.xy(u0 + L.TOP_U + bu, v0 + bv)
    for dx in range(-1, 3):
        for dy in (-1, 0, 1):
            s.dot(x + dx, y + dy, BURN_RIM)
    s.dot(x, y, BURN)
    s.dot(x + 1, y, BURN)
    for _ in range(5):
        x, y = s.xy(u0 + L.TOP_U + rng.uniform(0.03, 0.47), v0 + rng.uniform(0.0, 0.02))
        s.dot(x, y, CHIP)


def end_grain(s, rng):
    u0, v0 = L.END_GRAIN
    s.rect(u0, v0, u0 + 0.25, v0 + 0.5, END)
    x0, x1 = int(u0 * PX), int((u0 + 0.25) * PX)
    for y in range(s.h - int((v0 + 0.5) * PX), s.h - int(v0 * PX)):
        if y % 3 == 0:
            for x in range(x0, x1):
                if (x + y * 7) % 5 < 2:
                    s.dot(x, y, END_D)


def brass(s):
    u0, v0 = L.BRASS
    s.rect(u0, v0, u0 + 0.25, v0 + 0.5, BRASS)
    x0, x1 = int(u0 * PX), int((u0 + 0.25) * PX)
    ytop, ybot = s.h - int((v0 + 0.5) * PX), s.h - int(v0 * PX)
    for y in range(ytop, ybot):
        k = (y - ytop) % 5
        if k == 0:
            s.img[y, x0:x1] = rgb(BRASS_LIT)
        elif k == 4:
            s.img[y, x0:x1] = rgb(BRASS_D)


def paint(rng):
    s = Sheet()
    band_a(s, rng)
    band_b(s, rng)
    end_grain(s, rng)
    brass(s)
    return s.img


def bake_one(name, arr):
    src = Image.fromarray(arr, 'RGB')
    src.save(os.path.join(SRC_DIR, name))
    p = print_bake.PRESETS[PRESET]
    baked, edges = print_bake.bake(src, p, 2, with_edges=True)
    baked = baked.resize(src.size, Image.NEAREST)
    edges = edges[::2, ::2]
    out = os.path.join(OUT_DIR, name)
    baked.save(out)
    style = style_check.check(name, src, baked, p, edges)
    cw, ch = texel.effective_px(np.array(Image.open(os.path.join(SRC_DIR, name)).convert('RGBA')))
    dens = PX * max(cw / src.width, ch / src.height)
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    return {'preset': PRESET, 'md5': md5, 'style': style, 'texel_px_per_m': round(dens, 1),
            'size_px': list(src.size)}


def merge_json(path, entries, sort):
    data = json.load(open(path)) if os.path.exists(path) else {}
    data.update(entries)
    with open(path, 'w') as f:
        json.dump(data, f, indent=1 if sort else 2, sort_keys=sort)
        if not sort:
            f.write('\n')


def main():
    rng = np.random.default_rng(1957)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {NAME: bake_one(NAME, paint(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX) for k in res}, False)
    layout = {
        'px_per_m': PX,
        'wood': {'texture': NAME, 'size_px': res[NAME]['size_px']},
        'hardware': {'texture': NAME, 'size_px': res[NAME]['size_px']},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_nightstand_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
