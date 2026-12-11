"""Source textures for the Phase 3B pass 3 facade kit (assets/blender/buildings/). Same rules as
author_base.py: flat painted shapes, seeded, tiling, no noise standing in for detail. 64 px/m, as
the walls the kit sits among.

Usage: python author_facades.py   (writes into game/assets/textures/src; then run print_bake.py)
"""
import numpy as np

from author_base import grid, jitter, save, _wrap_noise


def metal_cornice(rng: np.random.Generator):
    """Pressed-metal cornice paint: one flat drab green-grey, a lap seam every 0.5 m, primer showing
    in clustered flakes and short rust runs below some seams. 128 px = 2 m at 64 px/m."""
    size = 128
    paint = np.array([104, 110, 94], float)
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


def main():
    save('metal_cornice.png', metal_cornice(np.random.default_rng(60)))
    print('wrote metal_cornice.png')


if __name__ == '__main__':
    main()
