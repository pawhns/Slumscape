"""furn_counter_a round 1: first-pass textures for the kitchen counter (lessons R6: round 1 shows the material).

Three textures, all at 128 px/m (texel.py cap), flat values only (R4: no soft noise, no gradients):
  furn_counter_a_paint.png     128 x 128 (1 m tile, wraps both ways). Slot 'paint' (or 'fabric' when the
                               build is asked to take the household tint): the cabinet carcass, face
                               frame, doors and drawer fronts. Landlord off-white enamel over fir
                               plywood: faint grain lines showing through the coats, clustered chips to
                               grey undercoat and brown wood, a few flat grease blotches.
  furn_counter_a_laminate.png  256 x 128 (2 m x 1 m, wraps both ways). Slot 'laminate', never tinted.
                               The post-formed worktop: almond laminate with paired flecks, a few knife
                               scratches, a pot-burn ring (left cabinet) and a worn patch in front of the
                               sink. The build lays u along the counter ((x + 1.1 m) * 2/2.2) and v round the profile.
  furn_counter_a_metal.png     128 x 128 (1 m x 1 m). Slot 'metal', never tinted. Bands (v in metres):
                               0.625..1.0  sink bowl bottom, drain centred at (0.25, 0.8125) m
                               0.25..0.625 brushed stainless (bowl walls, rim)
                               0.125..0.25 chrome (faucet)
                               0..0.125    antique brass (pulls)

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_counter_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake.bake, as furn_bed_a_tex.py
does) to game/assets/textures/props/, merges their entries into props/baked.json and props_src/texel.json,
writes furn_counter_a_tex.json (layout for the build script) and prints the verdicts.
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX_PER_M = 128

PAINT = 'furn_counter_a_paint.png'
LAMINATE = 'furn_counter_a_laminate.png'
METAL = 'furn_counter_a_metal.png'


def rgb(*c):
    return np.array(c, np.uint8)


def blob(img, rng, cy, cx, col, n=(3, 6), rows=None):
    """A flat cluster of 2 x 1 texel nubs around (cy, cx), wrapped (R4: clustered, never single pixels)."""
    h, w = img.shape[:2]
    r0, r1 = rows if rows else (0, h)
    for _ in range(rng.integers(*n)):
        y = int(np.clip(cy + rng.integers(-1, 2), r0, r1 - 1))
        x = (cx + rng.integers(-1, 2)) % w
        img[y, x] = col
        img[y, (x + 1) % w] = col


def paint(rng):
    n = 128
    img = np.zeros((n, n, 3), np.uint8)
    img[:] = rgb(232, 225, 203)
    # plywood grain through the paint: long broken one-texel lines, a step darker, gently wandering
    for _ in range(16):
        x0 = rng.integers(0, n)
        y0 = rng.integers(0, n)
        ln = rng.integers(30, 100)
        drift = rng.uniform(-0.06, 0.06)
        for i in range(ln):
            if rng.random() < 0.15:
                continue
            y = (y0 + i) % n
            x = int(round(x0 + drift * i)) % n
            img[y, x] = rgb(221, 213, 191)
    # grease and handling blotches: flat, a few texels, warm
    for _ in range(9):
        blob(img, rng, rng.integers(0, n), rng.integers(0, n), rgb(208, 200, 182), (4, 8))
    # chips: grey undercoat with brown wood in the middle of the bigger ones
    for _ in range(14):
        cy, cx = rng.integers(0, n), rng.integers(0, n)
        blob(img, rng, cy, cx, rgb(184, 180, 170), (3, 6))
        if rng.random() < 0.6:
            img[cy % n, cx % n] = rgb(138, 108, 76)
            img[cy % n, (cx + 1) % n] = rgb(138, 108, 76)
    return img


def laminate(rng):
    w, h = 256, 128
    img = np.zeros((h, w, 3), np.uint8)
    img[:] = rgb(214, 202, 178)
    # flecks: paired texels on a jittered grid, darker and lighter, so it reads as fleck laminate
    for cy in range(0, h, 5):
        for cx in range(0, w, 5):
            r = rng.random()
            if r < 0.28:
                c = rgb(188, 174, 148)
            elif r < 0.40:
                c = rgb(228, 219, 199)
            else:
                continue
            y = (cy + rng.integers(0, 5)) % h
            x = (cx + rng.integers(0, 5)) % w
            img[y, x] = c
            img[y, (x + 1) % w] = c
    # knife scratches: short one-texel lines, a step darker, mostly across the deck
    for _ in range(10):
        y0, x0 = rng.integers(10, 78), rng.integers(0, w)
        ln = rng.integers(5, 14)
        sl = rng.uniform(-0.5, 0.5)
        for i in range(ln):
            img[int(round(y0 + sl * i)) % h, (x0 + i) % w] = rgb(194, 181, 156)
    # pot-burn ring on the left cabinet's deck (u 0.28 m = x -0.79 m, v 0.45 m): a flat brown ring, 6 px radius
    cy, cx = h - int(0.45 * PX_PER_M), int(0.28 * PX_PER_M)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(yy - cy, xx - cx)
    img[(d > 4.6) & (d < 6.4)] = rgb(150, 116, 82)
    img[(d > 5.2) & (d < 5.8) & ((xx + yy) % 3 == 0)] = rgb(122, 92, 64)
    # worn patch in front of the sink (u ~0.96 m: the build fits the run's 2.2 m onto the sheet's 2 m;
    # v 0.07..0.17 m): the pattern rubbed flat and lighter
    x0, x1 = int(0.80 * PX_PER_M), int(1.13 * PX_PER_M)
    y0, y1 = h - int(0.17 * PX_PER_M), h - int(0.07 * PX_PER_M)
    for x in range(x0, x1):
        top = y0 + rng.integers(0, 4)
        bot = y1 - rng.integers(0, 3)
        img[top:bot, x] = rgb(222, 212, 190)
    return img


def metal(rng):
    n = 128
    img = np.zeros((n, n, 3), np.uint8)
    steel = rgb(176, 175, 171)
    img[0:96] = steel
    # brushed stainless: long one-texel lines, a step lighter or darker, running along u
    for r in range(0, 96, 3):
        x0 = rng.integers(0, n)
        ln = rng.integers(20, 70)
        c = rgb(184, 183, 179) if rng.random() < 0.5 else rgb(167, 166, 162)
        for i in range(ln):
            img[r, (x0 + i) % n] = c
    # water spots and lime: flat light clusters
    for _ in range(14):
        blob(img, rng, rng.integers(2, 94), rng.integers(0, n), rgb(196, 198, 196), (3, 6), rows=(0, 96))
    # drain at (0.25, 0.8125) m: dark bore, chrome strainer ring, crossbar, a rust-brown stain round it
    cy, cx = n - int(0.8125 * PX_PER_M), int(0.25 * PX_PER_M)
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.hypot(yy - cy, xx - cx)
    img[(d < 9.5) & (d >= 7.5) & (yy < 48)] = rgb(150, 140, 120)
    img[(d < 7.5) & (yy < 48)] = rgb(196, 198, 200)
    img[(d < 5.5) & (yy < 48)] = rgb(54, 54, 56)
    img[(np.abs(yy - cy) < 1) & (d < 5.5)] = rgb(150, 152, 156)
    img[(np.abs(xx - cx) < 1) & (d < 5.5)] = rgb(150, 152, 156)
    # chrome: bright and flat, a few dark water marks
    img[96:112] = rgb(204, 207, 211)
    img[96:112:4, ::2] = rgb(214, 216, 220)
    for _ in range(5):
        blob(img, rng, rng.integers(97, 111), rng.integers(0, n), rgb(150, 152, 156), (2, 4), rows=(96, 112))
    # antique brass: a dark worn ground, lighter rubbed spots
    img[112:128] = rgb(150, 120, 70)
    img[112:128:3, 1::3] = rgb(136, 106, 60)
    for _ in range(8):
        blob(img, rng, rng.integers(113, 127), rng.integers(0, n), rgb(184, 154, 96), (2, 5), rows=(112, 128))
    return img


def bake_one(name, arr):
    src = Image.fromarray(arr, 'RGB')
    src.save(os.path.join(SRC_DIR, name))
    preset = print_bake.pick(name)
    p = print_bake.PRESETS[preset]
    baked, edges = print_bake.bake(src, p, 2, with_edges=True)
    baked = baked.resize(src.size, Image.NEAREST)
    edges = edges[::2, ::2]
    out = os.path.join(OUT_DIR, name)
    baked.save(out)
    style = style_check.check(name, src, baked, p, edges)
    cw, ch = texel.effective_px(np.array(Image.open(os.path.join(SRC_DIR, name)).convert('RGBA')))
    density = PX_PER_M * max(cw / src.width, ch / src.height)
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    return {'preset': preset, 'md5': md5, 'style': style, 'texel_px_per_m': round(density, 1),
            'size_px': list(src.size)}


def merge_json(path, entries, sort):
    data = json.load(open(path)) if os.path.exists(path) else {}
    data.update(entries)
    with open(path, 'w') as f:
        json.dump(data, f, indent=1 if sort else 2, sort_keys=sort)
        if not sort:
            f.write('\n')


def main():
    rng = np.random.default_rng(1979)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {PAINT: bake_one(PAINT, paint(rng)), LAMINATE: bake_one(LAMINATE, laminate(rng)),
           METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX_PER_M) for k in res}, False)
    layout = {
        'px_per_m': PX_PER_M,
        'paint': {'texture': PAINT, 'size_px': res[PAINT]['size_px']},
        'laminate': {'texture': LAMINATE, 'size_px': res[LAMINATE]['size_px']},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px'], 'drain_v': [0.625, 1.0],
                  'drain_at': [0.25, 0.8125], 'steel_v': [0.25, 0.625], 'chrome_v': [0.125, 0.25],
                  'brass_v': [0.0, 0.125]},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_counter_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
