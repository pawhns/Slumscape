"""Source texture for the body behind every rowhouse front (game/scripts/util/house_mass.gd): side
walls, parapet, roof deck and rear wall. house_mass.png, 256 x 256 RGB, a 4 x 4 grid of 64 px
cells; each cell tiles on its own across 1 m (64 px/m, as the fronts) through house_mass.gdshader.

    0 common brick, red      1 common brick, sooty     2 parging (cement render)  3 tar
    4 coping stone           5 roof tar paper          6 rear window glass        7 window trim paint
    8 back door steel        9 galvanised flashing    10 common brick, buff      11 painted-out brick
   12 cast-iron pipe paint  13 painted sheet metal   14 lintel stone            15 grey conduit

Common brick on party and rear walls is laid in common bond: stretchers 0.25 m long in 62 mm
courses, a header course (half-length bricks) every eighth course, so it reads as a cheaper wall
than the face brick on the front.

Usage: python author_mass.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

from author_base import jitter, _wrap_noise

C = 64
NAMES = ['brick_red', 'brick_sooty', 'parging', 'tar', 'coping', 'roof_paper', 'glass', 'trim',
         'back_door', 'flashing', 'brick_buff', 'brick_painted', 'iron', 'sheet_metal', 'lintel', 'conduit']
CELL = {n: i for i, n in enumerate(NAMES)}   # house_mass.gd reads the indices


def _grid():
    return np.mgrid[0:C, 0:C]


def common_brick(rng, base, mortar, spread=10):
    yy, xx = _grid()
    course = yy // 4
    header = course % 8 == 0
    bw = np.where(header, 8, 16)
    off = np.where(course % 2 == 1, bw // 2, 0)
    bx = (xx + off) % bw
    joint = (yy % 4 == 3) | (bx == bw - 1)
    bid = course * 31 + (xx + off) // bw
    tone = ((np.sin(bid * 12.9898) * 43758.5453) % 1.0 - 0.5) * spread
    rgb = np.tile(np.array(base, float), (C, C, 1)) + tone[..., None] + jitter(rng, (C, C, 1), 4)
    burnt = ((np.sin(bid * 7.233) * 9134.21) % 1.0) > 0.9                    # a few clinkers
    rgb[burnt] = rgb[burnt] * 0.72
    rgb[joint] = mortar
    return rgb


def parging(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([150, 148, 140], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    trowel = (yy % 11 == 0) & (_wrap_noise(rng, C, 8) > 0.5)                       # faint trowel strokes
    rgb[trowel] += 6
    crack = (abs(((xx * 0.7 + yy) % 40) - 20) < 0.6) & (_wrap_noise(rng, C, 3) > 0.5)
    rgb[crack] = (98, 96, 92)
    return rgb


def tar(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([44, 38, 34], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    sheen = (_wrap_noise(rng, C, 6) > 0.7)
    rgb[sheen] = (62, 56, 50)
    drip = (xx % 9 == 4) & (_wrap_noise(rng, C, 8) > 0.55)
    rgb[drip] = (36, 31, 28)
    return rgb


def coping(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([176, 172, 162], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    rgb[xx % 32 == 0] = (130, 126, 118)
    stain = (yy > 40) & (_wrap_noise(rng, C, 8) > 0.55)
    rgb[stain] = rgb[stain] * 0.85
    return rgb


def roof_paper(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([70, 70, 72], float), (C, C, 1)) + jitter(rng, (C, C, 1), 6)
    rgb[yy % 16 == 0] = (52, 52, 54)                                            # lap seams
    rgb[(yy % 16 == 1)] = (88, 88, 90)
    grit = rng.random((C, C)) > 0.93
    rgb[grit] = (110, 108, 104)
    patch = (_wrap_noise(rng, C, 3) > 0.72)
    rgb[patch] = rgb[patch] * 0.8
    return rgb


def glass(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([52, 60, 70], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    streak = abs((xx - yy * 0.5) - 26) < 3
    rgb[streak] = rgb[streak] * 0.55 + np.array([180, 188, 196]) * 0.45
    return rgb


def trim(rng):
    rgb = np.tile(np.array([206, 202, 190], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    return rgb


def back_door(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([96, 104, 100], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    rgb[xx % 16 == 0] = (76, 82, 80)
    rgb[xx % 16 == 1] = (118, 126, 122)
    rust = _wrap_noise(rng, C, 10) > 0.75
    rgb[rust] = (120, 86, 64)
    return rgb


def flashing(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([150, 154, 156], float), (C, C, 1)) + jitter(rng, (C, C, 1), 5)
    rgb[xx % 21 == 0] = (120, 124, 126)
    return rgb


def painted_brick(rng):
    rgb = common_brick(rng, (196, 190, 176), (176, 170, 158), 4)
    yy, xx = _grid()
    peel = (_wrap_noise(rng, C, 16) > 0.82) & (_wrap_noise(rng, C, 4) > 0.6)          # a few small flakes
    red = common_brick(rng, (150, 74, 56), (120, 112, 100))
    rgb[peel] = red[peel]
    return rgb


def iron(rng):
    """Black-painted cast iron (soil stacks, leaders): flat paint, rust blooming through in runs."""
    yy, xx = _grid()
    rgb = np.tile(np.array([48, 48, 50], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    rust = (_wrap_noise(rng, C, 8) > 0.66) & (xx % 5 < 3)
    rgb[rust] = (112, 72, 48)
    rgb[yy % 32 == 0] = (34, 34, 36)                                               # hub joints
    return rgb


def sheet_metal(rng):
    """Painted sheet metal for canopies: drab green, standing seams, paint gone at the edges."""
    yy, xx = _grid()
    rgb = np.tile(np.array([92, 112, 96], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    rgb[xx % 16 == 0] = (120, 140, 124)
    rgb[xx % 16 == 1] = (70, 86, 74)
    bare = (_wrap_noise(rng, C, 10) > 0.75)
    rgb[bare] = (150, 150, 146)
    return rgb


def lintel(rng):
    """Brownstone lintel and sill stone, a little darker than the coping."""
    yy, xx = _grid()
    rgb = np.tile(np.array([122, 92, 74], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    spall = _wrap_noise(rng, C, 10) > 0.74
    rgb[spall] = (146, 112, 90)
    rgb[xx % 32 == 0] = (98, 74, 60)
    return rgb


def conduit(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([140, 142, 140], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    rgb[xx % 8 == 0] = (160, 162, 160)
    return rgb


def atlas(rng):
    img = np.full((256, 256, 3), 128.0)
    cells = [common_brick(rng, (150, 74, 56), (120, 112, 100)), common_brick(rng, (92, 58, 48), (82, 76, 70), 8),
             parging(rng), tar(rng), coping(rng), roof_paper(rng), glass(rng), trim(rng), back_door(rng),
             flashing(rng), common_brick(rng, (196, 168, 112), (150, 140, 120)), painted_brick(rng),
             iron(rng), sheet_metal(rng), lintel(rng), conduit(rng)]
    for i, c in enumerate(cells):
        x, y = (i % 4) * C, (i // 4) * C
        img[y:y + C, x:x + C] = c
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(53)
    Image.fromarray(np.clip(atlas(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'house_mass.png'))
    print('wrote house_mass.png to', out)


if __name__ == '__main__':
    main()
