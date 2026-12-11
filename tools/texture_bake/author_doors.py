"""Source texture for the door kit (assets/blender/dressing/doors.py): door_kit.png, 256 x 256 RGB,
eight cells of 64 x 128 px. A cell is one leaf's worth of surface (about 1.0 x 2.1 m, so about
60 px/m); the leaves' raised panels, lights and hardware are geometry that take their share of a
cell, so the texture only carries the surface. Paintable surfaces (wood, flush, steel) are light
and neutral and the house's door paint multiplies in; the rest keep their own colours.
    0 wood        painted wood, grain and brush streaks, wear round the knob
    1 flush       hollow-core flush paint, scuffs at the kick line
    2 steel       security door steel, pressed ribs, rust bloom at the foot
    3 aluminium   anodised bronze storefront stile, unpainted
    4 plywood     weathered sheet over a dead door, stencil
    5 glass       door glass: dark, a reflection stroke, lace behind the top half
    6 hardware    rows of 32 px: brass, black steel, brushed kick plate, mail slot
    7 trim        flat light paint for muntins and beads (painted)

Usage: python author_doors.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

import pixel_font
from author_base import jitter, _wrap_noise

CW, CH = 64, 128
CELLS = ['wood', 'flush', 'steel', 'aluminium', 'plywood', 'glass', 'hardware', 'trim']
# (x0, y0, x1, y1) px; doors.py reads these. Hardware sub-regions are 64 x 32.
REGIONS = {name: ((i % 4) * CW, (i // 4) * CH, (i % 4) * CW + CW, (i // 4) * CH + CH) for i, name in enumerate(CELLS)}
REGIONS.update({'brass': (128, 128, 192, 160), 'black': (128, 160, 192, 192), 'kick': (128, 192, 192, 224),
                'slot': (128, 224, 192, 256)})


def _cell(rgb, rng, j=4):
    return np.tile(np.array(rgb, float), (CH, CW, 1)) + jitter(rng, (CH, CW, 1), j)


def wood(rng):
    r = _cell((206, 200, 190), rng, 3)
    yy, xx = np.mgrid[0:CH, 0:CW]
    grain = _wrap_noise(rng, 128, 6)[:, :CW]
    r -= (np.floor(((np.sin(xx * 0.9 + grain * 9.0) + 1) * 1.5))[..., None] * 4)   # vertical grain bands
    r[(rng.random((CH, CW)) > 0.985)] -= 18                                         # brush pits
    wear = (np.hypot(xx - 54, yy - 64) < 9) & (rng.random((CH, CW)) > 0.45)          # hands at the knob
    r[wear] = r[wear] * 0.86
    return r


def flush(rng):
    r = _cell((214, 212, 206), rng, 2)
    yy, xx = np.mgrid[0:CH, 0:CW]
    scuff = (yy > 112) & (rng.random((CH, CW)) > 0.8)
    r[scuff] = r[scuff] * 0.78
    r[(abs(yy - 64) < 6) & (xx > 50) & (rng.random((CH, CW)) > 0.6)] *= 0.88
    return r


def steel(rng):
    r = _cell((190, 192, 194), rng, 3)
    yy, xx = np.mgrid[0:CH, 0:CW]
    rib = (yy % 21) < 2
    r[rib] = (150, 152, 154)
    r[(yy % 21) == 2] = (220, 222, 224)
    rust = (yy > 112) & (_wrap_noise(rng, 128, 16)[:, :CW] > 0.66)
    r[rust] = (150, 104, 76)
    return r


def aluminium(rng):
    r = _cell((128, 108, 82), rng, 2)
    yy, xx = np.mgrid[0:CH, 0:CW]
    r[(xx % 8) == 0] = (112, 94, 72)
    r[(xx % 8) == 1] = (146, 126, 98)
    return r


def plywood(rng):
    r = _cell((166, 148, 118), rng, 5)
    yy, xx = np.mgrid[0:CH, 0:CW]
    r[(_wrap_noise(rng, 128, 4)[:, :CW] > 0.55) & ((xx * 3 + yy) % 9 < 2)] = (144, 124, 92)
    r *= (1.0 - np.clip((yy - 60) / 68.0, 0, 1) * 0.22)[..., None]
    r[yy % 64 == 0] = (120, 102, 76)
    for ry in (10, 118):
        r[(abs(yy - ry) < 1) & (xx % 10 == 4)] = (78, 74, 70)
    small = np.zeros((64, 32, 3))
    pixel_font.draw_centered(small, 'NO', (0, 0, 32, 64), 18, (1, 1, 1), size=5)
    pixel_font.draw_centered(small, 'ENTRY', (0, 0, 32, 64), 28, (1, 1, 1), size=3)
    ink = (small.repeat(2, 0).repeat(2, 1)[..., 0] > 0.5) & ((xx + yy * 3) % 11 != 0)
    r[ink] = (56, 54, 52)
    return r


def glass(rng):
    r = _cell((58, 66, 76), rng, 3)
    yy, xx = np.mgrid[0:CH, 0:CW]
    top = yy < 64
    r[top] = r[top] * 0.5 + np.array([120, 120, 116]) * 0.5                        # lace dims what's behind
    lace = top & ((((xx + yy) % 6) == 0) | (((xx - yy) % 6) == 0))                  # a diamond net
    r[lace] = (172, 170, 162)
    r[top & (yy > 44) & (yy < 52) & ((xx // 3) % 2 == 0)] = (180, 178, 170)          # a scalloped band
    r[(yy < 64) & (yy > 58)] = (170, 170, 166)                                      # the lace's hem
    streak = abs((xx - yy * 0.45) - 20) < 3
    r[streak] = r[streak] * 0.6 + np.array([190, 196, 204]) * 0.4
    return r


def hardware(rng):
    r = np.zeros((CH, CW, 3))
    r[0:32] = (186, 150, 70)
    r[0:32][(np.mgrid[0:32, 0:CW][0] % 6) == 0] = (210, 180, 104)
    r[32:64] = (54, 54, 56)
    r[64:96] = (176, 170, 156)
    r[64:96][(np.mgrid[0:32, 0:CW][1] % 3) == 0] = (160, 154, 140)
    r[96:128] = (186, 150, 70)
    r[108:116, 6:58] = (40, 36, 30)                                                 # the slot
    return r + jitter(rng, (CH, CW, 1), 3)


def trim(rng):
    return _cell((222, 220, 214), rng, 2)


def door_kit(rng):
    img = np.full((256, 256, 3), 128.0)
    for name, fn in zip(CELLS, (wood, flush, steel, aluminium, plywood, glass, hardware, trim)):
        x0, y0, x1, y1 = REGIONS[name]
        img[y0:y1, x0:x1] = fn(rng)
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(31)
    Image.fromarray(np.clip(door_kit(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'door_kit.png'))
    print('wrote door_kit.png to', out)


if __name__ == '__main__':
    main()
