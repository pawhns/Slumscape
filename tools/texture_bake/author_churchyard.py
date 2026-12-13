"""Source texture for St. Brendan's churchyard (game/scripts/util/churchyard.gd): churchyard_atlas.png,
256 x 256 RGB, a 4 x 4 grid of 64 px cells (64 px/m through landmark_mass.gdshader, brick_cells off).

    0 mown grass          1 worn grass (paths' edges)   2 gravel path        3 grey granite headstone
    4 white marble        5 dark slate headstone        6 (glass: lit at night by the shader, unused)
    7 mossy old stone     8 yew, shadow side            9 yew, lit side     10 bark
   11 flowers on green   12 black iron                 13 fresh soil       14 dressed granite coping
   15 rubble wall

Flat bases with clustered blotches (R4): grass is two greens in clumps with a few dead tufts, not
noise; headstones are one hue each with lichen and rain streaks as small flat patches.

Also churchyard_tuft_decal.png (alpha grass cards) and church_plaques_sign.png (date stone,
foundation stone, war memorial).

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


def _chunky(rng, levels, cells, px):
    """Tiling noise quantised to len(levels) tones in px x px blocks with a 2 x 2 ordered dither
    at each tone boundary: the chunky, few-colour grass of a PS2 field texture."""
    n = _wrap_noise(rng, C, cells) * 0.7 + _wrap_noise(rng, C, cells * 3) * 0.3
    n = n.reshape(C // px, px, C // px, px).mean(axis=(1, 3))
    n = np.kron(n, np.ones((px, px)))
    bayer = np.array([[0.0, 0.5], [0.75, 0.25]])
    d = np.tile(bayer, (C // 2, C // 2)) - 0.375
    q = np.clip(((n - n.min()) / (n.max() - n.min() + 1e-6)) * len(levels) + d * 0.9, 0, len(levels) - 1e-3)
    idx = q.astype(int)
    return np.array(levels, float)[idx] + jitter(rng, (C, C, 1), 3)


def grass(rng, worn=False):
    # muted olive, four tones in 2 px clumps; a few straw-coloured blades (Clean PS2: no ink, R4)
    levels = [[50, 62, 38], [60, 74, 44], [72, 84, 50], [86, 94, 58]]
    if worn:
        levels = [[74, 72, 50], [84, 82, 56], [96, 90, 62], [108, 98, 70]]
    rgb = _chunky(rng, levels, 8, 2)
    blades = rng.random((C, C)) > 0.975
    rgb[blades] = (118, 112, 74)
    rgb[np.roll(blades, 1, axis=0)] *= 0.85
    if worn:
        bare = _wrap_noise(rng, C, 12) > 0.66
        rgb[bare] = np.array([102, 90, 68], float) + jitter(rng, (int(bare.sum()), 1), 4)
    return rgb


def tufts(rng):
    """churchyard_tuft_decal.png: 128 x 128 RGBA, four tufts drawn at 32 x 32 and doubled into the
    2 x 2 quadrants (chunky 2 px blades) for crossed alpha cards: two short mown clumps, a long
    seeding clump, a dock-leaf clump. Transparent texels carry the mid green so mips stay green."""
    img = np.zeros((32, 128, 4), float)
    greens = [(54, 68, 40), (66, 80, 46), (80, 90, 54), (104, 102, 66)]
    for t in range(4):
        x0 = t * 32
        n = [14, 18, 22, 10][t]
        top = [14, 10, 2, 12][t]
        for b in range(n):
            x = x0 + 3 + int(rng.integers(0, 26))
            h = int(rng.integers(32 - top - 10, 32 - top + 1))
            lean = rng.uniform(-0.35, 0.35)
            c = greens[int(rng.integers(0, 3))] if rng.random() > 0.15 else greens[3]
            for k in range(h):
                xx = int(round(x + lean * k * (k / max(h, 1))))
                yy = 31 - k
                if x0 <= xx < x0 + 32:
                    img[yy, xx, :3] = np.array(c) * (0.75 + 0.25 * k / h)
                    img[yy, xx, 3] = 255
            if t == 2 and rng.random() > 0.5:   # seed heads on the long grass
                xx = int(round(x + lean * h))
                for dy in range(3):
                    if x0 <= xx < x0 + 32 and 31 - h - dy >= 0:
                        img[31 - h - dy, xx, :3] = (130, 118, 80)
                        img[31 - h - dy, xx, 3] = 255
        if t == 3:   # a broad leaf or two
            for _ in range(3):
                cx = x0 + int(rng.integers(8, 24))
                for k in range(10):
                    w = int(3 - abs(k - 5) * 0.5)
                    for dx in range(-w, w + 1):
                        img[31 - k, cx + dx, :3] = (58, 76, 42)
                        img[31 - k, cx + dx, 3] = 255
    out = np.zeros((128, 128, 4), float)
    for t in range(4):
        q = np.kron(img[:, t * 32:(t + 1) * 32], np.ones((2, 2, 1)))
        out[(t // 2) * 64:(t // 2) * 64 + 64, (t % 2) * 64:(t % 2) * 64 + 64] = q
    clear = out[..., 3] < 1
    out[clear, :3] = (66, 80, 46)
    return out


def plaques():
    """church_plaques_sign.png: 128 x 128 RGB, three carved or cast panels for StBrendansParts:
    rows 0-39 the date stone over the portal, 40-79 the foundation stone, 80-127 the bronze war
    memorial on the tower."""
    from PIL import ImageDraw
    img = Image.new('RGB', (128, 128), (150, 148, 140))
    d = ImageDraw.Draw(img)
    rng = np.random.default_rng(1847)
    a = np.asarray(img).astype(float)
    a[0:80] += (rng.random((80, 128, 1)) - 0.5) * 10
    a[80:128] = np.array([92, 74, 46], float) + (rng.random((48, 128, 1)) - 0.5) * 8
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)

    def carved(xy, text, dark, light):
        d.text((xy[0] + 1, xy[1] + 1), text, fill=light)
        d.text(xy, text, fill=dark)

    d.rectangle((1, 1, 126, 38), outline=(118, 116, 108))
    carved((36, 6), 'A.D. 1847', (70, 68, 64), (184, 182, 174))
    carved((22, 22), 'ST. BRENDAN', (70, 68, 64), (184, 182, 174))
    d.rectangle((1, 41, 126, 78), outline=(118, 116, 108))
    carved((10, 46), 'THIS STONE WAS LAID', (74, 72, 68), (180, 178, 170))
    carved((30, 60), 'MAY 17 1847', (74, 72, 68), (180, 178, 170))
    d.rectangle((2, 82, 125, 125), outline=(140, 118, 74))
    d.rectangle((4, 84, 123, 123), outline=(66, 52, 32))
    for i, line in enumerate(['IN MEMORY OF THE', 'MEN OF THIS PARISH', '1917 - 1918']):
        carved((10 if i < 2 else 30, 87 + i * 12), line, (54, 42, 26), (150, 126, 82))
    return img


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
    Image.fromarray(np.clip(tufts(rng), 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(out, 'churchyard_tuft_decal.png'))
    plaques().save(os.path.join(out, 'church_plaques_sign.png'))
    print('wrote churchyard_atlas.png, churchyard_tuft_decal.png, church_plaques_sign.png to', out)


if __name__ == '__main__':
    main()
