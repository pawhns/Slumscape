"""Normal maps for the facade kit's masonry, so brick and stone read as laid in courses with
recessed joints under the sun and the street lamps. Same pixel grid as the colour textures
(author_base.brick: 13 x 4 px bricks with a 1 px joint at 64 px/m; cast stone 51 x 26 px blocks),
drawn as hard steps with no blur, so under nearest filtering the relief is as chunky as the texels.
Per-brick height and tilt vary a little, and a few corners are knocked off. OpenGL convention
(green up), which is what Godot reads.

Usage: python author_normals.py   (writes game/assets/textures/normals/*.png)
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures', 'normals')


def _hash(a):
    return (np.sin(a.astype(float) * 12.9898) * 43758.5453) % 1.0


def courses(size, unit_w, unit_h, joint, offset, chip=0.08, tilt=0.18):
    """Height map of a running bond: units at 1 (give or take), joints at 0."""
    yy, xx = np.mgrid[0:size, 0:size]
    row = yy // unit_h
    off = (row % 2) * offset
    lx = (xx + off) % unit_w
    ly = yy % unit_h
    uid = row * 10007 + (xx + off) // unit_w
    h = 0.82 + 0.18 * _hash(uid)
    # each unit leans a touch, so whole bricks catch the light differently (a step, not a ramp)
    lean = (_hash(uid + 3) - 0.5) * tilt
    h = h + np.where(lx < unit_w // 2, lean, -lean)
    # knocked-off corners: the texel at a unit's corner drops halfway
    corner = ((lx == joint) | (lx == unit_w - 1)) & ((ly == joint) | (ly == unit_h - 1))
    h = np.where(corner & (_hash(uid + 7) < chip * 4), h * 0.5, h)
    return np.where((lx < joint) | (ly < joint), 0.0, h)


def to_normal(h, strength):
    dx = np.roll(h, -1, 1) - h
    dy = np.roll(h, -1, 0) - h
    n = np.dstack([-dx * strength, dy * strength, np.ones_like(h)])  # image y runs down; GL green is up
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(np.clip((n * 0.5 + 0.5) * 255 + 0.5, 0, 255).astype(np.uint8), 'RGB')


def shade(size, unit_w, unit_h, joint, offset, joint_v=0.5, lip=0.78, side=0.9):
    """Multiply map that goes in the detail slot: recessed joints in shadow, a dark lower lip and a
    dim right edge on every unit. The normal map alone is too soft at 1 px joints; this is the old
    trick of painting the bevel, so the courses read as laid even under flat light."""
    yy, xx = np.mgrid[0:size, 0:size]
    row = yy // unit_h
    off = (row % 2) * offset
    lx = (xx + off) % unit_w
    ly = yy % unit_h
    m = np.ones((size, size))
    m = np.where(lx == unit_w - 1, side, m)
    m = np.where(ly == unit_h - 1, lip, m)
    m = np.where((lx < joint) | (ly < joint), joint_v, m)
    g = np.clip(m * 255 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([g, g, g]), 'RGB')


def main():
    os.makedirs(OUT, exist_ok=True)
    maps = {
        'brick_normal.png': to_normal(courses(256, 13, 4, 1, 6), 4.0),
        'stone_normal.png': to_normal(courses(256, 51, 26, 1, 25, chip=0.25, tilt=0.08), 3.0),
        'ashlar_normal.png': to_normal(courses(256, 51, 26, 1, 25, chip=0.06, tilt=0.02), 1.2),
        'block_normal.png': to_normal(courses(256, 26, 13, 2, 13, chip=0.15, tilt=0.1), 3.0),
    }
    maps.update({
        'brick_shade.png': shade(256, 13, 4, 1, 6),
        'stone_shade.png': shade(256, 51, 26, 1, 25, joint_v=0.55, lip=0.82, side=0.92),
        'ashlar_shade.png': shade(256, 51, 26, 1, 25, joint_v=0.88, lip=0.96, side=0.98),
        'block_shade.png': shade(256, 26, 13, 2, 13, joint_v=0.6, lip=0.82, side=0.92),
    })
    for name, im in maps.items():
        im.save(os.path.join(OUT, name))
    print('wrote', ', '.join(maps))


if __name__ == '__main__':
    main()
