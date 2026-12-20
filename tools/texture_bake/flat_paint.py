"""Flat paint helpers for Clean PS2 source textures (style fix 6b, 2026-12-20).

R4, L-043 and first-pass line 3: one flat base hue per part, wear as hard-edged clusters (chips one or
two texels, blotches up to five), repaint patches as flat rectangles, rust runs in two flat steps,
grain as hard runs. No sine ramps, no noise, no jitter, so a texture holds a few dozen colours and most
neighbouring texels match (style_check's flat-paint gate). Every helper wraps, so tiles still tile.
Used by author_props.py; meant for the pistol and wall repaints too (6c, 6d).
"""
import numpy as np

import pixel_font

def clusters(rgb, rng, color, n, cells=(1, 3), weight=None):
    """n hard-edged chips: a seed texel plus a short random walk, all one flat colour (no rim, L-043).
    weight (H x W, 0..1) biases where they land; the walk wraps so the tile still tiles. A box-projected
    tile's edges are not the part's edges, so street props scatter evenly and leave the edge wear to
    the geometry's vertex-colour grime."""
    h, w = rgb.shape[:2]
    placed = tries = 0
    while placed < n and tries < n * 40:
        tries += 1
        y, x = int(rng.integers(0, h)), int(rng.integers(0, w))
        if weight is not None and rng.random() > weight[y, x]:
            continue
        for _ in range(int(rng.integers(cells[0], cells[1] + 1))):
            rgb[y % h, x % w] = color
            if rng.random() < 0.5:
                x += int(rng.choice((-1, 1)))
            else:
                y += int(rng.choice((-1, 1)))
        placed += 1
    return rgb


def patches(rgb, rng, color, n, w_range, h_range):
    """Flat repaint rectangles (a city crew painting over tags in a near match), one ragged side."""
    h, w = rgb.shape[:2]
    for _ in range(n):
        pw, ph = int(rng.integers(*w_range)), int(rng.integers(*h_range))
        x, y = int(rng.integers(0, w)), int(rng.integers(0, h))
        for row in range(ph):
            cut = int(rng.integers(0, 3))
            for col in range(pw - cut):
                rgb[(y + row) % h, (x + col) % w] = color
    return rgb


def runs(rgb, rng, n, color, faded, length=(10, 30)):
    """Rust weeping down from a seam: one texel wide, a flat core then a flat paler tail."""
    h, w = rgb.shape[:2]
    for _ in range(n):
        x, y = int(rng.integers(0, w)), int(rng.integers(0, h))
        ln = int(rng.integers(*length))
        for i in range(ln):
            rgb[(y + i) % h, x] = color if i < ln // 2 else faded
    return rgb


def grain(rgb, rng, color, n, length=(6, 24)):
    """Wood grain as long one-texel runs along u, stepping a row now and then (not a sine)."""
    h, w = rgb.shape[:2]
    for _ in range(n):
        x, y = int(rng.integers(0, w)), int(rng.integers(0, h))
        for i in range(int(rng.integers(*length))):
            rgb[y % h, (x + i) % w] = color
            if rng.random() < 0.08:
                y += int(rng.choice((-1, 1)))
    return rgb


def fill(size, color, h=None):
    return np.ones((h or size, size, 3)) * np.array(color, float)


def draw_big(img, text, x, y, color):
    """The 5x7 font at twice the size (each texel 2 x 2): stencil words 14 texels tall, 11 cm at
    128 px/m, over first-pass line 7's 12 px floor."""
    probe = np.ones((7, pixel_font.text_width(text, 5), 3))
    pixel_font.draw(probe, text, 0, 0, (0.0, 0.0, 0.0), size=5)
    mask = probe[..., 0] == 0
    big = np.repeat(np.repeat(mask, 2, 0), 2, 1)
    hh, ww = big.shape
    region = img[y:y + hh, x:x + ww]
    region[big[:region.shape[0], :region.shape[1]]] = color


def big_width(text):
    return pixel_font.text_width(text, 5) * 2


def wear_groups(rgb, rng, color, groups, per_group=(3, 6), spread=4, cells=(2, 5)):
    """Wear that reads as a worn patch, not speckle: groups of chips within a few texels of each other
    (where a boot or a bag keeps hitting), each chip a short walk in one flat colour."""
    h, w = rgb.shape[:2]
    for _ in range(groups):
        cy, cx = int(rng.integers(0, h)), int(rng.integers(0, w))
        for _ in range(int(rng.integers(per_group[0], per_group[1] + 1))):
            y = cy + int(rng.integers(-spread, spread + 1))
            x = cx + int(rng.integers(-spread * 2, spread * 2 + 1))
            for _ in range(int(rng.integers(cells[0], cells[1] + 1))):
                rgb[y % h, x % w] = color
                if rng.random() < 0.6:
                    x += int(rng.choice((-1, 1)))
                else:
                    y += int(rng.choice((-1, 1)))
    return rgb
