"""Textures for the walk-up bathroom set (furn_tub_a, furn_toilet_a, furn_sink_a), round 1.

R4, R6, R8 and L-036: a read cue per surface, flat values only (no soft noise, no gradients, no ink), dirt
only where hands and water go, the 'interior' bake preset for fitted fixtures. Landlord fixtures: never
tinted. Two shared sheets at 128 px/m (layout in furn_bath_a_layout.py):

  furn_bath_a_china.png  256 x 256 (2 x 2 m). Slot 'china'.
    Tub basin from above: white glaze, a rust drip from under the spout down the end wall to the drain
    (dark core, orange body, pale halo), a grey soap line round the wall where the bath water stands,
    a chrome drain with a dark hole, chips to black iron round the drain and on the roll by the taps.
    Tub paint band: the outside of the shell and the feet, cream landlord paint over iron, chips to black
    on the roll's underside and on the balls, a darker scuffed row at the floor.
    Toilet bowl from above: white, a tan mineral ring at the water line, faint streaks down from the rim's
    jets at the back, a grey line just inside the rim.
    Sink basin from above: two rust streaks from the tap spouts to the drain, the drain's chrome ring and
    hole, the overflow slot at the front, grey grime round the tap bases on the deck, a chip or two on
    the rim.
    Clean glaze tile; base band (toilet outside, sink pedestal) with a grout-grey floor line.
  furn_bath_a_metal.png  128 x 128 (1 x 1 m). Slot 'metal'. Chrome (a dark reflection row and a bright row
    every six), ivory seat plastic with a mould line, standing water (blue-grey, a lit row), cast iron,
    rubber, and the hot (red) and cold (blue) discs for the tap handles.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_bath_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes to game/assets/textures/props/, merges
their entries into props/baked.json and props_src/texel.json, writes furn_bath_a_tex.json (sizes and
verdicts for the build script) and prints the verdicts.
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
import furn_bath_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'
CHINA = 'furn_bath_a_china.png'
METAL = 'furn_bath_a_metal.png'

GLAZE = (234, 232, 224)
GLAZE_SHADE = (220, 218, 210)
PAINT = (212, 200, 172)       # cream landlord paint on the tub's outside
IRON = (44, 42, 40)
RUST_CORE = (118, 66, 36)
RUST = (156, 96, 52)
RUST_HALO = (204, 168, 128)
SOAP = (196, 192, 180)
MINERAL = (182, 160, 120)
GROUT = (150, 144, 132)
CHROME = (198, 204, 212)
CHROME_D = (112, 118, 128)


def rgb(*c):
    return np.array(c, np.uint8)


class Sheet:
    """Paints in sheet metres (u right, v up), so every island lands where the build's UVs put it."""

    def __init__(self, w, h, base):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 3), np.uint8)
        self.img[:] = rgb(*base)

    def px(self, u, v):
        return int(math.floor(u * PX)), self.h - 1 - int(math.floor(v * PX))

    def rect(self, u0, v0, u1, v1, col):
        c0, c1 = int(round(u0 * PX)), int(round(u1 * PX))
        r0, r1 = self.h - int(round(v1 * PX)), self.h - int(round(v0 * PX))
        self.img[max(0, r0):max(0, r1), max(0, c0):max(0, c1)] = rgb(*col)

    def dot(self, u, v, col, w=1, h=1):
        x, y = self.px(u, v)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img[max(0, y - h + 1):y + 1, max(0, x):x + w] = rgb(*col)

    def ring(self, cu, cv, a, b, n, col, step=0.004):
        """A superellipse outline one texel wide (a soap or mineral line on a wall seen from above)."""
        k = 0.0
        while k < 2 * math.pi:
            c, s = math.cos(k), math.sin(k)
            x = a * math.copysign(abs(c) ** (2 / n), c)
            y = b * math.copysign(abs(s) ** (2 / n), s)
            self.dot(cu + x, cv + y, col)
            k += step

    def disc(self, cu, cv, r, col):
        for i in range(-int(r * PX) - 1, int(r * PX) + 2):
            for j in range(-int(r * PX) - 1, int(r * PX) + 2):
                if (i + 0.5) ** 2 + (j + 0.5) ** 2 <= (r * PX) ** 2:
                    self.dot(cu + i / PX, cv + j / PX, col)


def chip(s, u, v, big=False):
    """A crisp chip to black iron: a 2 x 1 (or 2 x 2) core with a part rust rim (R4: clustered)."""
    s.dot(u - 1 / PX, v, RUST, 4 if big else 3, 1)
    s.dot(u, v - 1 / PX, IRON, 2, 2 if big else 1)


