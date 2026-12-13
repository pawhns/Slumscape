"""Source texture for St. Brendan's churchyard (game/scripts/util/churchyard.gd): churchyard_atlas.png,
256 x 256 RGB, a 4 x 4 grid of 64 px cells (64 px/m through landmark_mass.gdshader, brick_cells off).

    0 mown grass          1 worn grass (paths' edges)   2 gravel path        3 grey granite headstone
    4 white marble        5 dark slate headstone        6 (glass: lit at night by the shader, unused)
    7 mossy old stone     8 yew, shadow side            9 yew, lit side     10 bark
   11 flowers on green   12 black iron                 13 fresh soil       14 dressed granite coping
   15 rubble wall

Flat bases with clustered blotches (R4): grass is two greens in clumps with a few dead tufts, not
noise; headstones are one hue each with lichen and rain streaks as small flat patches.

Usage: python author_churchyard.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

from author_base import jitter, _wrap_noise
from author_mass import glass as house_glass, iron as house_iron
from author_church import rubble, ashlar, C


def _clumps(rng, base, other, share, scale):
    rgb = np.tile(np.array(base, float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    m = _wrap_noise(rng, C, scale) > 1.0 - share
    rgb[m] = np.array(other, float) + jitter(rng, (int(m.sum()), 1), 4)
    return rgb


def grass(rng, worn=False):
    rgb = _clumps(rng, [70, 92, 52] if not worn else [88, 94, 60], [60, 82, 46], 0.4, 16)
    tufts = rng.random((C, C)) > 0.985
    rgb[tufts] = (112, 108, 70)
    if worn:
        bare = _wrap_noise(rng, C, 12) > 0.66
        rgb[bare] = np.array([104, 92, 70], float)
    return rgb


def gravel(rng):
    rgb = np.tile(np.array([138, 134, 124], float), (C, C, 1)) + jitter(rng, (C, C, 1), 6)
    for _ in range(420):
        y, x = rng.integers(0, C, 2)
        t = rng.choice([0.72, 0.86, 1.12])
        rgb[y, x] *= t
        rgb[y, (x + 1) % C] *= t
    return rgb


def stone(rng, base, lichen=0.12, streaks=True):
    rgb = np.tile(np.array(base, float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    speck = rng.random((C, C)) > 0.9
    rgb[speck] *= 0.9
    li = _wrap_noise(rng, C, 14) > 1.0 - lichen
    rgb[li] = rgb[li] * 0.6 + np.array([150, 150, 96]) * 0.4
    if streaks:
        for _ in range(6):
            x = int(rng.integers(0, C))
            L = int(rng.integers(10, 30))
            y0 = int(rng.integers(0, C))
            for dy in range(L):
                rgb[(y0 + dy) % C, x] *= 0.88
    return rgb


def foliage(rng, base, dark):
    rgb = _clumps(rng, base, dark, 0.4, 10)
    holes = _wrap_noise(rng, C, 9) > 0.86
    rgb[holes] = np.array(dark, float) * 0.6
    return rgb


def bark(rng):
    rgb = np.tile(np.array([74, 60, 48], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    for x in range(0, C, 5):
        rgb[:, (x + int(rng.integers(0, 2))) % C] *= 0.75
    return rgb


def flowers(rng):
    rgb = grass(rng)
    cols = [(190, 40, 46), (232, 228, 210), (226, 186, 60), (160, 80, 150)]
    for _ in range(70):
        y, x = rng.integers(0, C - 1, 2)
        c = cols[int(rng.integers(0, len(cols)))]
        rgb[y:y + 2, x:x + 2] = c
    return rgb


def soil(rng):
    return _clumps(rng, [86, 66, 48], [70, 54, 40], 0.4, 6)


def atlas(rng):
    img = np.full((256, 256, 3), 128.0)
    cells = [grass(rng), grass(rng, True), gravel(rng), stone(rng, [132, 132, 128]),
             stone(rng, [196, 194, 186], 0.08), stone(rng, [62, 66, 72], 0.06, False), house_glass(rng),
             stone(rng, [110, 112, 100], 0.3), foliage(rng, [36, 58, 34], [24, 40, 26]),
             foliage(rng, [52, 78, 44], [36, 58, 34]), bark(rng), flowers(rng), house_iron(rng), soil(rng),
             ashlar(rng), rubble(rng)]
    for i, c in enumerate(cells):
        x, y = (i % 4) * C, (i // 4) * C
        img[y:y + C, x:x + C] = c
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(1911)
    Image.fromarray(np.clip(atlas(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'churchyard_atlas.png'))
    print('wrote churchyard_atlas.png to', out)


if __name__ == '__main__':
    main()
