"""Source textures for the Phase 3B pass 3 facade kit (assets/blender/buildings/). Same rules as
author_base.py: flat painted shapes, seeded, tiling, no noise standing in for detail. 64 px/m, as
the walls the kit sits among.

Usage: python author_facades.py   (writes into game/assets/textures/src; then run print_bake.py)
"""
import numpy as np

from author_base import grid, jitter, save, _wrap_noise


def metal_cornice(rng: np.random.Generator, paint=(104, 110, 94)):
    """Pressed-metal cornice paint: one flat drab green-grey, a lap seam every 0.5 m, primer showing
    in clustered flakes and short rust runs below some seams. 128 px = 2 m at 64 px/m."""
    size = 128
    paint = np.array(paint, float)
    rgb = np.tile(paint, (size, size, 1)) + jitter(rng, (size, size, 1), 4)
    yy, xx = grid(size)
    seam = (xx % 32) < 1
    rgb[seam] = paint - 34
    # flakes: clustered 2 to 4 px blotches of pale primer (R4), sparse
    flakes = (_wrap_noise(rng, size, 32) > 0.84) & (_wrap_noise(rng, size, 5) > 0.55)
    rgb[flakes] = (150, 146, 128)
    # rust runs: 1 px wide, flat, starting at a seam and running down a few px
    runs = (xx % 32 == 1) & (_wrap_noise(rng, size, 6) > 0.62)
    rgb[runs] = (110, 70, 46)
    return rgb


def brownstone(rng: np.random.Generator):
    """Brownstone ashlar, the chocolate sandstone of Brooklyn and Harlem fronts: smooth blocks
    (0.8 x 0.4 m, as cast_stone) with fine joints, a shade between blocks, and flat spalls where the
    face has flaked off to a paler layer. 256 px = 4 m at 64 px/m."""
    yy, xx = grid(256)
    bw, bh = 51, 26
    row = yy // bh
    offset = (row % 2) * 25
    joint = (yy % bh < 1) | ((xx + offset) % bw < 1)
    rgb = np.tile(np.array([112, 78, 62], float), (256, 256, 1))
    bid = row * 101 + (xx + offset) // bw
    rgb += (((np.sin(bid * 12.9898) * 43758.5453) % 1.0 - 0.5) * 6)[..., None]
    rgb += jitter(rng, (256, 256, 1), 4)
    spall = (_wrap_noise(rng, 256, 12) > 0.78) & (_wrap_noise(rng, 256, 4) > 0.5)
    rgb[spall] = (138, 102, 82)
    # joints barely darker than the face: a brownstone front reads as one smooth wall of stone from the
    # street (quality pass, 2026-12-11: dark joints made it a wall of giant bricks)
    rgb[joint] = (100, 70, 56)
    return rgb


def slate(rng: np.random.Generator):
    """Slate on a mansard: rectangular slates 0.25 m wide in 0.25 m courses, half-bond, blue-grey
    with a few greener and paler slates, and every fifth course of fish-scale slates (rounded tails)
    in a warmer grey, the polychrome band Second Empire roofs had. 128 px = 2 m at 64 px/m."""
    yy, xx = grid(128)
    sw, sh = 16, 16
    row = yy // sh
    off = (row % 2) * (sw // 2)
    lx, ly = (xx + off) % sw, yy % sh
    sid = row * 37 + (xx + off) // sw
    h = (np.sin(sid * 12.9898) * 43758.5453) % 1.0
    rgb = np.tile(np.array([66, 72, 82], float), (128, 128, 1))
    rgb += ((h - 0.5) * 16)[..., None]
    rgb[h < 0.12] = (70, 80, 74)
    rgb[h > 0.92] = (92, 96, 102)
    band = (row % 5) == 2
    rgb[band] = rgb[band] * 0.6 + np.array([104, 96, 88]) * 0.4
    # fish-scale tails: knock out the lower corners of each slate in the band
    r = np.hypot(lx - sw / 2 + 0.5, np.maximum(ly - sh / 2, 0))
    tail = band & (r > sw / 2 - 0.5)
    rgb[tail] = (40, 43, 50)
    rgb += jitter(rng, (128, 128, 1), 4)
    # the shadow line under each course and the gap between slates
    rgb[(ly == 0)] = (34, 37, 44)
    rgb[(lx == 0) & ~band] = (44, 48, 56)
    return rgb


def main():
    save('metal_cornice.png', metal_cornice(np.random.default_rng(60)))
    save('trim_white.png', metal_cornice(np.random.default_rng(62), (196, 192, 180)))  # painted wood trim
    save('sandstone_dark.png', brownstone(np.random.default_rng(61)))  # not 'brownstone': print_bake's name hints read 'brow' as skin
    print('wrote metal_cornice.png, trim_white.png, sandstone_dark.png')


if __name__ == '__main__':
    main()
