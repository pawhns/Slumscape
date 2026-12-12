"""furn_stove_a round 1: first-pass textures for the gas range (lessons R6: round 1 shows the material).

Two textures, both at 128 px/m (texel.py cap), flat values only (R4: no soft noise, no gradients, no ink):
  furn_stove_a_enamel.png  256 x 128 (2 m x 1 m). Slot 'enamel', never tinted (landlord appliance).
                           u 0..1 m: white porcelain enamel gone ivory, a 1 m tile that wraps both ways
                           (body, door, drawer, cooktop edges, backguard ends): chips to black steel
                           with a rust rim, flat grease blotches and short drips.
                           u 1..2 m: one-off layout. The cooktop's top face (u 1.01..1.78, v 0.01..0.645,
                           x -0.385..0.385 and y -0.305..0.33 in the build): a chrome drip pan round each
                           burner with a burnt ring, grease spatter, a scorch by the front left burner.
                           The backguard's front (u 1.01..1.78, v 0.66..0.879, by arc length up from the
                           cooktop): a chrome trim band, a clock and timer window with bold hour blocks.
  furn_stove_a_metal.png   128 x 128 (1 m x 1 m). Slot 'metal', never tinted. Bands (v in metres):
                           0.875..1.0  chrome, second band (spare, plain)
                           0.625..0.875 the oven window: smoked glass 0.52 x 0.24 m with a 2 px chrome
                                        bezel, faint rack lines, one faint glare streak (L-013)
                           0.5..0.625  control panel: brushed steel 0.77 m wide, a bold dark label block
                                        over each knob (no text, R5)
                           0.375..0.5  knobs: black Bakelite, a white pointer cell at u 0.5
                           0.25..0.375 chrome (door handle, drawer pull)
                           0..0.25     cast iron (grates, burner caps): black, worn lighter on top, rust

Run with any Python that has numpy, scipy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_stove_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake.bake, as
furn_counter_a_tex.py does) to game/assets/textures/props/, merges their entries into props/baked.json
and props_src/texel.json, writes furn_stove_a_tex.json (layout for the build script) and prints the
verdicts.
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

ENAMEL = 'furn_stove_a_enamel.png'
METAL = 'furn_stove_a_metal.png'

# layout shared with furn_stove_a.py (metres on the sheet)
COOK_U0, COOK_V0 = 1.01, 0.01          # cooktop's (x -0.385, y -0.305) corner
COOK_X0, COOK_Y0 = -0.385, -0.305
GUARD_V0 = 0.66                        # backguard front, arc length 0 at the cooktop
BURNERS = [(-0.19, -0.165), (0.19, -0.165), (-0.19, 0.10), (0.19, 0.10)]
KNOB_X = [-0.27, -0.15, 0.0, 0.15, 0.27]
PANEL_U0 = 0.005                       # panel's x -0.385 at u 0.005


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


def row_of(v, h):
    """Image row of sheet v (metres from the bottom)."""
    return h - 1 - int(v * PX_PER_M)


BASE = (234, 229, 214)


def enamel(rng):
    w, h = 256, 128
    img = np.zeros((h, w, 3), np.uint8)
    img[:] = rgb(*BASE)
    tile = (0, 128)
    # grease: flat warm blotches and short drips running down
    for _ in range(10):
        blob(img, rng, rng.integers(0, h), rng.integers(0, 128), rgb(218, 208, 182), (4, 8), cols=tile)
    for _ in range(7):
        x = rng.integers(0, 128)
        y0 = rng.integers(0, h)
        for i in range(rng.integers(3, 7)):
            img[(y0 + i) % h, x] = rgb(214, 202, 172)
    # chips: black steel with a rust rim
    for _ in range(12):
        cy, cx = rng.integers(0, h), rng.integers(0, 128)
        blob(img, rng, cy, cx, rgb(128, 92, 64), (3, 5), cols=tile)
        img[cy, cx] = rgb(48, 48, 52)
        img[cy, (cx + 1) % 128] = rgb(48, 48, 52)

    # ---- one-off half: cooktop
    yy, xx = np.mgrid[0:h, 0:w]
    for bx, by in BURNERS:
        cx = (COOK_U0 + bx - COOK_X0) * PX_PER_M
        cy = row_of(COOK_V0 + by - COOK_Y0, h)
        d = np.hypot(yy - cy, xx - cx)
        img[(d < 11.5)] = rgb(186, 188, 190)                           # chrome drip pan
        img[(d < 9.5) & (d >= 7.5)] = rgb(124, 100, 74)                # burnt ring, flat
        img[(d < 5.5)] = rgb(58, 56, 54)                               # burner throat under the cap
        img[(d >= 11.5) & (d < 12.5)] = rgb(150, 150, 150)             # pan rim seated in the top
    # grease spatter round the burners and a scorch by the front left one
    for _ in range(22):
        bx, by = BURNERS[rng.integers(0, 4)]
        cx = int((COOK_U0 + bx - COOK_X0) * PX_PER_M) + rng.integers(-17, 18)
        cy = row_of(COOK_V0 + by - COOK_Y0, h) + rng.integers(-17, 18)
        blob(img, rng, cy, cx, rgb(196, 178, 140) if rng.random() < 0.7 else rgb(150, 122, 88), (2, 5),
             cols=(130, 228))
    sx = int((COOK_U0 + BURNERS[0][0] - COOK_X0) * PX_PER_M) - 14
    sy = row_of(COOK_V0 + BURNERS[0][1] - COOK_Y0, h) + 4
    for i in range(6):
        img[sy + i, sx:sx + 3] = rgb(160, 136, 104)

    # ---- one-off half: backguard front (arc from the cooktop up: 0.075 m upright, then the slope)
    gx0 = int((COOK_U0) * PX_PER_M)
    gx1 = int((COOK_U0 + 0.77) * PX_PER_M)
    top = row_of(GUARD_V0 + 0.219, h)
    bot = row_of(GUARD_V0, h)
    img[top:top + 2, gx0:gx1] = rgb(176, 178, 182)                     # chrome trim at the top edge
    img[top + 2, gx0:gx1] = rgb(132, 134, 138)
    # clock and timer window, centred, on the slope
    cxm = int((COOK_U0 + 0.385) * PX_PER_M)
    cym = row_of(GUARD_V0 + 0.147, h)
    img[cym - 6:cym + 7, cxm - 14:cxm + 15] = rgb(150, 152, 156)      # chrome bezel
    img[cym - 5:cym + 6, cxm - 13:cxm + 14] = rgb(40, 40, 42)         # dark face
    for k in range(-2, 3):                                             # bold hour blocks
        img[cym - 3, cxm + k * 5:cxm + k * 5 + 2] = rgb(214, 212, 200)
    img[cym - 1:cym + 3, cxm:cxm + 2] = rgb(198, 120, 70)              # the hand, a dull orange
    img[cym + 3, cxm - 10:cxm + 11] = rgb(214, 212, 200)
    # oven light switch and a grease drip under the clock
    for sxk in (-26, 22):
        img[cym - 2:cym + 3, cxm + sxk:cxm + sxk + 4] = rgb(132, 134, 138)
        img[cym - 1:cym + 2, cxm + sxk + 1:cxm + sxk + 3] = rgb(52, 52, 54)
    for i in range(5):
        img[cym + 7 + i, cxm - 18] = rgb(212, 198, 166)
    img[bot - 1, gx0:gx1] = rgb(212, 204, 184)                          # grease line along the foot
    return img


def metal(rng):
    n = 128
    img = np.zeros((n, n, 3), np.uint8)

    def band(v0, v1):
        return n - int(round(v1 * PX_PER_M)), n - int(round(v0 * PX_PER_M))

    # cast iron, 0..0.25
    r0, r1 = band(0.0, 0.25)
    img[r0:r1] = rgb(52, 50, 48)
    for _ in range(26):
        blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(76, 72, 66), (3, 6), rows=(r0, r1))
    for _ in range(9):
        blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(104, 70, 48), (2, 4), rows=(r0, r1))
    # chrome, 0.25..0.375 and 0.875..1.0
    for v0, v1 in ((0.25, 0.375), (0.875, 1.0)):
        r0, r1 = band(v0, v1)
        img[r0:r1] = rgb(200, 203, 207)
        img[r0:r1:4, ::2] = rgb(212, 214, 218)
        for _ in range(5):
            blob(img, rng, rng.integers(r0, r1), rng.integers(0, n), rgb(146, 148, 152), (2, 4), rows=(r0, r1))
    # knobs, 0.375..0.5: black Bakelite, a pointer cell at u 0.5
    r0, r1 = band(0.375, 0.5)
    img[r0:r1] = rgb(34, 33, 33)
    img[r0:r1:3, 1::4] = rgb(46, 45, 44)
    cx = int(0.5 * PX_PER_M)
    cy = (r0 + r1) // 2
    img[cy - 3:cy + 1, cx:cx + 1] = rgb(214, 212, 204)
    img[cy - 3:cy - 2, cx - 1:cx + 2] = rgb(214, 212, 204)
    # control panel, 0.5..0.625: brushed steel, a dark label block over each knob
    r0, r1 = band(0.5, 0.625)
    img[r0:r1] = rgb(164, 164, 160)
    for r in range(r0, r1, 3):
        x0 = rng.integers(0, n)
        for i in range(rng.integers(20, 60)):
            img[r, (x0 + i) % n] = rgb(174, 174, 170)
    img[r0, :] = rgb(132, 132, 130)
    img[r1 - 1, :] = rgb(132, 132, 130)
    for kx in KNOB_X:
        u = int((PANEL_U0 + kx + 0.385) * PX_PER_M)
        img[r0 + 2:r0 + 4, u - 3:u + 3] = rgb(60, 60, 62)
        if kx == 0.0:   # the oven knob's block is wider, with a red pilot dot beside it
            img[r0 + 2:r0 + 4, u - 5:u + 5] = rgb(60, 60, 62)
            img[r0 + 2:r0 + 4, u + 7:u + 9] = rgb(150, 62, 48)
    for _ in range(6):
        blob(img, rng, rng.integers(r0 + 1, r1 - 1), rng.integers(0, n), rgb(178, 166, 132), (3, 6),
             rows=(r0 + 1, r1 - 1))
    # oven window, 0.625..0.875: smoked glass with a chrome bezel, rack lines, one faint streak
    r0, r1 = band(0.625, 0.875)
    img[r0:r1] = rgb(44, 40, 37)
    gw = int(0.53 * PX_PER_M)
    gr0, gr1 = r0 + 1, r0 + 1 + int(0.24 * PX_PER_M)
    for rr in (gr0 + 11, gr0 + 21):
        img[rr, 4:gw - 4] = rgb(62, 58, 54)
    for i in range(9):
        img[gr0 + 4 + i, 10 + i:12 + i] = rgb(70, 68, 66)
    for _ in range(4):
        blob(img, rng, rng.integers(gr0 + 3, gr1 - 3), rng.integers(4, gw - 4), rgb(68, 58, 46), (3, 5),
             rows=(gr0 + 3, gr1 - 3), cols=(4, gw - 4))
    img[gr0:gr0 + 2, 0:gw] = rgb(176, 178, 182)
    img[gr1 - 2:gr1, 0:gw] = rgb(176, 178, 182)
    img[gr0:gr1, 0:2] = rgb(176, 178, 182)
    img[gr0:gr1, gw - 2:gw] = rgb(176, 178, 182)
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
    rng = np.random.default_rng(1977)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {ENAMEL: bake_one(ENAMEL, enamel(rng)), METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX_PER_M) for k in res}, False)
    layout = {
        'px_per_m': PX_PER_M,
        'enamel': {'texture': ENAMEL, 'size_px': res[ENAMEL]['size_px'], 'tile_u': [0.0, 1.0],
                   'cook_uv0': [COOK_U0, COOK_V0], 'cook_xy0': [COOK_X0, COOK_Y0], 'guard_v0': GUARD_V0},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px'], 'iron_v': [0.0, 0.25],
                  'chrome_v': [0.25, 0.375], 'knob_v': [0.375, 0.5], 'knob_mark_u': 0.5,
                  'panel_v': [0.5, 0.625], 'panel_u0': PANEL_U0, 'glass_v': [0.625, 0.875]},
        'burners': BURNERS, 'knob_x': KNOB_X,
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_stove_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
