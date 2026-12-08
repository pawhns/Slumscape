"""Authors the grime decal atlas (10_art_direction.md, Grime decal kit): one 512 px RGBA atlas of
sixteen 128 px cells, four variants of each kind, so every decal in the city shares one material.

  row 0  sidewalk stains, dried spills with a darker tide ring, four tints
  row 1  clusters of small spots (gum, drips)
  row 2  oil, long along the lane, dark core
  row 3  litter: wrappers, a flattened cup, a bottle cap

Wall soot and drips under sills are drawn by game/shaders/world_surface.gdshader, not decals.
Hard edges on purpose, so the bake inks them. Seeded, so runs are deterministic.
Usage: python author_decals.py   (writes game/assets/textures/src/decal_grime_atlas.png), then print_bake.py
"""
import os
import numpy as np
from PIL import Image

from author_base import OUT

CELL = 128
PAD = 8  # keeps shapes off the cell edge, so mipmaps don't bleed one cell into the next


def blob(rng, cy, cx, r, wobble=0.25, harmonics=5):
    """Mask of an irregular blob: a circle whose radius wanders with a few random harmonics."""
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    th = np.arctan2(yy - cy, xx - cx)
    rr = np.full_like(th, 1.0)
    for k in range(2, 2 + harmonics):
        rr += rng.uniform(-wobble, wobble) / (k - 1) * np.sin(k * th + rng.uniform(0, 6.3))
    return np.hypot(yy - cy, xx - cx) < r * rr


def ring(mask, width=3):
    """The band of a mask within `width` px of its edge."""
    inner = mask.copy()
    for _ in range(width):
        inner = inner & np.roll(inner, 1, 0) & np.roll(inner, -1, 0) & np.roll(inner, 1, 1) & np.roll(inner, -1, 1)
    return mask & ~inner


def stain(rng, fill, edge, a_fill, a_edge, shapes):
    rgb = np.tile(np.array(fill, float), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    m = np.zeros((CELL, CELL), bool)
    for cy, cx, r in shapes:
        m |= blob(rng, cy, cx, r)
    m[:PAD] = m[-PAD:] = False
    m[:, :PAD] = m[:, -PAD:] = False
    a[m] = a_fill
    rgb[~m] = np.array(fill) + 70  # unseen, but the step puts ink on the stain's outline
    e = ring(m)
    rgb[e] = np.array(edge) * 0.6  # a dark tide ring: a clear step for the bake to ink
    a[e] = a_edge
    return rgb, a


def oil(rng):
    rgb = np.tile(np.array([34.0, 32, 34]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    m = np.zeros((CELL, CELL), bool)
    for cy in np.linspace(24, 104, 5):  # drips strung along the lane, the way a car leaks parked or rolling
        r = rng.uniform(9, 16)
        m |= blob(rng, cy + rng.uniform(-4, 4), 64 + rng.uniform(-6, 6), r)
    core = np.zeros_like(m)
    core |= blob(rng, 64, 64, 14, wobble=0.35)
    a[m] = 0.5
    rgb[~m] = [104, 102, 104]  # unseen, but the step puts ink on the outline
    a[core & m] = 0.75
    rgb[core & m] = [20, 19, 22]
    e = ring(m, 2)
    rgb[e] = [14, 13, 16]
    a[e] = 0.7
    return rgb, a


def litter(rng):
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    pieces = [(LITTER[int(rng.integers(len(LITTER)))], rng.uniform(10, 24), rng.uniform(7, 14))
              for _ in range(int(rng.integers(2, 6)))]
    for colour, w, h in pieces:  # crumpled wrappers and a flattened cup: rotated rectangles with a darker edge
        cy, cx = rng.uniform(30, 98, 2)
        t = rng.uniform(0, np.pi)
        u = (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
        v = -(xx - cx) * np.sin(t) + (yy - cy) * np.cos(t)
        m = (np.abs(u) < w / 2) & (np.abs(v) < h / 2)
        rgb[m] = colour
        rgb[ring(m, 1)] = np.array(colour) * 0.55
        a[m] = 1.0
    cap = blob(rng, rng.uniform(30, 98), rng.uniform(30, 98), 4, wobble=0.05)
    rgb[cap] = [160, 150, 120]
    a[cap] = 1.0
    return rgb, a


STAIN_TINTS = [((74, 66, 56), (52, 46, 40)), ((62, 60, 58), (42, 41, 40)),  # coffee, dirty water
               ((70, 54, 48), (48, 36, 32)), ((66, 62, 46), (46, 43, 30))]   # soda, something worse
LITTER = [(178, 168, 148), (138, 62, 52), (96, 112, 120), (186, 180, 168), (150, 130, 70), (90, 104, 80), (60, 58, 62)]


def main():
    """Four variants of each kind: row 0 stains, row 1 spots, row 2 oil, row 3 litter."""
    rng = np.random.default_rng(21)
    rows = []
    for v in range(4):
        fill, edge = STAIN_TINTS[v]
        main_r = rng.uniform(24, 36)
        shapes = [(64, 64, main_r)] + [(64 + rng.uniform(-28, 28), 64 + rng.uniform(-28, 28), rng.uniform(8, 18))
                                       for _ in range(int(rng.integers(1, 4)))]
        rows.append((0, v, stain(rng, fill, edge, rng.uniform(0.5, 0.65), 0.8, shapes)))
        n = int(rng.integers(5, 13))
        rows.append((1, v, stain(rng, (58, 54, 50), (40, 37, 34), 0.7, 0.85,
                                 [(rng.uniform(24, 104), rng.uniform(24, 104), rng.uniform(3, 9)) for _ in range(n)])))
        rows.append((2, v, oil(rng)))
        rows.append((3, v, litter(rng)))
    sheet = np.zeros((CELL * 4, CELL * 4, 4))
    for r, c, (rgb, a) in rows:
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, :3] = rgb
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, 3] = a * 255
    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'decal_grime_atlas.png'))
    print('wrote decal_grime_atlas.png')

if __name__ == '__main__':
    main()
