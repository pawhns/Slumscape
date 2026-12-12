"""furn_bed_a round 1: first-pass textures for the bed (lessons R6: round 1 shows the material).

Three textures, all at 128 px/m (texel.py cap), flat values only (R4: no soft noise, no gradients):
  furn_bed_a_cloth.png        128 x 128 (1 m tile, wraps both ways): the bedspread, a channel-quilted
                              polyester spread. Near white, so the household tint carries the colour
                              (slot 'fabric', FurniturePiece.set_tint). Stitch lines every 25 cm, a one
                              pixel puff edge beside each, broken twill and flecks between.
  furn_bed_a_cloth_linen.png  128 x 256 (1 m x 2 m). Slot 'linen', never tinted.
                              v 1..2 m (top half of the image): off-white percale, faint flat creases
                              (sheet turn-down, pillowcases, the fitted sheet on the mattress).
                              v 0..1 m (bottom half): box spring ticking, cream with grey-blue woven
                              stripes running along the bed. Each band tiles along u.
  furn_bed_a_metal.png        128 x 128 (1 m x 1 m). Slot 'metal', never tinted.
                              v 0.5..1 m (top half): cream enamel on the headboard tube, chipped to dark
                              steel in clustered 2 to 3 px flakes, a few rust spots.
                              v 0..0.5 m (bottom half): the bed frame's dark painted steel, scuffs, rust.
The names pick the bake preset (print_bake.pick): 'cloth' -> clothing, 'metal' -> default.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_bed_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake.bake, as print_bake.py's
main does) to game/assets/textures/props/, merges their entries into props/baked.json and
props_src/texel.json (128 px/m: the build lays every UV out at exactly 1 m per 128 px and measures it
again), writes furn_bed_a_tex.json (layout for the build script) and prints the verdicts. Bakes only
these three files: re-baking the whole props folder changes other props' md5 on this numpy.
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

CLOTH = 'furn_bed_a_cloth.png'
LINEN = 'furn_bed_a_cloth_linen.png'
METAL = 'furn_bed_a_metal.png'


def grey(v):
    return np.array([v, v, v], np.uint8)


def cloth(rng):
    """Channel-quilted spread, 128 x 128."""
    n = 128
    yy, xx = np.mgrid[0:n, 0:n]
    img = np.zeros((n, n, 3), np.uint8)
    img[:] = grey(224)
    # broken twill between the stitching, so the face reads as woven, not plastic
    keep = rng.random((n // 4, n // 4)) > 0.35
    img[((xx + 2 * yy) % 5 == 0) & keep[yy // 4, xx // 4]] = grey(213)
    # flecks: 2 x 1 nubs, wrapped
    for cy in range(0, n, 6):
        for cx in range(0, n, 6):
            if rng.random() < 0.3:
                y = (cy + rng.integers(0, 6)) % n
                x = (cx + rng.integers(0, 6)) % n
                c = grey(200) if rng.random() < 0.7 else grey(234)
                img[y, x] = c
                img[y, (x + 1) % n] = c
    # quilting: a square every 32 px (25 cm). Puff edge: light on the side the stuffing rises to,
    # darker on the other, one pixel each, flat. Stitches: dashed 2 on, 1 off.
    for k in range(0, n, 32):
        img[(k + 1) % n, :] = grey(234)
        img[(k - 1) % n, :] = grey(204)
        img[:, (k + 1) % n] = grey(234)
        img[:, (k - 1) % n] = grey(204)
        dash = (np.arange(n) % 3) != 2
        img[k, dash] = grey(168)
        img[k, ~dash] = grey(208)
        img[dash, k] = grey(168)
        img[~dash, k] = grey(208)
    # pilling: a few flat clusters of lighter nubs, 2 to 4 px (R4: clustered, not single pixels)
    for _ in range(6):
        cy, cx = rng.integers(0, n, 2)
        for _ in range(5):
            y, x = (cy + rng.integers(-2, 3)) % n, (cx + rng.integers(-2, 3)) % n
            img[y, x] = grey(236)
            img[y, (x + 1) % n] = grey(236)
    return img


def linen(rng):
    """128 x 256: rows 0..127 percale (v 1..2 m), rows 128..255 ticking (v 0..1 m)."""
    w, h = 128, 256
    img = np.zeros((h, w, 3), np.uint8)
    sheet = np.array([233, 230, 221], np.uint8)
    img[:128] = sheet
    yy, xx = np.mgrid[0:128, 0:w]
    # faint plain weave: a 1 px darker dot on a sparse broken grid
    keep = rng.random((32, 32)) > 0.5
    img[:128][((xx % 4 == 0) & (yy % 4 == 2)) & keep[yy // 4, xx // 4]] = np.array([224, 221, 212], np.uint8)
    # creases: long flat 1 px lines at shallow angles, wrapped along u, each with a lighter line beside it
    for _ in range(7):
        y0 = rng.integers(4, 124)
        slope = rng.uniform(-0.18, 0.18)
        x0 = rng.integers(0, w)
        ln = rng.integers(30, 90)
        for i in range(ln):
            x = (x0 + i) % w
            y = int(round(y0 + slope * i))
            if 1 <= y < 126:
                img[y, x] = np.array([212, 209, 200], np.uint8)
                img[y - 1, x] = np.array([238, 236, 229], np.uint8)
    # ticking: cream ground, stripes along u (constant rows): a broad 3 px stripe every 16 px with a
    # 1 px pinstripe 5 px below it
    tick = np.array([214, 208, 192], np.uint8)
    img[128:] = tick
    stripe = np.array([128, 138, 156], np.uint8)
    pin = np.array([160, 166, 178], np.uint8)
    for r in range(128, 256):
        k = (r - 128) % 16
        if k in (0, 1, 2):
            img[r] = stripe
        elif k == 7:
            img[r] = pin
    # woven texture on the ticking: every other texel of every 4th column a step darker
    for r in range(128, 256, 2):
        img[r, 1::4] = (img[r, 1::4].astype(int) - 12).clip(0, 255).astype(np.uint8)
    return img


def metal(rng):
    """128 x 128: rows 0..63 cream enamel (v 0.5..1 m), rows 64..127 dark frame steel (v 0..0.5 m)."""
    n = 128
    img = np.zeros((n, n, 3), np.uint8)
    enamel = np.array([226, 219, 198], np.uint8)
    steel = np.array([66, 62, 60], np.uint8)
    img[:64] = enamel
    img[64:] = steel

    def flakes(r0, r1, count, cols, size=(2, 4)):
        for _ in range(count):
            cy, cx = rng.integers(r0 + 2, r1 - 2), rng.integers(0, n)
            col = cols[rng.integers(0, len(cols))]
            for _ in range(rng.integers(*size)):
                y = int(np.clip(cy + rng.integers(-1, 2), r0, r1 - 1))
                x = (cx + rng.integers(-1, 2)) % n
                img[y, x] = col
                img[y, (x + 1) % n] = col
    # chipped enamel: dark steel showing, a few rust spots, one or two thin scratch lines
    flakes(0, 64, 26, [np.array([74, 68, 64], np.uint8), np.array([74, 68, 64], np.uint8),
                       np.array([132, 88, 60], np.uint8)])
    flakes(0, 64, 10, [np.array([206, 199, 178], np.uint8)])     # yellowed, worn patches
    # frame steel: scuffs and rust
    flakes(64, 128, 22, [np.array([96, 92, 86], np.uint8), np.array([118, 80, 56], np.uint8)])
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
    rng = np.random.default_rng(2003)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {CLOTH: bake_one(CLOTH, cloth(rng)), LINEN: bake_one(LINEN, linen(rng)), METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX_PER_M) for k in res}, False)
    layout = {
        'px_per_m': PX_PER_M,
        'fabric': {'texture': CLOTH, 'size_px': res[CLOTH]['size_px']},
        'linen': {'texture': LINEN, 'size_px': res[LINEN]['size_px'], 'percale_v': [1.0, 2.0], 'ticking_v': [0.0, 1.0]},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px'], 'enamel_v': [0.5, 1.0], 'steel_v': [0.0, 0.5]},
        'verdicts': {k: {'style_check': v['style'] or 'pass', 'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_bed_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
