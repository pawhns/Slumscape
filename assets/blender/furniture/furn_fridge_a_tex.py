"""furn_fridge_a round 1: first-pass textures for the top-freezer refrigerator (lessons R6: round 1 shows
the material).

Two textures, flat values only (R4: no soft noise, no gradients, no ink), never tinted (landlord appliance):
  furn_fridge_a_enamel.png  256 x 128 (2 m x 1 m). Slot 'enamel'.
                            u 0..1 m: almond baked enamel, a 1 m tile that wraps both ways (cabinet sides
                            and top, door edges, hinge covers): flat grime blotches, a few chips to dark
                            steel with a rust rim, short drips.
                            u 1..2 m: one-off layout of the two door fronts, x -0.38..0.38 at 128 px/m
                            across, z 0.105..1.68 squeezed into v 0.005..0.995 (about 80 px/m up, under
                            the cap). Painted on them: hand grime round the handles, chips at the latch
                            edge, a takeout menu under a magnet, three more magnets, a strip of tape, a
                            scuff band along the fresh-food door's foot.
  furn_fridge_a_metal.png   128 x 128 (1 m x 1 m). Slot 'metal'. Bands (v in metres):
                            0.75..1.0  door gasket: dark warm grey vinyl, flat, a few lighter scuffs
                            0.5..0.75  spare chrome, plain
                            0.25..0.5  chrome (door handles): bright with a darker flat wear blotch
                            0..0.25    kick grille: near-black brown plastic, bold slot rows
                            (gasket on top, grille at the bottom: the wrap joins two dark bands)

Run with any Python that has numpy, scipy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_fridge_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake.bake, as furn_stove_a_tex.py
does) to game/assets/textures/props/, merges their entries into props/baked.json and props_src/texel.json,
writes furn_fridge_a_tex.json (layout for the build script) and prints the verdicts.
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

ENAMEL = 'furn_fridge_a_enamel.png'
METAL = 'furn_fridge_a_metal.png'

# layout shared with furn_fridge_a.py (metres on the sheet)
FRONT_U0 = 1.005             # x = -0.38 at u 1.005
FRONT_X0 = -0.38
FRONT_Z0, FRONT_Z1 = 0.105, 1.68
FRONT_V0, FRONT_V1 = 0.005, 0.995
K_V = (FRONT_V1 - FRONT_V0) / (FRONT_Z1 - FRONT_Z0)
HANDLE_X = -0.31             # both handles, latch side (hinges on the right)
FRESH_TOP, FREEZER_BOT = 1.20, 1.215

BASE = (220, 201, 164)       # almond
GRIME = (204, 184, 146)
GRIME_DK = (186, 164, 126)
CHIP = (58, 54, 50)
RUST = (132, 96, 66)


def rgb(*c):
    return np.array(c, np.uint8)


def blob(img, rng, cy, cx, col, n=(3, 6), rows=None, cols=None):
    """A flat cluster of 2 x 1 texel nubs around (cy, cx), wrapped (R4: clustered, never single pixels)."""
    h, w = img.shape[:2]
    r0, r1 = rows if rows else (0, h)
    c0, c1 = cols if cols else (0, w)
    for _ in range(rng.integers(*n)):
        y = int(np.clip(cy + rng.integers(-1, 2), r0, r1 - 1))
        x = c0 + (cx - c0 + rng.integers(-1, 2)) % (c1 - c0)
        img[y, x] = col
        img[y, c0 + (x - c0 + 1) % (c1 - c0)] = col


def front_px(x, z, h=128):
    """Sheet pixel (row, col) of a door-front point (x, z) in the build's metres."""
    u = FRONT_U0 + (x - FRONT_X0)
    v = FRONT_V0 + (z - FRONT_Z0) * K_V
    return h - 1 - int(v * PX_PER_M), int(u * PX_PER_M)


def rect(img, x0, z0, x1, z1, col):
    """Fill a door-front rectangle given in metres."""
    ra, ca = front_px(x0, z1)
    rb, cb = front_px(x1, z0)
    img[ra:rb + 1, ca:cb + 1] = col


