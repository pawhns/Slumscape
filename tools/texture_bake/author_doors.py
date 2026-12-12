"""Source texture for the door kit (assets/blender/dressing/doors.py): door_kit.png, 256 x 256 RGB,
eight cells of 64 x 128 px. A cell is one leaf's worth of surface (about 1.0 x 2.1 m, so about
60 px/m); the leaves' raised panels, lights and hardware are geometry that take their share of a
cell, so the texture only carries the surface. Paintable surfaces (wood, flush, steel) are light
and neutral and the house's door paint multiplies in; the rest keep their own colours.
    0 wood        painted wood, grain and brush streaks, wear round the knob
    1 flush       hollow-core flush paint, scuffs at the kick line
    2 steel       security door steel, pressed ribs, rust bloom at the foot
    3 aluminium   anodised bronze storefront stile, unpainted
    4 plywood     weathered sheet over a dead door, NO ENTRY sprayed on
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
    wear = (np.hypot(xx - 57, yy - 70) < 9) & (rng.random((CH, CW)) > 0.45)          # hands at the knob
    r[wear] = r[wear] * 0.86
    return r


def flush(rng):
    r = _cell((214, 212, 206), rng, 2)
    yy, xx = np.mgrid[0:CH, 0:CW]
    scuff = (yy > 112) & (rng.random((CH, CW)) > 0.8)
    r[scuff] = r[scuff] * 0.78
    r[(abs(yy - 70) < 6) & (xx > 50) & (rng.random((CH, CW)) > 0.6)] *= 0.88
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
    """One 4 x 8 sheet screwed over the door, its grain running up the sheet, and NO ENTRY sprayed
    on by whoever boarded it: black, freehand, letters 14 to 21 px tall (0.23 to 0.35 m at this
    cell's 60 px/m) so it reads from the sidewalk, with overspray and a few drips."""
    r = _cell((170, 152, 120), rng, 4)
    yy, xx = np.mgrid[0:CH, 0:CW]
    streak = _wrap_noise(rng, 128, 3)[:, :CW]
    r -= ((streak > 0.62) * 9)[..., None]                                          # long grain streaks
    r *= (1.0 - np.clip((yy - 70) / 58.0, 0, 1) * 0.18)[..., None]                 # rain darkens the foot
    for ry in (6, 64, 121):                                                         # screw rows
        r[(yy == ry) & (xx % 12 == 6)] = (78, 74, 70)
    for rx in (3, 60):
        r[(xx == rx) & (yy % 16 == 8)] = (78, 74, 70)
    ink = np.zeros((CH, CW), bool)

    def word(text, top, k, wobble):
        w = pixel_font.text_width(text, 5) * k
        x = (CW - w) // 2
        for i, ch in enumerate(text):
            g = np.zeros((7, 5, 3))
            pixel_font.draw(g, ch, 0, 0, (1, 1, 1), size=5)
            m = g[..., 0].repeat(k, 0).repeat(k, 1) > 0.5
            y0 = top + wobble[i]
            x0 = x + i * 6 * k
            ink[y0:y0 + m.shape[0], x0:x0 + m.shape[1]] |= m
    word('NO', 30, 3, (0, 1))
    word('ENTRY', 56, 2, (0, 1, 0, -1, 1))
    halo = np.zeros_like(ink)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            halo |= np.roll(np.roll(ink, dy, 0), dx, 1)
    spray = np.array([34, 32, 30], float)
    over = halo & ~ink & (rng.random((CH, CW)) > 0.8)
    r[over] = r[over] * 0.75 + spray * 0.25
    r[ink] = spray
    for x0, y0, n in ((19, 51, 4), (37, 51, 3), (13, 70, 5), (41, 70, 3)):        # drips under strokes
        if ink[y0 - 1, x0]:
            r[y0:y0 + n, x0] = spray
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
