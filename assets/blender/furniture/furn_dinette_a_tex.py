"""Texture for the walk-up kitchen dinette (furn_table_a, furn_chair_a), round 1.

R4, R6, R8, L-036, L-043: a read cue per surface, flat values only, dirt only where hands go, the
'interior' bake preset (fitted fixtures and furniture), marks on the texel grid (L-037). The sheet is
drawn light and tinted per flat in game (HouseInteriorTuning.dinette_colors through
FurniturePiece.tint_surface "dinette"), so a red flat gets red laminate and red vinyl.

  furn_dinette_a.png  256 x 128 (2 x 1 m at 128 px/m). Slot 'dinette'.
    Laminate top from above: a light ground with the 1950s boomerang print (small two-stroke marks
    in two greys and a gold fleck, on the grid), a mug ring and a cigarette burn near the sitting
    edges, a duller worn strip along the front edge where forearms rest.
    Plain laminate: edge, apron and underside.
    Seat top: vinyl, a lighter sheen row across the crown, a worn patch at the front middle,
    short crease dashes from the front corners.
    Back pad front: vinyl with three channel-stitch lines (the read cue at 3.5 m) and a sheen row.
    Plain vinyl: cushion sides, pad back.

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_dinette_a_tex.py
Writes the source to game/assets/textures/props_src/, the bake to game/assets/textures/props/, merges
their entries into props/baked.json and props_src/texel.json, writes furn_dinette_a_tex.json and
prints the verdicts.
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import furn_dinette_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'
NAME = 'furn_dinette_a.png'

LAM = (230, 228, 222)
LAM_DULL = (214, 212, 206)
PRINT_A = (150, 150, 148)
PRINT_B = (188, 186, 180)
GOLD = (206, 178, 104)
RING = (196, 188, 172)
BURN = (92, 64, 44)
BURN_EDGE = (170, 150, 120)
VIN = (226, 224, 220)
VIN_SHEEN = (244, 244, 242)
VIN_CREASE = (204, 202, 198)
VIN_WORN = (212, 208, 200)
STITCH = (168, 166, 162)


def rgb(c):
    return np.array(c, np.uint8)


class Sheet:
    """Paints in sheet metres (u right, v up)."""

    def __init__(self, w, h, base):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 3), np.uint8)
        self.img[:] = rgb(base)

    def px(self, u, v):
        return int(u * PX), self.h - 1 - int(v * PX)

    def rect(self, u0, v0, u1, v1, col):
        c0, c1 = int(round(u0 * PX)), int(round(u1 * PX))
        r0, r1 = self.h - int(round(v1 * PX)), self.h - int(round(v0 * PX))
        self.img[max(0, r0):max(0, r1), max(0, c0):max(0, c1)] = rgb(col)

    def dot(self, x, y, col, w=1, h=1):
        """In texels from the top left."""
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img[y:y + h, x:x + w] = rgb(col)


def boomerang(s, x, y, kind, col):
    """Two strokes of two texels meeting at a corner, on the grid: four turns (L-037)."""
    dx, dy = [(1, 1), (-1, 1), (1, -1), (-1, -1)][kind]
    s.dot(x, y, col)
    s.dot(x + dx, y, col)
    s.dot(x, y + dy, col)


def laminate(s, rng):
    u0, v0, u1, v1 = L.LAM_TOP
    x0, y1 = s.px(u0, v0)
    x1, y0 = s.px(u1, v1)
    s.rect(u0, v0, u1, v1, LAM)
    # the print: a jittered grid so no clumps and no holes, one mark per 6 x 6 texels
    for gy in range(y0 + 2, y1 - 2, 6):
        for gx in range(x0 + 2, x1 - 2, 6):
            x = gx + int(rng.integers(0, 4))
            y = gy + int(rng.integers(0, 4))
            r = rng.random()
            if r < 0.45:
                boomerang(s, x, y, int(rng.integers(0, 4)), PRINT_A)
            elif r < 0.85:
                boomerang(s, x, y, int(rng.integers(0, 4)), PRINT_B)
            else:
                s.dot(x, y, GOLD)
    # forearms: a duller strip along the front edge (y = -D/2 is v0), broken where nobody sits
    fy = y1 - 3
    for x in range(x0 + 20, x1 - 20):
        if (x - x0) % 40 < 30:
            for k in range(3):
                if s.img[fy - k, x].tolist() == list(LAM):
                    s.dot(x, fy - k, LAM_DULL)
    # a mug ring right of the front middle: a circle of radius 4 texels, one texel wide, one side gap
    cx, cy = x0 + int((L.TAB_W * 0.5 + 0.2) * PX), y1 - int(0.17 * PX)
    for a in range(0, 360, 6):
        if 200 < a < 250:
            continue
        rx = int(round(cx + 4 * np.cos(np.radians(a))))
        ry = int(round(cy + 4 * np.sin(np.radians(a))))
        s.dot(rx, ry, RING)
    # a cigarette burn near the left end, where an ashtray stood: dark core, pale edge on the grid
    bx, by = x0 + int(0.12 * PX), y1 - int(0.2 * PX)
    for dx, dy in ((-1, 0), (2, 0), (0, -1), (1, -1), (0, 1), (1, 1)):
        s.dot(bx + dx, by + dy, BURN_EDGE)
    s.dot(bx, by, BURN, 2, 1)


def vinyl(s, rng):
    s.rect(*L.VINYL, VIN)
    # seat top: sheen row across the crown, worn front middle, crease dashes at the front corners
    u0, v0, u1, v1 = L.SEAT_TOP
    s.rect(u0, v0, u1, v1, VIN)
    ou, ov = L.SEAT_ORIGIN
    to_xy = lambda x, y: s.px(u0 + x - ou, v0 + y - ov)
    xa, ya = to_xy(-0.17, 0.02)
    xb, _ = to_xy(0.17, 0.02)
    for x in range(xa, xb):
        s.dot(x, ya, VIN_SHEEN)
        s.dot(x, ya - 1, VIN_SHEEN)
    xw, yw = to_xy(-0.06, -0.19)
    for k in range(3):
        for x in range(xw + k, xw + int(0.12 * PX) - k):
            s.dot(x, yw - k, VIN_WORN)
    for sx in (-1, 1):
        for k in range(3):
            x, y = to_xy(sx * (0.17 - k * 0.025), -0.19 + k * 0.02)
            s.dot(x - 1 if sx > 0 else x, y, VIN_CREASE, 2, 1)
    # back pad front: three channel stitches, a sheen row a little under the top
    u0, v0, u1, v1 = L.BACK_FRONT
    s.rect(u0, v0, u1, v1, VIN)
    x0, yb = s.px(u0, v0)
    x1, yt = s.px(u1, v1)
    w = x1 - x0
    for k in (1, 2, 3):
        x = x0 + int(round(w * k / 4))
        for y in range(yt + 3, yb - 2):
            s.dot(x, y, STITCH)
    for x in range(x0 + 2, x1 - 2):
        if (x - x0) % (w // 4) != 0:
            s.dot(x, yt + 5, VIN_SHEEN)


def build(rng):
    s = Sheet(*L.SHEET_PX, LAM)
    s.rect(*L.LAM_EDGE, LAM)
    laminate(s, rng)
    vinyl(s, rng)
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
    rng = np.random.default_rng(1957)
    res = {NAME: bake_one(NAME, build(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX) for k in res}, False)
    bath = json.load(open(os.path.join(HERE, 'furn_bath_a_tex.json')))
    layout = {
        'px_per_m': PX,
        'dinette': {'texture': NAME, 'size_px': res[NAME]['size_px']},
        'chrome': bath['metal'],
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_dinette_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