def enamel(rng):
    w, h = 256, 128
    img = np.zeros((h, w, 3), np.uint8)
    img[:] = rgb(*BASE)
    tile = (0, 128)
    for _ in range(9):
        blob(img, rng, rng.integers(0, h), rng.integers(0, 128), rgb(*GRIME), (4, 8), cols=tile)
    for _ in range(6):
        x = rng.integers(0, 128)
        y0 = rng.integers(0, h)
        for i in range(rng.integers(3, 6)):
            img[(y0 + i) % h, x] = rgb(*GRIME_DK)
    for _ in range(7):
        cy, cx = rng.integers(0, h), rng.integers(0, 128)
        blob(img, rng, cy, cx, rgb(*RUST), (3, 5), cols=tile)
        img[cy, cx] = rgb(*CHIP)
        img[cy, (cx + 1) % 128] = rgb(*CHIP)

    # ---- one-off half: the two door fronts
    fr = (128, 256)
    # hand grime round each handle: flat blotch clusters on the latch side, denser by the grip
    for z0, z1 in ((0.86, 1.17), (1.24, 1.47)):
        for _ in range(16):
            x = HANDLE_X + rng.uniform(-0.05, 0.07)
            z = rng.uniform(z0 - 0.03, z1 + 0.03)
            r, c = front_px(x, z)
            blob(img, rng, r, c, rgb(*GRIME), (3, 6), cols=fr)
        for _ in range(5):
            r, c = front_px(HANDLE_X + rng.uniform(-0.03, 0.04), rng.uniform(z0, z1))
            blob(img, rng, r, c, rgb(*GRIME_DK), (2, 4), cols=fr)
    # chips along the latch edge (left) and the split
    for x, z in ((-0.37, 0.95), (-0.37, 1.31), (-0.36, 1.19), (-0.2, 1.225), (0.1, 1.19), (-0.37, 0.4)):
        r, c = front_px(x, z)
        blob(img, rng, r, c, rgb(*RUST), (3, 5), cols=fr)
        img[r, c:c + 2] = rgb(*CHIP)
    # scuff band along the fresh-food door's foot (shoes, the mop): flat blotches, no gradient
    for _ in range(26):
        r, c = front_px(rng.uniform(-0.36, 0.36), rng.uniform(0.11, 0.2))
        blob(img, rng, r, c, rgb(*GRIME_DK) if rng.random() < 0.4 else rgb(*GRIME), (3, 6), cols=fr)
    # takeout menu under a red magnet: white paper, a bold red header block, grey line blocks
    mx0, mz0, mx1, mz1 = -0.17, 0.98, 0.02, 1.15
    rect(img, mx0, mz0, mx1, mz1, rgb(236, 232, 220))
    rect(img, mx0 + 0.015, mz1 - 0.045, mx1 - 0.015, mz1 - 0.02, rgb(176, 46, 38))
    # line blocks one texel high with two texels of paper between (the fronts carry about 80 px/m up)
    for k in range(3):
        z = mz1 - 0.075 - k * 0.037
        rect(img, mx0 + 0.015, z - 0.006, mx0 + 0.015 + (0.15 if k % 2 == 0 else 0.10), z, rgb(150, 146, 138))
    rect(img, mx0 + 0.075, mz1 - 0.005, mx0 + 0.115, mz1 + 0.025, rgb(200, 40, 34))           # magnet
    # three more magnets and a strip of tape
    rect(img, 0.12, 1.05, 0.17, 1.10, rgb(236, 190, 40))       # yellow
    rect(img, 0.21, 0.93, 0.25, 0.98, rgb(52, 92, 168))        # blue
    rect(img, -0.08, 1.33, -0.03, 1.38, rgb(60, 140, 70))      # green, on the freezer
    rect(img, 0.06, 1.42, 0.20, 1.44, rgb(210, 200, 168))      # yellowed tape
    rect(img, 0.06, 1.41, 0.20, 1.41, rgb(190, 176, 140))
    # the split's edges and the door tops collect grime: a flat line just above and below the split
    for z in (FRESH_TOP - 0.01, FREEZER_BOT + 0.01):
        r, c0 = front_px(-0.37, z)
        _, c1 = front_px(0.37, z)
        img[r, c0:c1] = rgb(*GRIME)
    return img


def metal(rng):
    n = 128
    img = np.zeros((n, n, 3), np.uint8)

    def band(v0, v1):
        return n - int(round(v1 * PX_PER_M)), n - int(round(v0 * PX_PER_M))

    # kick grille, 0..0.25: near-black brown plastic, bold slot rows two texels high
    r0, r1 = band(0.0, 0.25)
    img[r0:r1] = rgb(46, 40, 36)
    for r in range(r0 + 2, r1 - 2, 4):
        img[r:r + 2, 2:n - 2] = rgb(18, 16, 15)
    for _ in range(6):
        blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(92, 82, 70), (3, 6), rows=(r0, r1))
    # gasket, 0.75..1.0: dark warm grey vinyl
    r0, r1 = band(0.75, 1.0)
    img[r0:r1] = rgb(82, 77, 70)
    for _ in range(8):
        blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(104, 98, 88), (3, 6), rows=(r0, r1))
    # chrome, 0.25..0.5 (handles) and 0.5..0.75 (spare)
    for v0, v1, wear in ((0.25, 0.5, 7), (0.5, 0.75, 3)):
        r0, r1 = band(v0, v1)
        img[r0:r1] = rgb(198, 200, 204)
        img[r0:r1:4, ::2] = rgb(212, 214, 218)
        for _ in range(wear):
            blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(148, 146, 140), (2, 5), rows=(r0, r1))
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
    rng = np.random.default_rng(1984)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {ENAMEL: bake_one(ENAMEL, enamel(rng)), METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX_PER_M) for k in res}, False)
    layout = {
        'px_per_m': PX_PER_M,
        'enamel': {'texture': ENAMEL, 'size_px': res[ENAMEL]['size_px'], 'tile_u': [0.0, 1.0],
                   'front_u0': FRONT_U0, 'front_x0': FRONT_X0, 'front_z': [FRONT_Z0, FRONT_Z1],
                   'front_v': [FRONT_V0, FRONT_V1]},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px'], 'grille_v': [0.0, 0.25],
                  'gasket_v': [0.75, 1.0], 'chrome_v': [0.25, 0.5]},
        'handle_x': HANDLE_X,
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_fridge_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
