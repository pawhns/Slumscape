"""Billboard faces for Port Carver (game/scripts/util/billboard.gd). Developer (2026-12-12): build
billboards from the row-end sign brands and put them round the city for height.

These are 2003's printed vinyl, not faded hand-lettering: full colour, big type, one picture. The
brands and taglines are the bible's (01_world.md, Parody brands), word for word. Ads follow the
city's state: the docks are dying, so payday loans and rent-to-own sit beside the beer, the cola
and the cigarettes, and the Seaborne casino counts down to its opening. The countdown's days are
not painted on: the face leaves a white panel, and Billboard lays three digits from the strip below
on it, so the number can follow the sim.

billboard_atlas.png, 512 x 640 RGB, a face 256 x 128 (a 6 x 3 m poster panel, about 43 px/m: it is
read from across a street or a block away, never up close):
    rows 0 to 3: eight faces, two per row
    row 4: digits 0 to 9, 48 x 64 px each, dark on white (the countdown's); under them, 512 x 64,
           the Carver Trust Building's rooftop sign
Lettering is drawn large and hard-edged like the wall signs (author_wall_signs.py). Every line is
at least 12 px tall so it reads in game.

Usage: python author_billboards.py OUT_DIR   (default game/assets/textures/src), then print_bake.py;
writes game/assets/textures/billboard_index.json beside the textures.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

from author_base import OUT
from author_wall_signs import text_mask, item, rect_mask, SS

W, H = 512, 640
FACE = (256, 128)
DIGIT = (48, 64)


def shapes(size, fn):
    """A hard-edged mask from PIL drawing calls (fn(draw, s) with s the supersample factor)."""
    w, h = size
    img = Image.new('L', (w * SS, h * SS), 0)
    fn(ImageDraw.Draw(img), SS)
    return np.asarray(img.resize((w, h), Image.BOX)).astype(float) / 255.0 > 0.5


def compose(base, layers, size=FACE):
    rgb = np.tile(np.array(base, float), (size[1], size[0], 1))
    for mask, colour in layers:
        rgb[mask] = colour
    return rgb


def gradient(rgb, top, bottom, mask=None):
    """A vertical wash from top to bottom colour over mask (or the whole face): printed skies."""
    h = rgb.shape[0]
    t = np.linspace(0, 1, h)[:, None, None]
    wash = np.array(top, float) * (1 - t) + np.array(bottom, float) * t
    wash = np.broadcast_to(wash, rgb.shape)
    m = np.ones(rgb.shape[:2], bool) if mask is None else mask
    rgb[m] = wash[m]
    return rgb


# ---- the faces -------------------------------------------------------------------------------

def seaborne():
    """The casino countdown: night sky, the tower lit gold, GRAND OPENING IN [___] DAYS."""
    rgb = gradient(np.zeros((128, 256, 3)), (20, 28, 60), (64, 48, 92))
    tower = shapes(FACE, lambda d, s: (d.polygon([(186 * s, 120 * s), (196 * s, 22 * s), (214 * s, 10 * s),
                                                   (232 * s, 22 * s), (242 * s, 120 * s)], fill=255)))
    windows = np.zeros((128, 256), bool)
    windows[26:118:6, 196:238:5] = True
    windows &= tower
    water = rect_mask(FACE, 0, 112, 256, 128)
    words = text_mask(FACE, [item('SEABORNE', 'serif', 24, 92, 20, 168),
                             item('CASINO AND RESIDENCES', 'sans', 12, 92, 42, 168),
                             item('GRAND OPENING IN', 'sans', 14, 92, 64, 150)])
    days = text_mask(FACE, [item('DAYS', 'block', 20, 140, 92)])
    # the panel the digits go on: Billboard lays three digits from row 4 across it
    panel = rect_mask(FACE, 30, 78, 110, 106)
    return _over(rgb, [
        (tower, (36, 34, 48)), (windows, (238, 196, 96)), (water, (18, 22, 40)),
        (words, (236, 206, 120)), (days, (236, 206, 120)), (panel, (236, 232, 222))])


def _over(rgb, layers):
    for mask, colour in layers:
        rgb[mask] = colour
    return rgb


def cash_hustle():
    rgb = compose((36, 112, 64), [])
    band = rect_mask(FACE, 0, 86, 256, 128)
    bill = shapes(FACE, lambda d, s: d.rectangle([186 * s, 12 * s, 244 * s, 46 * s], fill=255))
    bill_in = shapes(FACE, lambda d, s: d.ellipse([205 * s, 18 * s, 225 * s, 40 * s], fill=255))
    words = text_mask(FACE, [item('CASH HUSTLE', 'block', 30, 92, 24, 170),
                             item('PAYDAY ADVANCE', 'block', 18, 92, 58, 160)])
    tag = text_mask(FACE, [item('SHORT-TERM LOANS.', 'sans', 13, 128, 98, 160),
                           item('LONG-TERM RELATIONSHIPS.', 'sans', 13, 128, 116, 216)])
    return _over(rgb, [(band, (240, 214, 64)), (bill, (196, 220, 176)), (bill_in, (36, 112, 64)),
                       (words, (246, 240, 220)), (tag & band, (30, 40, 30))])


def own_it_never():
    rgb = compose((228, 186, 40), [])
    tv = shapes(FACE, lambda d, s: d.rectangle([182 * s, 14 * s, 244 * s, 62 * s], fill=255))
    screen = shapes(FACE, lambda d, s: d.rectangle([188 * s, 20 * s, 238 * s, 56 * s], fill=255))
    tag_shape = shapes(FACE, lambda d, s: d.polygon([(200 * s, 66 * s), (248 * s, 66 * s), (248 * s, 84 * s),
                                                     (200 * s, 84 * s), (192 * s, 75 * s)], fill=255))
    strip = rect_mask(FACE, 0, 88, 256, 128)
    words = text_mask(FACE, [item('OWN-IT-NEVER', 'block', 32, 92, 30, 172),
                             item('RENT TO OWN', 'sans', 14, 92, 64, 110)])
    price = text_mask(FACE, [item('$9.99', 'sans', 12, 222, 75)])
    tag = text_mask(FACE, [item('PAY FOR IT THREE TIMES.', 'sans', 13, 128, 99, 200),
                           item('OWN IT ONCE. MAYBE.', 'sans', 13, 128, 116, 166)])
    return _over(rgb, [(tv, (40, 38, 40)), (screen, (96, 140, 168)), (tag_shape, (196, 40, 32)),
                       (price & tag_shape, (246, 240, 230)), (strip, (30, 28, 28)), (words & ~strip, (30, 28, 28)),
                       (tag & strip, (228, 186, 40))])


def choke_a_cola():
    rgb = gradient(np.zeros((128, 256, 3)), (176, 36, 32), (120, 22, 22))
    can = shapes(FACE, lambda d, s: d.rounded_rectangle([196 * s, 14 * s, 236 * s, 116 * s], 6 * s, fill=255))
    stripe = shapes(FACE, lambda d, s: d.polygon([(196 * s, 60 * s), (236 * s, 48 * s), (236 * s, 64 * s),
                                                  (196 * s, 76 * s)], fill=255)) & can
    rims = (rect_mask(FACE, 196, 14, 236, 20) | rect_mask(FACE, 196, 110, 236, 116)) & can
    fizz = shapes(FACE, lambda d, s: [d.ellipse([(x - 2) * s, (y - 2) * s, (x + 2) * s, (y + 2) * s], fill=255)
                                      for x, y in [(186, 20), (178, 34), (190, 44), (182, 10), (172, 22)]])
    words = text_mask(FACE, [item('Choke-a-Cola', 'script', 34, 92, 40, 172),
                             item('NOW WITH FIZZ ROCKS.', 'sans', 13, 92, 78, 168),
                             item('SWALLOW RESPONSIBLY.', 'sans', 12, 92, 98, 150)])
    return _over(rgb, [(can, (200, 44, 38)), (stripe, (240, 232, 220)), (rims, (176, 176, 180)),
                       (fizz, (240, 232, 220)), (words, (246, 238, 226))])


def coughin_nails():
    rgb = gradient(np.zeros((128, 256, 3)), (214, 150, 86), (170, 96, 58))   # a desert sunset
    mesa = shapes(FACE, lambda d, s: d.polygon([(0, 96 * s), (40 * s, 80 * s), (70 * s, 80 * s), (90 * s, 92 * s),
                                                (256 * s, 92 * s), (256 * s, 128 * s), (0, 128 * s)], fill=255))
    # one big cigarette, lit, with its smoke curling up: the ad's whole picture
    stick = shapes(FACE, lambda d, s: d.polygon([(176 * s, 86 * s), (246 * s, 62 * s), (249 * s, 70 * s),
                                                 (179 * s, 94 * s)], fill=255))
    filt = shapes(FACE, lambda d, s: d.polygon([(176 * s, 86 * s), (196 * s, 79 * s), (199 * s, 87 * s),
                                                (179 * s, 94 * s)], fill=255))
    ember = shapes(FACE, lambda d, s: d.polygon([(240 * s, 64 * s), (246 * s, 62 * s), (249 * s, 70 * s),
                                                 (243 * s, 72 * s)], fill=255))
    smoke = shapes(FACE, lambda d, s: [d.line([((246 + 6 * np.sin(k * 0.6)) * s, (60 - k * 4) * s),
                                               ((246 + 6 * np.sin(k * 0.6 + 0.6)) * s, (56 - k * 4) * s)],
                                              fill=255, width=3 * s) for k in range(12)])
    words = text_mask(FACE, [item("COUGHIN' NAILS", 'block', 28, 100, 28, 184)])
    tag = text_mask(FACE, [item('SMOOTH ALL THE WAY DOWN.', 'sans', 13, 100, 60, 184)])
    band = rect_mask(FACE, 0, 104, 256, 128)
    warn = text_mask(FACE, [item('SMOKING IS BAD FOR YOU. ASK ANYONE.', 'sans', 12, 128, 116, 236)])
    return _over(rgb, [(mesa, (96, 52, 40)), (smoke, (226, 214, 204)), (stick, (240, 236, 228)), (filt, (196, 132, 70)),
                       (ember, (226, 80, 40)), (words, (250, 238, 214)),
                       (tag, (60, 30, 22)), (band, (238, 236, 228)), (warn & band, (24, 24, 24))])


def fleece_bank():
    rgb = compose((24, 46, 90), [])
    sheep = shapes(FACE, lambda d, s: [d.ellipse([186 * s, 30 * s, 238 * s, 70 * s], fill=255),
                                       d.ellipse([228 * s, 34 * s, 248 * s, 52 * s], fill=255)])
    legs = shapes(FACE, lambda d, s: [d.rectangle([(x) * s, 66 * s, (x + 4) * s, 84 * s], fill=255) for x in (194, 206, 216, 228)])
    face = shapes(FACE, lambda d, s: d.ellipse([234 * s, 38 * s, 246 * s, 50 * s], fill=255))
    words = text_mask(FACE, [item('FLEECE BANK', 'serif', 30, 92, 34, 168)])
    tag = text_mask(FACE, [item('YOUR MONEY. OUR FEES.', 'sans', 14, 92, 70, 168)])
    band = rect_mask(FACE, 0, 98, 256, 128)
    small = text_mask(FACE, [item('FEES MAY APPLY. THEY WILL.', 'sans', 12, 128, 113, 200)])
    return _over(rgb, [(sheep, (236, 232, 220)), (legs, (30, 30, 34)), (face, (30, 30, 34)),
                       (words, (226, 196, 112)), (tag, (236, 232, 220)), (band, (226, 196, 112)), (small & band, (24, 46, 90))])


def mama_pearls():
    rgb = compose((214, 226, 236), [])
    bottle = shapes(FACE, lambda d, s: [d.rounded_rectangle([196 * s, 30 * s, 236 * s, 116 * s], 8 * s, fill=255),
                                        d.rectangle([208 * s, 16 * s, 224 * s, 30 * s], fill=255)])
    label = rect_mask(FACE, 200, 56, 232, 92) & bottle
    puff = shapes(FACE, lambda d, s: [d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=255)
                                      for x, y, r in [(180, 26, 8), (170, 40, 6), (186, 12, 5), (164, 20, 4)]])
    words = text_mask(FACE, [item("MAMA PEARL'S", 'serif', 26, 92, 28, 172),
                             item('BABY POWDER', 'serif', 16, 92, 56, 120)])
    tag = text_mask(FACE, [item("SO GENTLE YOU'LL", 'sans', 13, 92, 86, 140),
                           item('FORGET THE LAWSUIT.', 'sans', 13, 92, 106, 166)])
    return _over(rgb, [(puff, (246, 244, 240)), (bottle, (240, 232, 236)), (label, (44, 62, 104)),
                       (words, (44, 62, 104)), (tag, (176, 72, 96))])


def sudz_light():
    rgb = gradient(np.zeros((128, 256, 3)), (40, 92, 160), (24, 56, 112))
    bottle = shapes(FACE, lambda d, s: d.polygon([(206 * s, 118 * s), (206 * s, 54 * s), (214 * s, 38 * s), (214 * s, 14 * s),
                                                  (226 * s, 14 * s), (226 * s, 38 * s), (234 * s, 54 * s), (234 * s, 118 * s)], fill=255))
    label = rect_mask(FACE, 206, 70, 234, 100) & bottle
    words = text_mask(FACE, [item('SUDZ LIGHT', 'block', 34, 96, 34, 180)])
    tag = text_mask(FACE, [item('WHASSUP WITH YOUR LIVER.', 'sans', 14, 96, 74, 180)])
    small = text_mask(FACE, [item('ICE COLD. KIND OF.', 'sans', 12, 96, 102, 120)])
    return _over(rgb, [(bottle, (150, 104, 40)), (label, (236, 232, 220)), (words, (246, 242, 232)),
                       (tag, (240, 210, 90)), (small, (200, 214, 232))])


FACES = [('seaborne', seaborne), ('cash_hustle', cash_hustle), ('own_it_never', own_it_never),
         ('choke_a_cola', choke_a_cola), ('coughin_nails', coughin_nails), ('fleece_bank', fleece_bank),
         ('mama_pearls', mama_pearls), ('sudz_light', sudz_light)]
# where the countdown's three digits go on the Seaborne face, in face px: the white panel
COUNTDOWN_PANEL = [30, 78, 80, 28]


def digits():
    row = np.tile(np.array([236.0, 232, 222]), (128, 512, 1))
    for k in range(10):
        m = text_mask(DIGIT, [item(str(k), 'block', 48, DIGIT[0] / 2, DIGIT[1] / 2)])
        cell = row[0:DIGIT[1], k * DIGIT[0]:(k + 1) * DIGIT[0]]
        cell[m] = (30, 28, 34)
    return row


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else OUT
    sheet = np.zeros((H, W, 3))
    index = {'atlas': 'billboard_atlas.png', 'face_px': list(FACE), 'faces': [],
             'digits': {'origin': [0, 512], 'size': list(DIGIT)}, 'countdown_panel': COUNTDOWN_PANEL}
    for i, (name, fn) in enumerate(FACES):
        x, y = (i % 2) * FACE[0], (i // 2) * FACE[1]
        sheet[y:y + FACE[1], x:x + FACE[0]] = fn()
        index['faces'].append({'name': name, 'px': [x, y, FACE[0], FACE[1]]})
    sheet[512:640] = digits()
    # the Carver Trust Building's rooftop sign: a lit strip under the digits (lit at night like a face)
    sign = np.tile(np.array([26.0, 30, 44]), (64, 512, 1))
    words = text_mask((512, 64), [item('CARVER TRUST', 'serif', 48, 256, 32, 470)])
    sign[words] = (240, 206, 120)
    sheet[576:640] = sign
    index['signs'] = {'carver_trust': [0, 576, 512, 64]}
    os.makedirs(out, exist_ok=True)
    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, 'billboard_atlas.png'))
    dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures', 'billboard_index.json')
    with open(dst, 'w') as f:
        json.dump(index, f, indent=1, sort_keys=True)
    print('wrote', os.path.join(out, 'billboard_atlas.png'))


if __name__ == '__main__':
    main()
