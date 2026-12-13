"""Source texture for the Rail Cut's street bridges (game/tools/rail_bridge.gd): bridge_atlas.png,
256 x 256 RGB, a 4 x 4 grid of 64 px cells, 64 px/m through house_mass.gdshader (brick_cells off).

    0 riveted plate, dark green    1 green angle and flange     2 the same steel gone to rust
    3 sooty common brick           4 dressed granite            5 steel expansion-joint plate
    6 (glass: lit at night by the shader, unused)               7 bollard-grey conduit
   12 black iron                  (the rest repeat black iron)

Paint and rust are flat patches in two or three tones, rivets two texels with a lit and a shaded
side (Clean PS2: no ink, R4).

Usage: python author_bridge.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

from author_base import jitter, _wrap_noise
from author_church import ashlar
from author_mass import C, common_brick, conduit, glass, iron

GREEN = (58, 78, 62)
RUST = (112, 70, 44)


def _rivets(rgb, ys, xs):
    for y in ys:
        for x in xs:
            rgb[y % C, x % C] *= 1.45
            rgb[y % C, (x + 1) % C] *= 1.15
            rgb[(y + 1) % C, x % C] *= 0.8
            rgb[(y + 1) % C, (x + 1) % C] *= 0.6


def steel(rng, rust, seams=True):
    """A painted plate: rust blooms through in patches and bleeds down from the rivets."""
    rgb = np.tile(np.array(GREEN, float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    fade = _wrap_noise(rng, C, 5) > 0.6
    rgb[fade] *= 1.06
    bloom = _wrap_noise(rng, C, 9)
    hit = bloom > 1.0 - rust
    rgb[hit] = np.array(RUST, float) + jitter(rng, (int(hit.sum()), 1), 8)
    core = bloom > 1.0 - rust * 0.45
    rgb[core] = np.array((78, 48, 34), float) + jitter(rng, (int(core.sum()), 1), 6)
    if seams:
        ys, xs = [4, 59], list(range(2, C, 8))
        for x in xs:                                   # runs under the top row of rivets
            if rng.random() > 0.45:
                n = int(rng.integers(6, 22))
                rgb[6:6 + n, x] = rgb[6:6 + n, x] * 0.5 + np.array(RUST) * 0.5
        rgb[9] *= 1.15
        rgb[10] *= 0.75                                # the flange angle's edge
        rgb[54] *= 1.15
        rgb[55] *= 0.75
        _rivets(rgb, ys, xs)
        _rivets(rgb, range(2, C, 8), [30])             # the web splice
    else:
        _rivets(rgb, range(2, C, 8), [3, 19, 35, 51])
    return rgb


def joint_plate(rng):
    """Worn steel plate: bright where tyres polish it, rust in the pits, countersunk bolts."""
    rgb = np.tile(np.array([92, 92, 90], float), (C, C, 1)) + jitter(rng, (C, C, 1), 8)
    rgb[_wrap_noise(rng, C, 6) > 0.62] *= 1.18
    pit = _wrap_noise(rng, C, 12) > 0.74
    rgb[pit] = np.array((104, 74, 54), float) + jitter(rng, (int(pit.sum()), 1), 8)
    for x in range(4, C, 16):
        rgb[6:9, x:x + 3] *= 0.55
        rgb[55:58, x:x + 3] *= 0.55
    return rgb


def atlas(rng):
    img = np.full((256, 256, 3), 128.0)
    # the brick is drawn double size (12 cm courses) so it still reads as brick from across the cut
    brick = np.kron(common_brick(rng, (112, 72, 60), (84, 78, 72), 16)[:32, :32], np.ones((2, 2, 1)))
    cells = {0: steel(rng, 0.1), 1: steel(rng, 0.16, False), 2: steel(rng, 0.72),
             3: brick, 4: ashlar(rng), 5: joint_plate(rng),
             6: glass(rng), 7: conduit(rng)}
    black = iron(rng)
    for i in range(16):
        x, y = (i % 4) * C, (i // 4) * C
        img[y:y + C, x:x + C] = cells.get(i, black)
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(1905)
    Image.fromarray(np.clip(atlas(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'bridge_atlas.png'))
    print('wrote bridge_atlas.png to', out)


if __name__ == '__main__':
    main()