def drip(s, rng, p0, p1, w0, w1):
    """A rust drip from p0 to p1 (sheet metres), w0 to w1 texels wide: pale halo, orange body, dark core,
    in flat steps."""
    n = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1])) * PX) + 1
    for i in range(n + 1):
        t = i / n
        u = p0[0] + (p1[0] - p0[0]) * t
        v = p0[1] + (p1[1] - p0[1]) * t
        w = int(round(w0 + (w1 - w0) * t))
        s.dot(u - (w // 2 + 1) / PX, v, RUST_HALO, w + 2, 1)
        s.dot(u - (w // 2) / PX, v, RUST, w, 1)
        if w >= 3:
            s.dot(u, v, RUST_CORE, 1, 1)
    for _ in range(3):   # a few separate spots along it, where drops dried
        t = rng.uniform(0.2, 0.9)
        s.dot(p0[0] + (p1[0] - p0[0]) * t + rng.choice([-3, 3]) / PX, p0[1] + (p1[1] - p0[1]) * t, RUST, 1, 1)


def drain(s, u, v):
    """Chrome ring round a dark hole, 5 texels across."""
    s.disc(u, v, 0.022, CHROME)
    s.disc(u, v, 0.013, IRON)
    s.dot(u - 2 / PX, v + 1 / PX, CHROME_D, 1, 1)


def tub_uv(x, y):
    return L.TUB_IN_UV0[0] + x + L.TUB_A, L.TUB_IN_UV0[1] + y + L.TUB_B


def toi_uv(x, y):
    return L.TOI_BOWL_UV0[0] + x - L.TOI_BOWL_ORIGIN[0], L.TOI_BOWL_UV0[1] + y - L.TOI_BOWL_ORIGIN[1]


def snk_uv(x, y):
    return L.SNK_BASIN_UV0[0] + x + 0.28, L.SNK_BASIN_UV0[1] + y + 0.21


def china(rng):
    s = Sheet(*L.CHINA_PX, GLAZE)
    # ---- tub basin from above
    r = L.TUB_RINGS
    cu, cv = tub_uv(0.0, 0.0)
    # roll top: a glaze shade line on its outer edge (where the roll turns down) so the lip reads
    s.ring(cu, cv, L.TUB_A - 0.006, L.TUB_B - 0.006, L.TUB_N, GLAZE_SHADE)
    s.ring(cu, cv, L.TUB_A - 0.012, L.TUB_B - 0.012, L.TUB_N, GLAZE_SHADE)
    # rust drip from under the spout to the drain
    su, sv = tub_uv(*L.TUB_SPOUT_TIP)
    du, dv = tub_uv(*L.TUB_DRAIN)
    drip(s, rng, (su, sv), (du, dv), 3, 5)
    s.disc(du, dv, 0.034, RUST_HALO)
    drain(s, du, dv)
    for _ in range(5):   # chips round the drain and on the roll by the taps (hands, dropped things)
        a = rng.uniform(0, 2 * math.pi)
        chip(s, du + math.cos(a) * 0.07, dv + math.sin(a) * 0.06)
    for y in (-0.16, 0.12, 0.2):
        chip(s, *tub_uv(-L.TUB_A + 0.03, y), big=y > 0.15)
    chip(s, *tub_uv(0.4, -L.TUB_B + 0.025))
    chip(s, *tub_uv(-0.1, L.TUB_B - 0.02))
    # ---- tub paint band: outside of the shell and the feet (u around, v = height from the floor)
    v0, v1 = L.TUB_OUT_V
    s.rect(0.0, v0, 2.0, v1, PAINT)
    s.rect(0.0, v0, 2.0, v0 + 2 / PX, (150, 140, 120))            # floor scuff row (the balls)
    s.rect(0.0, v1 - 3 / PX, 2.0, v1, (226, 222, 210))            # the roll's outside: glaze, not paint
    s.rect(0.0, v1 - 4 / PX, 2.0, v1 - 3 / PX, (190, 178, 152))   # paint edge under the roll
    for _ in range(26):   # chips, more at the top (knocks against the roll) and at the floor
        u = rng.uniform(0.02, 1.96)
        v = v1 - rng.uniform(0.01, 0.06) if rng.random() < 0.6 else v0 + rng.uniform(0.005, 0.05)
        chip(s, u, v, big=rng.random() < 0.3)
    for _ in range(6):    # a few drips of the paint itself, run down from the top
        u = rng.uniform(0.05, 1.9)
        n = int(rng.integers(4, 9))
        s.rect(u, v1 - (5 + n) / PX, u + 1 / PX, v1 - 5 / PX, (200, 188, 160))
    # ---- toilet bowl from above
    t = L.TOI_RINGS
    bu, bv = toi_uv(0.0, t[9][0])
    s.ring(bu, bv, t[9][1] + 0.004, t[9][2] + 0.004, L.TOI_N, MINERAL)
    s.ring(bu, bv, t[9][1] + 0.011, t[9][2] + 0.011, L.TOI_N, (208, 198, 172))
    ru, rv = toi_uv(0.0, t[7][0])
    s.ring(ru, rv, t[7][1] + 0.004, t[7][2] + 0.004, L.TOI_N, GLAZE_SHADE)   # just under the rim
    # ---- sink basin from above
    k = L.SNK_RINGS
    du, dv = snk_uv(*L.SNK_DRAIN)
    for sx in (-1, 1):
        # where the drip lands under each spout: a small stain on the bowl's back slope, running a short
        # way down toward the floor (the drain end of it stays faint)
        tu, tv = snk_uv(sx * L.SNK_TAP_X, L.SNK_TAP_Y - 0.072)
        s.rect(tu - 1 / PX, tv - 2 / PX, tu + 2 / PX, tv + 1 / PX, RUST_HALO)
        s.rect(tu, tv - 1 / PX, tu + 1 / PX, tv, RUST)
        for i in range(2, 6):
            s.dot(tu + sx * (-i // 3) / PX, tv - (i + 1) / PX, RUST_HALO if i > 3 else RUST)
        gu, gv = snk_uv(sx * L.SNK_TAP_X, L.SNK_TAP_Y)
        s.disc(gu, gv, 0.034, SOAP)      # grime round the tap base (the tap covers its middle)
    s.disc(du, dv, 0.026, RUST_HALO)
    drain(s, du, dv)
    ou, ov = snk_uv(0.0, k[5][0] - k[5][2] + 0.004)   # the overflow slot on the front wall
    s.rect(ou - 0.024, ov - 1 / PX, ou + 0.024, ov + 1 / PX, IRON)
    s.ring(*snk_uv(0.0, k[4][0]), k[4][1] + 0.006, k[4][2] + 0.006, L.SNK_N_FRONT, GLAZE_SHADE)
    for x, y in ((-0.25, -0.17), (0.21, -0.19), (0.26, 0.05)):
        chip(s, *snk_uv(x, y))
    # ---- base band: toilet outside, sink pedestal (u around, v = height from the floor)
    b0, b1 = L.BASE_V
    s.rect(0.0, b0, 2.0, b0 + 2 / PX, GROUT)
    s.rect(0.0, b0 + 2 / PX, 2.0, b0 + 3 / PX, (200, 196, 184))
    for _ in range(10):
        s.dot(rng.uniform(0.02, 1.96), b0 + rng.uniform(0.03, 0.08), (206, 200, 186), 2, 1)
    # ---- the clean tile has nothing on it but one glaze shade line along its bottom (where lids and
    # tanks meet what they sit on, picked up by the box projection)
    return s.img


def metal(rng):
    s = Sheet(*L.METAL_PX, IRON)
    n = s.w
    img = s.img

    def rows(band):
        return n - int(round(band[1] * PX)), n - int(round(band[0] * PX))
    r0, r1 = rows(L.CHROME_V)
    img[r0:r1] = rgb(*CHROME)
    for r in range(r0, r1):
        k = (r - r0) % 6
        if k == 0:
            img[r] = rgb(236, 238, 242)
        elif k == 3:
            img[r] = rgb(*CHROME_D)
    for _ in range(5):   # dull water spots
        y, x = rng.integers(r0, r1), rng.integers(0, n - 2)
        img[y, x:x + 2] = rgb(176, 178, 176)
    r0, r1 = rows(L.SEAT_V)
    img[r0:r1] = rgb(228, 222, 204)
    r0, r1 = rows(L.WATER_V)
    img[r0:r1] = rgb(104, 120, 122)
    r0, r1 = rows(L.IRON_V)
    img[r0:r1] = rgb(*IRON)
    img[r0 + 4:r1:9] = rgb(70, 56, 46)
    r0, r1 = rows(L.RUBBER_V)
    img[r0:r1] = rgb(34, 32, 32)
    img[r0 + 5:r1:10] = rgb(52, 50, 50)
    s.rect(*L.HOT_UV, (176, 52, 44))
    s.rect(*L.COLD_UV, (54, 86, 156))
    img[-2:] = img[0]   # the sheet's bottom rows match its top row, so the wrap shows no seam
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
    density = PX * max(cw / src.width, ch / src.height)
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    return {'preset': PRESET, 'md5': md5, 'style': style, 'texel_px_per_m': round(density, 1),
            'size_px': list(src.size)}


def merge_json(path, entries, sort):
    data = json.load(open(path)) if os.path.exists(path) else {}
    data.update(entries)
    with open(path, 'w') as f:
        json.dump(data, f, indent=1 if sort else 2, sort_keys=sort)
        if not sort:
            f.write('\n')


def main():
    rng = np.random.default_rng(1924)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {CHINA: bake_one(CHINA, china(rng)), METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX) for k in res}, False)
    layout = {
        'px_per_m': PX,
        'china': {'texture': CHINA, 'size_px': res[CHINA]['size_px']},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px']},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_bath_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
