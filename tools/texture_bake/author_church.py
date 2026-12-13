"""Source texture for St. Brendan's (game/scripts/util/st_brendans.gd), the closed parish church in
Mercer Flats. church_atlas.png, 256 x 256 RGB, a 4 x 4 grid of 64 px cells laid out like
house_mass.png, each tiling on its own across 1 m (64 px/m) through landmark_mass.gdshader with
brick_cells off (no cell here is common brick).

    0 plywood (boarded windows)    1 statue stone (limestone)   2 rubble stone       3 rubble, sooty
    4 dressed granite (ashlar)     5 slate                      6 window glass       7 leaded quarry glass
    8 oak boards (doors)           9 lead (flashing, ridge)    10 granite steps     11 stained glass
   12 black iron (rails, lamps)   13 louvre boards            14 clock enamel blue 15 gilt

The walls follow the two reference photos (project files landmarks/st_brendans_refs/): dark
coursed rubble of slate-grey and rusty stones in pale lime mortar, with dressed light-grey granite
for quoins, buttresses, surrounds and the tower's string courses.

Usage: python author_church.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

from author_base import jitter, _wrap_noise
from author_mass import glass as house_glass, iron as house_iron

C = 64
NAMES = ['plywood', 'statue', 'rubble', 'rubble_sooty', 'ashlar', 'slate', 'glass', 'quarry_glass',
         'oak', 'lead', 'steps', 'stained_glass', 'iron', 'louvre', 'clock_blue', 'gilt']
CELL = {n: i for i, n in enumerate(NAMES)}   # st_brendans.gd reads the indices


def _grid():
    return np.mgrid[0:C, 0:C]


def _voronoi(rng, n, stretch):
    """Nearest and second-nearest distance and the owner of each texel for n seeds on a wrapped
    64 px tile, distances measured with y stretched so stones lie flat in courses."""
    yy, xx = _grid()
    # roughly coursed: seeds on rows, jittered, so the stones read as laid, not as crazy paving
    rows = max(2, int(round(np.sqrt(n / 2.2))))
    per = max(2, n // rows)
    pts = []
    for r in range(rows):
        for k in range(per):
            pts.append(((r + 0.5 + rng.uniform(-0.18, 0.18)) * C / rows,
                        ((k + 0.5 + (0.5 if r % 2 else 0.0)) + rng.uniform(-0.3, 0.3)) * C / per))
    pts = np.array(pts)
    d = np.full((len(pts), C, C), 1e9)
    for i, (py, px) in enumerate(pts):
        for oy in (-C, 0, C):
            for ox in (-C, 0, C):
                dd = np.sqrt(((yy - py - oy) * stretch) ** 2 + (xx - px - ox) ** 2)
                d[i] = np.minimum(d[i], dd)
    order = np.argsort(d, axis=0)
    d1 = np.take_along_axis(d, order[:1], 0)[0]
    d2 = np.take_along_axis(d, order[1:2], 0)[0]
    return d1, d2, order[0]


def rubble(rng, sooty=False):
    """Roughly coursed rubble (first reference): flattish stones of random length in courses of
    random height that wander a texel or two, corners knocked off, pointed in grey lime mortar."""
    palette = np.array([[88, 92, 90], [72, 76, 78], [104, 104, 98], [96, 84, 70], [118, 98, 76],
                        [64, 66, 70], [110, 112, 108], [82, 74, 66]], float)
    rgb = np.zeros((C, C, 3))
    mortar = np.ones((C, C), bool)    # anything no stone covers is mortar
    lit = np.zeros((C, C), bool)
    heights = []
    while sum(heights) < C:
        heights.append(int(rng.integers(7, 14)))
    heights[-1] -= sum(heights) - C          # the last course closes the tile
    if heights[-1] < 6:
        heights[-2] += heights.pop()
    y = 0
    for h in heights:
        x = int(rng.integers(0, 12))
        lengths = []
        while sum(lengths) < C:
            lengths.append(int(rng.integers(10, 26)))
        lengths[-1] -= sum(lengths) - C
        if lengths[-1] < 8:
            lengths[-2] += lengths.pop()
        for L in lengths:
            tone = palette[rng.integers(0, len(palette))] + rng.uniform(-8, 8)
            dip = int(rng.integers(0, 2))      # stones sit a texel high or low in their course
            for dx in range(L):
                for dy in range(h):
                    px, py = (x + dx) % C, (y + dy + dip) % C
                    edge = dx == L - 1 or dy == h - 1
                    corner = (dx in (0, L - 2) and dy in (0, h - 2)) and rng.random() < 0.7
                    if not (edge or corner):
                        rgb[py, px] = tone
                        mortar[py, px] = False
                        lit[py, px] = dy == 0
            x += L
        y += h
    rgb += jitter(rng, (C, C, 1), 4)
    rgb[lit] = rgb[lit] * 1.12
    rgb[mortar] = (122, 120, 112) if not sooty else (86, 84, 80)
    if sooty:
        rgb = rgb * 0.74
    lichen = (_wrap_noise(rng, C, 6) > 0.8) & ~mortar
    rgb[lichen] = rgb[lichen] * 0.8 + np.array([120, 124, 92]) * 0.2
    return rgb


def ashlar(rng):
    """Dressed light-grey granite: 0.25 m courses of 0.5 m blocks, speckled, a tooled margin."""
    yy, xx = _grid()
    course = yy // 16
    off = np.where(course % 2 == 1, 16, 0)
    bx = (xx + off) % 32
    by = yy % 16
    bid = course * 7 + (xx + off) // 32
    tone = ((np.sin(bid * 12.9898) * 43758.5453) % 1.0 - 0.5) * 16
    rgb = np.tile(np.array([150, 150, 146], float), (C, C, 1)) + tone[..., None] + jitter(rng, (C, C, 1), 5)
    speck = rng.random((C, C)) > 0.86
    rgb[speck] = rgb[speck] * 0.78
    rgb[(by == 1) | (bx == 1)] += 10                                # tooled margin catches light
    rgb[(by == 14) | (bx == 30)] -= 10
    rgb[(by == 15) | (bx == 31)] = (126, 124, 118)                  # fine joint
    stain = (_wrap_noise(rng, C, 8) > 0.7)
    rgb[stain] = rgb[stain] * 0.88
    return rgb


def slate(rng):
    yy, xx = _grid()
    course = yy // 16
    off = np.where(course % 2 == 1, 8, 0)
    sx = (xx + off) % 16
    sid = course * 11 + (xx + off) // 16
    tone = ((np.sin(sid * 7.13) * 9341.7) % 1.0 - 0.5) * 18
    rgb = np.tile(np.array([66, 70, 80], float), (C, C, 1)) + tone[..., None] + jitter(rng, (C, C, 1), 3)
    rgb[(yy % 16) == 15] = (40, 42, 48)                            # the shadow under each course
    rgb[(yy % 16) == 14] = (52, 54, 62)
    rgb[sx == 0] = (46, 48, 56)
    swap = ((np.sin(sid * 3.7) * 513.1) % 1.0) > 0.9                 # replaced slates, a shade off
    rgb[swap] = rgb[swap] + np.array([14, 10, 6])
    lichen = (_wrap_noise(rng, C, 5) > 0.82) & (yy % 16 < 13)
    rgb[lichen] = (112, 118, 92)
    return rgb


def quarry_glass(rng):
    """Leaded diamond quarries, as on the nave windows of the first reference: dull green-grey
    glass in dark lead cames on a 0.19 m diamond."""
    yy, xx = _grid()
    a = (xx + yy) % 12
    b = (xx - yy) % 12
    came = (a == 0) | (b == 0)
    qid = ((xx + yy) // 12) * 13 + ((xx - yy) // 12)
    tone = ((np.sin(qid * 4.31) * 2711.3) % 1.0 - 0.5) * 18
    rgb = np.tile(np.array([92, 104, 100], float), (C, C, 1)) + tone[..., None] + jitter(rng, (C, C, 1), 3)
    sheen = (a < 4) & (b > 6)
    rgb[sheen] = rgb[sheen] + 18
    rgb[came] = (38, 40, 42)
    return rgb


def stained_glass(rng):
    """Stained glass for the tower window and the rose: mostly deep blue, with red, gold and green
    pieces in black cames, as the second reference's windows read from the street."""
    d1, d2, owner = _voronoi(rng, 22, 1.0)
    n = owner.max() + 1
    palette = np.array([[40, 62, 128], [30, 48, 110], [58, 84, 150], [36, 56, 120], [130, 40, 44],
                        [176, 140, 52], [52, 102, 70], [46, 70, 136]], float)
    rgb = palette[rng.integers(0, len(palette), n)][owner] + jitter(rng, (C, C, 1), 4)
    rgb[d2 - d1 < 1.5] = (24, 24, 28)
    return rgb


