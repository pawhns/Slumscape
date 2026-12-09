"""Authors the grime decal atlas (10_art_direction.md, Grime decal kit): one RGBA atlas of 128 px
cells, four variants of each kind, so every decal in the city shares one material.

  row 0  sidewalk stains, dried spills with a darker tide ring, four tints
  row 1  clusters of small spots (gum, drips)
  row 2  oil, long along the lane, dark core
  row 3  litter: wrappers, a flattened cup, a bottle cap
  row 4  flyers and loose paper sheets
  row 5  folded newspapers, masthead bar and text dither
  row 6  flattened cardboard, crease and corrugation
  row 7  paper/foam cups, lying flat, read top-down
  row 8  cigarette butt clusters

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
    rgb[e] = np.array(edge)  # a faint tide line, a touch darker than the stain, never an ink outline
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
    rgb[e] = [26, 25, 28]
    a[e] = 0.55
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


def _rot_rect(rng, w, h):
    """A rotated rectangle mask at a random spot near the cell centre, plus its (u, v) frame."""
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    cy, cx = rng.uniform(50, 78, 2)
    t = rng.uniform(0, np.pi)
    u = (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
    v = -(xx - cx) * np.sin(t) + (yy - cy) * np.cos(t)
    return (np.abs(u) < w / 2) & (np.abs(v) < h / 2), u, v


def flyer(rng):
    """A dropped paper sheet or handbill: flat tint, a few dither lines standing for print."""
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    colour = np.array(FLYER_TINTS[int(rng.integers(len(FLYER_TINTS)))])
    ink = np.array(FLYER_INKS[int(rng.integers(len(FLYER_INKS)))])
    w, h = rng.uniform(26, 34), rng.uniform(34, 44)
    m, u, v = _rot_rect(rng, w, h)
    rgb[m] = colour
    rgb[m & (v > -h / 2 + 3) & (v < -h / 2 + 10) & (np.abs(u) < w / 2 - 3)] = ink  # the headline
    if rng.random() < 0.6:  # a photo or clip-art box: LOST CAT, a band, a church supper
        rgb[m & (v > -h / 2 + 13) & (v < 4) & (np.abs(u) < w / 2 - 6)] = colour * 0.55
    for ly in np.linspace(8, h / 2 - 5, 3):
        rgb[m & (np.abs(v - ly) < 1.0) & (np.abs(u) < w / 2 - 4)] = colour * 0.6
    if rng.random() < 0.5:  # tear-off phone number tabs along the bottom
        rgb[m & (v > h / 2 - 5) & ((np.floor(u / 3).astype(int) % 2) == 0)] = colour * 0.8
    rgb[ring(m, 1)] = colour * 0.8
    a[m] = 1.0
    return rgb, a


def newspaper(rng):
    """A folded newspaper: a dark masthead bar up top, dither column lines below, a fold crease."""
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    colour = np.array([198.0, 192, 176]) * rng.uniform(0.9, 1.05)
    h = rng.uniform(40, 50)
    m, u, v = _rot_rect(rng, rng.uniform(30, 38), h)
    rgb[m] = colour
    rgb[m & (np.abs(v) < 1.0)] = colour * 0.55  # the fold
    rgb[m & (v < -h / 2 + 8) & (v > -h / 2 + 2)] = (58, 56, 54)  # masthead
    for ly in np.linspace(2, h / 2 - 6, 4):
        rgb[m & (np.abs(v - ly) < 1.0)] = colour * 0.7
    rgb[ring(m, 1)] = colour * 0.6
    a[m] = 1.0
    return rgb, a


def cardboard(rng):
    """Flattened cardboard: a broken box, one diagonal flap crease, faint corrugation striping."""
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    colour = np.array([156.0, 120, 80]) * rng.uniform(0.85, 1.1)
    m, u, v = _rot_rect(rng, rng.uniform(40, 56), rng.uniform(40, 56))
    rgb[m] = colour
    rgb[m & (np.abs(u - v * rng.uniform(-0.3, 0.3)) < 1.2)] = colour * 0.6  # flap crease
    stripe = m & ((np.floor(v / 3).astype(int) % 2) == 0)
    rgb[stripe] *= 0.92
    rgb[ring(m, 1)] = colour * 0.55
    a[m] = 1.0
    return rgb, a


def cup(rng):
    """A paper or foam cup on its side: a tapered body, a rim band, the dark open end."""
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    colour = np.array(CUP_TINTS[int(rng.integers(len(CUP_TINTS)))])
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    cy, cx = rng.uniform(56, 72, 2)
    t = rng.uniform(0, 2 * np.pi)
    L, r0, r1 = rng.uniform(20, 25), rng.uniform(4.5, 5.5), rng.uniform(7, 8)  # about 0.25 m at 1.5 m a cell
    u = (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
    v = -(xx - cx) * np.sin(t) + (yy - cy) * np.cos(t)
    k = (u + L / 2) / L  # 0 at the base, 1 at the mouth
    body = (k >= 0) & (k <= 1) & (np.abs(v) < r0 + (r1 - r0) * k)
    mouth = ((u - L / 2) / 2.5) ** 2 + (v / r1) ** 2 < 1.0
    rgb[body] = colour
    rgb[body & (np.abs(v) > (r0 + (r1 - r0) * k) * 0.55)] = colour * 0.82  # the round side in shade
    rgb[body & (k > 0.86)] = colour * 0.9  # the rim band
    rgb[mouth] = colour * 0.45  # looking into the open end
    rgb[ring(body | mouth, 1)] = colour * 0.7
    a[body | mouth] = 1.0
    return rgb, a


def butts(rng):
    """A small cluster of cigarette butts: cream filters with a burnt tip, a few per cell."""
    rgb = np.tile(np.array([150.0, 142, 128]), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    cy0, cx0 = rng.uniform(50, 78, 2)
    for _ in range(int(rng.integers(3, 7))):
        m, u, v = _rot_rect(rng, rng.uniform(2.2, 3.0), rng.uniform(7, 10))
        # _rot_rect centres near (50-78, 50-78); nudge this piece near the cluster's own centre
        yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
        dy, dx = cy0 - 64 + rng.uniform(-14, 14), cx0 - 64 + rng.uniform(-14, 14)
        m = np.roll(np.roll(m, int(dy), 0), int(dx), 1)
        v = np.roll(np.roll(v, int(dy), 0), int(dx), 1)
        rgb[m] = (222, 214, 196)
        rgb[m & (v > 1.5)] = (90, 70, 56)  # burnt tip
        rgb[ring(m, 1)] = (150, 142, 124)
        a[m] = 1.0
    return rgb, a


STAIN_TINTS = [((74, 66, 56), (52, 46, 40)), ((62, 60, 58), (42, 41, 40)),  # coffee, dirty water
               ((70, 54, 48), (48, 36, 32)), ((66, 62, 46), (46, 43, 30))]   # soda, something worse
LITTER = [(178, 168, 148), (138, 62, 52), (96, 112, 120), (186, 180, 168), (150, 130, 70), (90, 104, 80), (60, 58, 62)]
FLYER_TINTS = [(232, 228, 214), (238, 214, 92), (232, 150, 170), (150, 200, 112), (236, 168, 84), (150, 186, 220)]
FLYER_INKS = [(36, 34, 38), (176, 40, 36), (30, 52, 120)]
CUP_TINTS = [(224, 214, 196), (205, 72, 62), (236, 236, 230), (214, 170, 90)]


def main():
    """Four variants of each kind: see the module docstring for what each row holds."""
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
        rows.append((4, v, flyer(rng)))
        rows.append((5, v, newspaper(rng)))
        rows.append((6, v, cardboard(rng)))
        rows.append((7, v, cup(rng)))
        rows.append((8, v, butts(rng)))
    sheet = np.zeros((CELL * 9, CELL * 4, 4))
    for r, c, (rgb, a) in rows:
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, :3] = rgb
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, 3] = a * 255
    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'decal_grime_atlas.png'))
    print('wrote decal_grime_atlas.png')

if __name__ == '__main__':
    main()
