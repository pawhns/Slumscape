"""furn_sofa_a round 2: the sofa's upholstery cloth, a 128 x 256 px tweed (1 m x 2 m at 128 px/m).

Clean PS2 rules (10_art_direction.md, lessons R4, R5): flat values only, no soft noise, at most 128 px/m.
Near-white and neutral, so Godot can multiply it by the household colour (slot 'fabric').

Layout, in metres of cloth (u across, v up; image row 0 is the top, v = 2 m):
  v 1..2 m  plain tweed: every surface of the sofa maps here (its shorter side is under 1 m).
  v 0..1 m  the same tweed carrying two flat worn patches (crushed pile, lighter and with less weave):
            SEAT_WEAR for the middle seat top, ARM_WEAR for the arm tops. Only those faces map here.
The whole sheet tiles: the weave repeats every 4 px and the flecks wrap, so UVs may run past 0..1.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_sofa_a_cloth.py
Writes tex_src/furn_sofa_a_cloth.png (source), furn_sofa_a_cloth.png (baked by print_bake.bake, the
preset picked from the name: 'cloth' -> clothing) and furn_sofa_a_cloth.json (layout for the build
script, plus the style and texel verdicts), and prints the verdicts.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools', 'texture_bake'))
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

NAME = 'furn_sofa_a_cloth.png'
PX_PER_M = 128
W_PX, H_PX = 128, 256

# Flat values (sRGB 0..255). Base kept near white so the household tint carries the colour.
BASE = 226        # tweed ground
TWILL = 208       # broken diagonal weave line
FLECK_DARK = 184  # nubs of darker yarn
FLECK_LIGHT = 236
WORN = 240        # crushed, shiny pile
WORN_TWILL = 230

# Worn patches: centre (u, v) in metres of cloth and half sizes (m). The build script places the
# middle seat top and the arm tops so these land where people sit and rest their arms.
SEAT_WEAR = dict(c=(0.5, 0.30), r=(0.11, 0.09))
ARM_WEAR = dict(c=(0.5, 0.78), r=(0.15, 0.045))
PLAIN_V = (1.0, 2.0)


def blob(rng, cu, cv, ru, rv, lobes=4):
    """Mask of a flat, irregular patch: a few overlapping ellipses, hard-edged (no falloff)."""
    yy, xx = np.mgrid[0:H_PX, 0:W_PX]
    u = (xx + 0.5) / PX_PER_M
    v = (H_PX - yy - 0.5) / PX_PER_M
    m = np.zeros((H_PX, W_PX), bool)
    for k in range(lobes):
        du, dv = (rng.uniform(-0.45, 0.45, 2) * (ru, rv)) if k else (0.0, 0.0)
        s = rng.uniform(0.6, 0.85) if k else 0.8
        m |= ((u - cu - du) / (ru * s)) ** 2 + ((v - cv - dv) / (rv * s)) ** 2 <= 1.0
    return m


def author():
    rng = np.random.default_rng(2003)
    yy, xx = np.mgrid[0:H_PX, 0:W_PX]
    img = np.full((H_PX, W_PX), BASE, np.uint8)
    # broken twill: a 1 px diagonal every 4 px, skipped in some 4 x 4 blocks so it doesn't read as stripes
    keep = rng.random((H_PX // 4, W_PX // 4)) > 0.3
    twill = ((xx + yy) % 4 == 0) & keep[yy // 4, xx // 4]
    img[twill] = TWILL
    # flecks: 2 x 1 nubs on a jittered 6 px grid, wrapped so the sheet tiles
    for cy in range(0, H_PX, 6):
        for cx in range(0, W_PX, 6):
            if rng.random() < 0.4:
                y = (cy + rng.integers(0, 6)) % H_PX
                x = (cx + rng.integers(0, 6)) % W_PX
                col = FLECK_DARK if rng.random() < 0.72 else FLECK_LIGHT
                img[y, x] = col
                img[y, (x + 1) % W_PX] = col
    # worn patches: lighter, the weave mostly flattened, flecks gone
    for w in (SEAT_WEAR, ARM_WEAR):
        m = blob(rng, *w['c'], *w['r'])
        img[m] = WORN
        img[m & ((xx + yy) % 4 == 0) & (rng.random((H_PX, W_PX)) > 0.5)] = WORN_TWILL
    return Image.fromarray(np.dstack([img] * 3), 'RGB')


def main():
    src = author()
    os.makedirs(os.path.join(HERE, 'tex_src'), exist_ok=True)
    src_path = os.path.join(HERE, 'tex_src', NAME)
    src.save(src_path)
    preset = print_bake.pick(NAME)
    p = print_bake.PRESETS[preset]
    baked, edges = print_bake.bake(src, p, 2, with_edges=True)  # as print_bake.py's main does
    baked = baked.resize(src.size, Image.NEAREST)
    edges = edges[::2, ::2]
    baked.save(os.path.join(HERE, NAME))
    style = style_check.check(NAME, src, baked, p, edges)
    cw, ch = texel.effective_px(np.array(baked.convert('RGBA')))
    native = float(PX_PER_M)  # UVs are laid out at exactly 1 m per 128 px (measured again in the build)
    density = native * max(cw / baked.width, ch / baked.height)
    out = {'texture': NAME, 'size_px': [W_PX, H_PX], 'px_per_m': PX_PER_M, 'preset': preset,
           'seat_wear': SEAT_WEAR, 'arm_wear': ARM_WEAR, 'plain_v': PLAIN_V,
           'style_check': style or 'pass', 'texel_px_per_m': round(density, 1),
           'texel_ok': density <= texel.MAX_PX_PER_M + 1}
    json.dump(out, open(os.path.join(HERE, 'furn_sofa_a_cloth.json'), 'w'), indent=1)
    print(json.dumps(out))


if __name__ == '__main__':
    main()