def oak(rng):
    yy, xx = _grid()
    board = xx // 10
    bt = ((np.sin(board * 5.7) * 811.3) % 1.0 - 0.5) * 16
    rgb = np.tile(np.array([150, 104, 56], float), (C, C, 1)) + bt[..., None] + jitter(rng, (C, C, 1), 4)
    grain = (np.sin(xx * 1.3 + board * 2.1 + np.sin(yy * 0.11 + board) * 1.2) > 0.75)
    rgb[grain] = rgb[grain] * 0.86
    rgb[xx % 10 == 9] = (84, 56, 32)                                 # V joint between boards
    rgb[xx % 10 == 0] = rgb[xx % 10 == 0] + 10
    return rgb


def lead(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([104, 110, 116], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    rgb[xx % 32 == 0] = (82, 86, 92)                                  # rolls
    rgb[xx % 32 == 1] = (128, 134, 140)
    bloom = _wrap_noise(rng, C, 8) > 0.72                             # white oxide bloom
    rgb[bloom] = rgb[bloom] * 0.8 + np.array([180, 184, 182]) * 0.2
    return rgb


def steps(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([162, 160, 154], float), (C, C, 1)) + jitter(rng, (C, C, 1), 5)
    speck = rng.random((C, C)) > 0.85
    rgb[speck] = rgb[speck] * 0.8
    worn = _wrap_noise(rng, C, 4) > 0.6
    rgb[worn] = rgb[worn] + 8
    rgb[xx % 40 == 0] = (128, 126, 120)                               # joint between step stones
    return rgb


def statue(rng):
    rgb = np.tile(np.array([206, 204, 194], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    stain = _wrap_noise(rng, C, 6) > 0.7
    rgb[stain] = rgb[stain] * 0.86
    return rgb


def plywood(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([150, 128, 96], float), (C, C, 1)) + jitter(rng, (C, C, 1), 4)
    grain = np.sin(yy * 0.9 + np.sin(xx * 0.07) * 2.0) > 0.8
    rgb[grain] = rgb[grain] * 0.88
    grey = _wrap_noise(rng, C, 5) > 0.55                              # weathered to silver
    rgb[grey] = rgb[grey] * 0.7 + np.array([120, 118, 112]) * 0.3
    screws = ((xx % 20) == 3) & ((yy % 12) == 5)
    rgb[screws] = (60, 56, 50)
    rgb[xx == 0] = (90, 78, 62)                                        # sheet edge
    return rgb


def louvre(rng):
    yy, xx = _grid()
    rgb = np.tile(np.array([96, 94, 90], float), (C, C, 1)) + jitter(rng, (C, C, 1), 5)
    grain = np.sin(yy * 1.1 + np.sin(xx * 0.09) * 2.0) > 0.85
    rgb[grain] = rgb[grain] * 0.86
    rgb[yy % 16 == 15] = (60, 58, 56)
    peel = _wrap_noise(rng, C, 8) > 0.75
    rgb[peel] = (128, 132, 120)                                       # old green paint left on
    return rgb


def clock_blue(rng):
    rgb = np.tile(np.array([70, 128, 176], float), (C, C, 1)) + jitter(rng, (C, C, 1), 3)
    chip = _wrap_noise(rng, C, 12) > 0.84
    rgb[chip] = (54, 98, 138)
    return rgb


def gilt(rng):
    rgb = np.tile(np.array([196, 160, 72], float), (C, C, 1)) + jitter(rng, (C, C, 1), 5)
    dull = _wrap_noise(rng, C, 16) > 0.78
    rgb[dull] = (162, 132, 66)
    return rgb


def atlas(rng):
    img = np.full((256, 256, 3), 128.0)
    cells = [plywood(rng), statue(rng), rubble(rng), rubble(rng, True), ashlar(rng), slate(rng),
             house_glass(rng), quarry_glass(rng), oak(rng), lead(rng), steps(rng), stained_glass(rng),
             house_iron(rng), louvre(rng), clock_blue(rng), gilt(rng)]
    for i, c in enumerate(cells):
        x, y = (i % 4) * C, (i // 4) * C
        img[y:y + C, x:x + C] = c
    return img


def sign(rng):
    """The parish board by the steps: 256 x 128 px (2.0 x 1.0 m at 128 px/m, the density cap), gilt
    letters on navy, the notice pasted on below. Every letter is the 5x7 font doubled, 14 px tall."""
    import pixel_font as pf

    def words(img, text, y, color):
        w = pf.text_width(text)
        tmp = np.zeros((7, w, 3))
        mask = np.zeros((7, w, 3))
        pf.draw(tmp, text, 0, 0, (1, 1, 1))
        big = np.kron(tmp, np.ones((2, 2, 1)))
        x = (256 - w * 2) // 2
        reg = img[y:y + 14, x:x + w * 2]
        reg[big[..., 0] > 0.5] = color

    img = np.tile(np.array([34, 44, 72], float), (128, 256, 1)) + jitter(rng, (128, 256, 1), 3)
    rim = (150, 122, 62)
    img[:5] = rim
    img[-5:] = rim
    img[:, :5] = rim
    img[:, -5:] = rim
    gold = (214, 178, 88)
    words(img, "ST. BRENDAN'S", 14, gold)
    words(img, "PARISH CHURCH", 36, gold)
    img[62:116, 40:216] = (214, 210, 196)                               # the pasted notice
    img[62, 40:216] = (180, 176, 164)
    img[115, 40:216] = (184, 180, 168)
    ink = (40, 40, 44)
    words(img, "FUNERALS BY", 72, ink)
    words(img, "ARRANGEMENT", 94, ink)
    return img


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rng = np.random.default_rng(1874)
    Image.fromarray(np.clip(atlas(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'church_atlas.png'))
    Image.fromarray(np.clip(sign(rng), 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'church_sign.png'))
    print('wrote church_atlas.png, church_sign.png to', out)


if __name__ == '__main__':
    main()
