"""Source texture for the Rail Cut's street bridges (game/tools/rail_bridge.gd): bridge_atlas.png,
256 x 256 RGB, a 4 x 4 grid of 64 px cells, 64 px/m through house_mass.gdshader (brick_cells off).

    0 riveted plate, dark green    1 green angle and flange     2 the same steel gone to rust
    3 sooty common brick           4 dressed granite            5 steel expansion-joint plate
    6 (glass: lit at night by the shader, unused)               7 bollard-grey conduit
    8 riveted plate, oxblood      9 oxblood angle and flange  10 riveted plate, blue
   11 blue angle and flange      12 black iron                13 riveted plate, black
   14 cast concrete, board marked                             15 riveted plate, brown
bridge_signs_a.png and _b.png, 256 x 256 RGB: four 256 x 64 name plates each, bridges 1 to 8 from the
river.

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
OXBLOOD = (108, 46, 40)
BLUE = (58, 84, 122)
BLACK = (50, 50, 54)
BROWN = (88, 60, 46)


def _rivets(rgb, ys, xs):
    for y in ys:
        for x in xs:
            rgb[y % C, x % C] *= 1.45
            rgb[y % C, (x + 1) % C] *= 1.15
            rgb[(y + 1) % C, x % C] *= 0.8
            rgb[(y + 1) % C, (x + 1) % C] *= 0.6


def steel(rng, rust, seams=True, paint=GREEN):
    """A painted plate: rust blooms through in patches and bleeds down from the rivets."""
    rgb = np.tile(np.array(paint, float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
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


def concrete(rng):
    """Cast in board forms: 16 cm lifts a shade apart, a pour line, rust weeping from a bar or two."""
    rgb = np.tile(np.array([148, 144, 134], float), (C, C, 1)) + jitter(rng, (C, C, 1), 5)
    for k in range(0, C, 10):
        rgb[k:k + 10] *= 0.95 + 0.1 * rng.random()
        rgb[k] *= 0.9
    rgb[_wrap_noise(rng, C, 7) > 0.68] *= 0.9
    for x in (13, 46):
        n = int(rng.integers(10, 24))
        rgb[20:20 + n, x:x + 2] = rgb[20:20 + n, x:x + 2] * 0.6 + np.array(RUST) * 0.4
    return rgb


# (big line, small line, plate colour, letter colour), bridge 1 nearest the river
SIGNS = [("OLD POST ROAD", "BRIDGE 1", (196, 190, 172), (44, 42, 40)),
         ("BRIDGE 2", "CHECKS CASHED", (222, 214, 190), (112, 40, 34)),
         ("CARVER AVENUE", "BRIDGE 3 - LUCKY'S MART", (34, 34, 36), (214, 178, 88)),
         ("KESSLER AVENUE", "BRIDGE 4 - MERCER PARK", (222, 222, 212), (40, 62, 102)),
         ("BRIDGE 5", "LIQUOR", (170, 164, 150), (120, 40, 34)),
         ("BRIDGE 6", "BIG NERO'S PIZZA", (222, 214, 190), (42, 70, 50)),
         ("BRIDGE 7", "IRON PIER GYM", (188, 152, 52), (36, 34, 32)),
         ("DORSEY STREET", "BRIDGE 8 - THE CARVER ARMS", (222, 218, 204), (38, 62, 46))]


def signs(rng):
    """Painted tin plates at 80 px/m (3.2 x 0.8 m), the 5x7 font tripled over a line of it plain."""
    import pixel_font as pf
    img = np.zeros((512, 256, 3))
    for i, (big, small, plate, ink) in enumerate(SIGNS):
        p = np.tile(np.array(plate, float), (64, 256, 1)) + jitter(rng, (64, 256, 1), 4)
        p[2:4, 2:-2] = p[-4:-2, 2:-2] = ink
        p[2:-2, 2:4] = p[2:-2, -4:-2] = ink
        for text, k, y in ((big, 3, 10), (small, 2 if pf.text_width(small) * 2 < 236 else 1, 40)):
            w = pf.text_width(text)
            t = np.zeros((7, w, 3))
            pf.draw(t, text, 0, 0, (1, 1, 1))
            t = np.kron(t[..., 0], np.ones((k, k))) > 0.5
            x = (256 - w * k) // 2
            p[y:y + 7 * k, x:x + w * k][t] = ink
        worn = _wrap_noise(rng, 256, 22)[:64] > 0.77                     # rust through the paint, off the lettering
        worn[8:56] = False
        p[worn] = np.array(RUST, float)
        img[i * 64:i * 64 + 64] = p
    return img


def atlas(rng):
    img = np.full((256, 256, 3), 128.0)
    # the brick is drawn double size (12 cm courses) so it still reads as brick from across the cut
    brick = np.kron(common_brick(rng, (112, 72, 60), (84, 78, 72), 16)[:32, :32], np.ones((2, 2, 1)))
    cells = {0: steel(rng, 0.1), 1: steel(rng, 0.16, False), 2: steel(rng, 0.72),
             3: brick, 4: ashlar(rng), 5: joint_plate(rng),
             6: glass(rng), 7: conduit(rng)}
    black = iron(rng)
    cells.update({8: steel(rng, 0.1, True, OXBLOOD), 9: steel(rng, 0.16, False, OXBLOOD),
                  10: steel(rng, 0.08, True, BLUE), 11: steel(rng, 0.12, False, BLUE),
                  13: steel(rng, 0.06, True, BLACK), 14: concrete(rng),
                  15: steel(rng, 0.2, True, BROWN)})
    for i in range(16):
        x, y = (i % 4) * C, (i // 4) * C
        img[y:y + C, x:x + C] = cells.get(i, black)
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(1905)
    Image.fromarray(np.clip(atlas(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'bridge_atlas.png'))
    plates = np.clip(signs(np.random.default_rng(8)), 0, 255).astype(np.uint8)
    for part, rows in (('a', plates[:256]), ('b', plates[256:])):
        Image.fromarray(rows, 'RGB').save(os.path.join(out, f'bridge_signs_{part}.png'))
    print('wrote bridge_atlas.png and bridge_signs_a/b.png to', out)


if __name__ == '__main__':
    main()
