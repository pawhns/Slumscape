"""Paint for the exposed side walls of rowhouses (game/scripts/util/side_detail.gd): faded ghost
signs, the grey or beige "buff" paint a landlord rolls over graffiti, and a few street-level tags.
Developer (2026-12-11): the big row-end walls were too blank; fill them naturally, never generic.

Ghost signs are the hand-lettered ads painted straight onto brick when the end of a row faced a
busy street or a vacant lot. They are Port Carver brands (docs/bible/01_world.md, Parody brands):
the old ones (cola, cigarettes, baby powder, a bank, a storage firm) and one newer rent-to-own job
from the docks' decline. Brand jokes live on signs, so the taglines are the bible's.

wall_sign_atlas.png, 512 x 640 RGBA, at 64 px/m like the walls:
    six signs, 256 x 128 (4 x 2 m): rows 0 to 2, two per row
    row 3 (128 px cells, 2 x 2 m): a buff patch, then three tags (graffiti_letters, kept legible)
    row 4: white painted letters, 64 x 96 each, for names lettered down a mill chimney (LETTERS)
Lettering is drawn large and solid (bible 10, Text in the world), its edges hard-thresholded so it
stays crisp under nearest filtering. Wear and fading are the shader's (shaders/wall_paint.gdshader),
by each piece's age; mortar joints are cut into the paint there too, so the paint sits on the bricks.
The buff patch is near-white and tinted per patch in the shader.

Usage: python author_wall_signs.py OUT_DIR   (default game/assets/textures/src), then print_bake.py;
writes game/assets/textures/wall_sign_index.json beside the textures.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from author_base import OUT

W, H = 512, 640
LETTERS = "CARVEMIL"   # enough for CARVER and MILL down a stack
SIGN = (256, 128)
BG = (128.0, 128.0, 128.0)   # neutral grey under alpha 0, so the empty atlas adds no saturation
SS = 4                       # lettering is drawn at 4x and thresholded down

# Windows system fonts first (the other authoring scripts use them), else the usual Linux faces.
FONTS = {
    'block': ['C:/Windows/Fonts/impact.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'],
    'serif': ['C:/Windows/Fonts/georgiab.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'],
    'script': ['C:/Windows/Fonts/arialbi.ttf', '/usr/share/fonts/truetype/freefont/FreeSansBoldOblique.ttf'],
    'sans': ['C:/Windows/Fonts/arialbd.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'],
}


def font(kind, px):
    for p in FONTS[kind]:
        if os.path.exists(p):
            return ImageFont.truetype(p, px * SS)
    raise FileNotFoundError(f'no font for {kind}: {FONTS[kind]}')


def text_mask(size, items):
    """items: (text, kind, cap_px, centre_x, centre_y[, stretch]). A hard-edged mask at size."""
    w, h = size
    img = Image.new('L', (w * SS, h * SS), 0)
    d = ImageDraw.Draw(img)
    for it in items:
        text, kind, px, cx, cy = it[:5]
        stretch = it[5] if len(it) > 5 else 1.0
        f = font(kind, px)
        box = d.textbbox((0, 0), text, font=f)
        tw, th = box[2] - box[0], box[3] - box[1]
        layer = Image.new('L', (tw + 8, th + 8), 0)
        ImageDraw.Draw(layer).text((4 - box[0], 4 - box[1]), text, font=f, fill=255)
        # sign painters squeezed or stretched letters to fill the wall: fit the width asked
        if stretch != 1.0:
            layer = layer.resize((max(1, int(layer.width * stretch)), layer.height), Image.LANCZOS)
        img.paste(255, (int(cx * SS - layer.width / 2), int(cy * SS - layer.height / 2)), layer)
    small = np.asarray(img.resize((w, h), Image.BOX)).astype(float) / 255.0
    return small > 0.45


def fit(text, kind, px, width):
    """The stretch that makes text exactly width px wide at cap px."""
    f = font(kind, px)
    box = ImageDraw.Draw(Image.new('L', (1, 1))).textbbox((0, 0), text, font=f)
    return width * SS / max(box[2] - box[0], 1)


def rect_mask(size, x0, y0, x1, y1):
    yy, xx = np.mgrid[0:size[1], 0:size[0]]
    return (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)


def paint(layers, size=SIGN):
    rgb = np.tile(np.array(BG), (size[1], size[0], 1))
    a = np.zeros((size[1], size[0]))
    for mask, colour in layers:
        rgb[mask] = colour
        a[mask] = 1.0
    return rgb, a


def item(t, kind, px, cx, cy, width=None):
    return (t, kind, px, cx, cy, fit(t, kind, px, width) if width else 1.0)


def choke_a_cola():
    field = rect_mask(SIGN, 6, 8, 250, 120)
    border = field & ~rect_mask(SIGN, 10, 12, 246, 116)
    words = text_mask(SIGN, [item('Choke-a-Cola', 'script', 38, 128, 46, 220),
                             item('NOW WITH FIZZ ROCKS.', 'sans', 13, 128, 84, 196),
                             item('SWALLOW RESPONSIBLY.', 'sans', 12, 128, 103, 176)])
    return paint([(field, (146, 40, 34)), (border, (222, 214, 196)), (words & field, (226, 218, 200))])


def coughin_nails():
    field = rect_mask(SIGN, 4, 10, 252, 118)
    words = text_mask(SIGN, [item("COUGHIN' NAILS", 'block', 34, 112, 46, 200),
                             item('SMOOTH ALL THE WAY DOWN.', 'sans', 14, 112, 86, 196)])
    # a cigarette laid across the end of the sign, filter and ash
    stick = rect_mask(SIGN, 196, 98, 246, 108)
    filt = rect_mask(SIGN, 196, 98, 212, 108)
    ash = rect_mask(SIGN, 242, 98, 246, 108)
    return paint([(field, (40, 66, 50)), (words & field, (214, 200, 160)), (stick, (220, 214, 200)),
                  (filt, (176, 120, 64)), (ash, (90, 86, 82))])


def mama_pearls():
    field = rect_mask(SIGN, 8, 6, 248, 122)
    band = rect_mask(SIGN, 8, 76, 248, 122)
    words = text_mask(SIGN, [item("MAMA PEARL'S", 'serif', 26, 128, 26, 214),
                             item('BABY POWDER', 'serif', 16, 128, 56, 150)])
    tag = text_mask(SIGN, [item("SO GENTLE YOU'LL", 'sans', 13, 128, 89, 150),
                           item('FORGET THE LAWSUIT.', 'sans', 13, 128, 108, 176)])
    return paint([(field, (212, 204, 182)), (band, (44, 62, 104)), (words & field, (44, 62, 104)),
                  (tag & band, (212, 204, 182)), (tag & field & ~band, (44, 62, 104))])


def fleece_bank():
    # lettered straight onto the brick with a drop shadow, as banks did
    words = [item('FLEECE', 'serif', 32, 124, 30, 200), item('BANK', 'serif', 32, 124, 68, 120)]
    shadow = text_mask(SIGN, [(t, k, p, x + 3, y + 3, s) for t, k, p, x, y, s in words])
    face = text_mask(SIGN, words)
    # the tagline on a plain band, no shadow: small type with a shadow muddies into one blur
    band = rect_mask(SIGN, 14, 92, 234, 122)
    tag = text_mask(SIGN, [item('YOUR MONEY. OUR FEES.', 'sans', 14, 124, 107, 200)])
    return paint([(shadow, (34, 30, 30)), (face, (222, 196, 120)), (band, (222, 196, 120)), (tag & band, (34, 30, 30))])


def own_it_never():
    field = rect_mask(SIGN, 2, 14, 254, 114)
    strip = rect_mask(SIGN, 2, 72, 254, 114)
    words = text_mask(SIGN, [item('OWN-IT-NEVER', 'block', 34, 128, 43, 236)])
    tag = text_mask(SIGN, [item('PAY FOR IT THREE TIMES.', 'sans', 13, 128, 84, 200),
                           item('OWN IT ONCE. MAYBE.', 'sans', 13, 128, 103, 166)])
    return paint([(field, (214, 172, 40)), (strip, (30, 28, 28)), (words & field, (30, 28, 28)),
                  (tag & strip, (214, 172, 40))])


def carver_storage():
    field = rect_mask(SIGN, 10, 4, 246, 124)
    rule = rect_mask(SIGN, 24, 74, 232, 77)
    words = text_mask(SIGN, [item('CARVER', 'block', 30, 128, 26, 140),
                             item('FIREPROOF STORAGE', 'block', 20, 128, 56, 212),
                             item('MOVING, PACKING, SHIPPING', 'sans', 13, 128, 91, 206),
                             item('DORSEY STREET', 'sans', 13, 128, 110, 120)])
    return paint([(field, (32, 32, 34)), (words & field, (220, 216, 204)), (rule, (220, 216, 204))])


# name, painter, era (old: hand-lettered before 1970 and long faded; new: 1990s, barely worn)
SIGNS = [('choke_a_cola', choke_a_cola, 'old'), ('coughin_nails', coughin_nails, 'old'),
         ('mama_pearls', mama_pearls, 'old'), ('fleece_bank', fleece_bank, 'old'),
         ('own_it_never', own_it_never, 'new'), ('carver_storage', carver_storage, 'old')]


def buff_patch(rng):
    """A rollered rectangle of flat paint, ragged where the roller ran out, near-white to be tinted."""
    c = 128
    yy, xx = np.mgrid[0:c, 0:c].astype(float)
    def ragged(n, lo, hi):   # a wandering edge: a smoothed random walk, not a regular zigzag
        walk = np.cumsum(rng.uniform(-1.6, 1.6, n))
        walk = np.convolve(walk - walk.mean(), np.ones(5) / 5, 'same')
        return np.clip(lo + walk + rng.uniform(-0.8, 0.8, n), lo - (hi - lo), hi)
    left, right = ragged(c, 7, 14)[:, None], ragged(c, 7, 14)[:, None]
    top, bottom = ragged(c, 5, 10)[None, :], ragged(c, 5, 10)[None, :]
    a = (xx > left) & (xx < c - right) & (yy > top) & (yy < c - bottom)
    roll = 214 + 10 * ((xx // 22) % 2) + rng.uniform(-4, 4, (c, c))     # the roller's laps
    rgb = np.repeat(roll[..., None], 3, -1)
    rgb[~a] = BG
    return rgb, a.astype(float)


# tag colours that read on red, sooty and buff brick alike (red or green tags vanish on red brick)
TAG_INKS = [(232, 232, 226), (26, 26, 30), (204, 204, 210), (228, 200, 40)]


def tag_cell(rng, text, ink):
    """A street tag kept readable: plain letters with a little slant, no letter overlap, one swoosh."""
    from graffiti_letters import layout_word, rasterize, quad
    c = 128
    yy, xx = np.mgrid[0:c, 0:c].astype(float)
    mask = np.zeros((c, c), bool)
    h, w = 34.0, 17.0 * len(text)
    x0, y0 = (c - w * 1.3) / 2, (c - h) / 2 - 6
    strokes, xmin, xmax, _ = layout_word(text, x0, y0, w, h, rng, slant=12, wave=1.0, overlap=-0.25, jitter=0.3)
    rasterize(mask, yy, xx, strokes, 4.0, rng, width_jitter=0.15)
    swoosh = quad((xmin, y0 + h + 6), ((xmin + xmax) / 2, y0 + h + 11), (xmax + 8, y0 + h + 3), 12)
    rasterize(mask, yy, xx, [swoosh], 3.0, rng)
    rgb = np.tile(np.array(BG), (c, c, 1))
    rgb[mask] = ink
    return rgb, mask.astype(float) * 0.95


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else OUT
    sheet = np.zeros((H, W, 4))
    sheet[..., :3] = BG
    index = {'atlas': 'wall_sign_atlas.png', 'px_per_m': 64, 'signs': [], 'buff': {}, 'tags': []}
    for i, (name, fn, era) in enumerate(SIGNS):
        rgb, a = fn()
        x, y = (i % 2) * SIGN[0], (i // 2) * SIGN[1]
        sheet[y:y + SIGN[1], x:x + SIGN[0], :3] = rgb
        sheet[y:y + SIGN[1], x:x + SIGN[0], 3] = a * 255
        index['signs'].append({'name': name, 'era': era, 'px': [x, y, SIGN[0], SIGN[1]]})
    rng = np.random.default_rng(1180)
    rgb, a = buff_patch(rng)
    sheet[384:512, 0:128, :3] = rgb
    sheet[384:512, 0:128, 3] = a * 255
    index['buff'] = {'px': [0, 384, 128, 128]}
    for k, word in enumerate(['REKO', 'KADE', 'TOXE']):
        trng = np.random.default_rng(4400 + k)
        rgb, a = tag_cell(trng, word, TAG_INKS[k])
        x = 128 * (k + 1)
        sheet[384:512, x:x + 128, :3] = rgb
        sheet[384:512, x:x + 128, 3] = np.clip(a * 255, 0, 255)
        index['tags'].append({'text': word, 'px': [x, 384, 128, 128]})
    index['letters'] = {}
    for k, ch in enumerate(LETTERS):
        m = text_mask((64, 96), [item(ch, 'block', 84, 32, 48)])
        x = 64 * k
        sheet[512:608, x:x + 64, :3][m] = (232, 228, 214)
        sheet[512:608, x:x + 64, 3][m] = 255
        index['letters'][ch] = [x, 512, 64, 96]
    os.makedirs(out, exist_ok=True)
    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(out, 'wall_sign_atlas.png'))
    dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures', 'wall_sign_index.json')
    with open(dst, 'w') as f:
        json.dump(index, f, indent=1, sort_keys=True)
    print('wrote', os.path.join(out, 'wall_sign_atlas.png'), 'and', dst)


if __name__ == '__main__':
    main()
