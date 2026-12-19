"""Texture for the walk-up radiator (furn_radiator_a_s08, _s11, _s14), round 1.

R4, R6, R8, L-036 and L-043: a read cue per surface, flat values only, wear where hands, mops and steam
go, the 'interior' bake preset for fitted fixtures. One new sheet; the metal parts use the bath set's
shared metal sheet (chrome, rubber).

  furn_radiator_a.png  256 x 128 (2 x 1 m) at 128 px/m. Slot 'paint', drawn near white and tinted per
  flat in game (aluminium, cream, landlord white, pale green, brown: HouseInteriorTuning.radiator_colors).
    Column islands (four, so the sections do not repeat one chip pattern): paint, the two dark slots
    between the three columns on each side face (they read on the end section), single-texel chips to
    black iron low on the front and on the front edges where a mop and a boot hit. The vent end's
    island carries a rust run from the vent down the end face (a spitting vent).
    Header islands: a seam every 8 texels (one per section) round the header, flat grey dust blotches
    on the top header's top, chips on the bottom header's front.
    End faces, feet (a darker scuffed bottom row), the painted supply riser.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_radiator_a_tex.py
Writes the source to game/assets/textures/props_src/, the bake to game/assets/textures/props/, merges
their entries into props/baked.json and props_src/texel.json, writes furn_radiator_a_tex.json (size and
verdict for the build script) and prints the verdict.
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
import furn_radiator_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'
NAME = 'furn_radiator_a.png'

PAINT = (230, 228, 222)       # tinted in game; near white so the tint is the colour
SLOT = (96, 94, 90)           # the gap between two columns, seen on a side face
SEAM = (150, 148, 142)        # the line between two sections on a header
IRON = (52, 48, 44)           # chipped through to the casting
DUST = (196, 190, 178)
RUST = (150, 88, 46)
RUST_CORE = (110, 60, 32)
SCUFF = (170, 164, 154)

# where each face lands round a column (furn_radiator_a_layout.rib_pts: front, chamfer, +x side, back,
# -x side, chamfer) and round a header (bar_profile)
HY, C = L.DEPTH / 2, L.RIB_C
_RU, _ = L.perim(L.rib_pts())
FRONT, U_PX0, U_MX0 = _RU[1], _RU[2], _RU[4]   # front face ends, +x side starts (front), -x side starts (back)
SIDE = 2 * HY - C
_TU, _TT = L.perim(L.bar_profile(True))
TOP_FACE = (_TU[3] / _TT, _TU[4] / _TT)        # the top header's top, as a fraction of its v range
_BU, _BT = L.perim(L.bar_profile(False))
BOT_FRONT = (0.0, _BU[1] / _BT)                # the bottom header's front face
RIB_H = L.TOP_Z[0] - L.BOT_Z[1]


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


def column(s, rng, k):
    u0, v0 = L.RIB_ISL[k]
    # the two slots between the columns on each side face (y = -0.033 and +0.033), 2 texels wide
    for y in (-0.033, 0.033):
        for u in (u0 + U_PX0 + (y + HY - C), u0 + U_MX0 + (HY - y)):
            s.rect(u - 1.0 / PX, v0, u + 1.0 / PX, v0 + RIB_H, SLOT)
    # chips: a few, low on the front and its chamfer, where a mop and a boot hit (round 1 renders showed
    # chips up the columns reading as dots on every section)
    for _ in range(k % 3):   # 0, 1 or 2 by island, so most sections show none
        s.dot(u0 + rng.uniform(0.0, U_PX0), v0 + rng.uniform(0.0, 0.05), IRON)
    if k == L.RIB_VENT:   # a rust run from under the vent, down the +x end face (the vent end is +x)
        u = u0 + U_PX0 + SIDE / 2   # the face's middle (y = 0), under the vent
        top = L.VENT_Z - L.BOT_Z[1] - 0.025
        s.rect(u - 0.5 / PX, v0 + top - 0.16, u + 1.5 / PX, v0 + top, RUST)
        s.rect(u, v0 + top - 0.12, u + 1.0 / PX, v0 + top, RUST_CORE)
        s.rect(u - 0.5 / PX, v0 + top - 0.02, u + 2.5 / PX, v0 + top, RUST)


def header(s, rng, isl, top):
    u0, v0 = isl
    n = max(L.SECTIONS) * L.SEAM_PX
    c0, r1 = int(round(u0 * PX)), s.h - int(round(v0 * PX))
    r0 = s.h - int(round((v0 + L.BAR_V) * PX))
    for k in range(0, n + 1, L.SEAM_PX):   # a seam at each section boundary
        x = c0 + k
        if x < s.w:
            s.img[r0:r1, x] = rgb(*SEAM)
    if top:   # dust on the top face (the middle of the profile's v range), small flat clusters
        for _ in range(9):
            cu = u0 + rng.uniform(0.02, n / PX - 0.04)
            cv = v0 + L.BAR_V * rng.uniform(TOP_FACE[0] + 0.02, TOP_FACE[1] - 0.04)
            for _ in range(rng.integers(2, 5)):
                s.dot(cu + rng.integers(0, 3) / PX, cv + rng.integers(0, 2) / PX, DUST, w=2)
    else:     # chips on the bottom header's front (its lower v range is the front face)
        for _ in range(4):
            s.dot(u0 + rng.uniform(0.01, n / PX - 0.02), v0 + L.BAR_V * rng.uniform(BOT_FRONT[0] + 0.01, BOT_FRONT[1] - 0.01), IRON)


def paint(rng):
    s = Sheet(*L.PAINT_PX, PAINT)
    for k in range(len(L.RIB_ISL)):
        column(s, rng, k)
    header(s, rng, L.BAR_TOP_ISL, True)
    header(s, rng, L.BAR_BOT_ISL, False)
    u0, v0, u1, _ = L.LEG_ISL
    s.rect(u0, v0, u1, v0 + 1.0 / PX, SCUFF)   # the feet's bottom row, where the mop goes
    for _ in range(3):
        s.dot(rng.uniform(u0, u1), v0 + 1.0 / PX, IRON)
    u0, v0, u1, _ = L.RISER_ISL
    s.rect(u0, v0, u1, v0 + 1.0 / PX, SCUFF)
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
    rng = np.random.default_rng(1926)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {NAME: bake_one(NAME, paint(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX) for k in res}, False)
    layout = {
        'px_per_m': PX,
        'paint': {'texture': NAME, 'size_px': res[NAME]['size_px']},
        'metal': {'texture': 'furn_bath_a_metal.png', 'size_px': [128, 128]},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_radiator_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
