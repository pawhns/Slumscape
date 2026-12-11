"""Source textures for the front dressing kit (assets/blender/dressing/front_dressing.py) and the
window coverings drawn in facade_window.gdshader. Same rules as author_base.py: flat painted
shapes, seeded, no noise standing in for detail.

window_coverings.png  256 x 256 RGBA, eight cells of 64 x 128 px, one covering each, drawn to fill
    a whole window (about 0.9 x 1.65 m of glass, so about 70 px/m). Alpha is how much of the glass a
    covering hides: slats and lace let some through. Paintable coverings (shade, curtain, sheet) are
    drawn light and neutral; the shader multiplies in the household's colour.
    0 roller shade   1 venetian blind   2 curtain fabric   3 lace
    4 bedsheet       5 foil             6 newspaper        7 cardboard
window_dress_kit.png  256 x 256 RGB atlas for the kit's pieces. Paintable parts (awnings, planter,
    grille, mailbox) are light neutral and take the piece's vertex colour; the rest is drawn in its
    own colours. Regions are listed in REGIONS; front_dressing.py maps its faces into them.

Usage: python author_dressing.py OUT_DIR   (then print_bake.py OUT_DIR BAKED_DIR --preset default)
"""
import os
import sys

import numpy as np
from PIL import Image

import pixel_font
from author_base import grid, jitter, _wrap_noise

CELL_W, CELL_H = 64, 128
COVERINGS = ['shade', 'blind', 'curtain', 'lace', 'sheet', 'foil', 'newspaper', 'cardboard']

# (x0, y0, x1, y1) in px of window_dress_kit.png; front_dressing.py reads these
REGIONS = {
    'awning_alu': (0, 0, 64, 64), 'awning_canvas': (64, 0, 128, 64),
    'planter_box': (128, 0, 192, 32), 'planter_plants': (128, 32, 192, 64),
    'plywood': (192, 0, 256, 64), 'steel': (0, 64, 32, 96), 'paint_flat': (0, 96, 32, 128),
    'fan_face': (32, 64, 96, 128), 'fan_body': (96, 64, 128, 96), 'dish_face': (128, 64, 192, 128),
    'dish_arm': (96, 96, 128, 128), 'flag': (192, 64, 256, 104), 'flag_pole': (192, 104, 256, 112),
    'numbers_0': (0, 128, 32, 160), 'numbers_1': (32, 128, 64, 160), 'numbers_2': (64, 128, 96, 160),
    'numbers_3': (96, 128, 128, 160), 'mailbox': (128, 128, 160, 160), 'buzzer': (160, 128, 192, 160),
    'sign_0': (0, 160, 64, 192), 'sign_1': (64, 160, 128, 192), 'sign_2': (128, 160, 192, 192),
    'sign_3': (192, 160, 256, 192), 'card_white': (192, 128, 224, 160), 'tape': (224, 128, 256, 160),
}


def save_rgba(out, name, rgba):
    Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(out, name))


def save_rgb(out, name, rgb):
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB').save(os.path.join(out, name))


def _cell(rng):
    yy, xx = np.mgrid[0:CELL_H, 0:CELL_W]
    return yy, xx


def shade(rng):
    """Roller shade: off-white vinyl, a faint vertical crease or two, a water stain, a hem bar and a
    pull ring along the bottom (the shader draws the hem where the shade stops)."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([214, 206, 184], float), (CELL_H, CELL_W, 1)) + jitter(rng, (CELL_H, CELL_W, 1), 4)
    for cx in (17, 44):
        rgb[:, cx] -= 8
    # a faint tide mark low on one side, where rain came in under the sash (subtle: every shade in
    # the city draws this same cell)
    stain = (_wrap_noise(rng, 128, 10)[:CELL_H, :CELL_W] > 0.74) & (yy > 70) & (xx > 34)
    rgb[stain] = rgb[stain] - 10
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    return np.concatenate([rgb, a], -1)


def blind(rng):
    """Venetian blind: 25 mm aluminium slats every 4 px with a 1 px gap of glass between them, two
    ladder cords, and one slat bent down where somebody looked out."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([206, 204, 196], float), (CELL_H, CELL_W, 1))
    rgb[(yy % 4) == 2] = (176, 174, 166)            # the slat's lower curve in shade
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    gap = (yy % 4) == 3
    a[gap] = 60.0
    rgb[gap] = (90, 92, 96)
    for cx in (12, 51):
        rgb[:, cx] = (226, 222, 210)
        a[:, cx] = 255.0
    bent = (yy // 4 == 19) & (xx > 26) & (xx < 38)
    rgb[bent] = (150, 148, 140)
    a[(yy // 4 == 18) & (xx > 26) & (xx < 38) & gap] = 20.0
    return np.concatenate([rgb, a], -1)


def curtain(rng):
    """Curtain fabric drawn neutral (the shader tints it with the household's colour): vertical
    folds as flat light and shade bands 6 px apart, a pleated header along the top."""
    yy, xx = _cell(rng)
    fold = (xx % 12)
    v = np.where(fold < 5, 220.0, np.where(fold < 9, 196.0, 176.0))
    rgb = np.repeat(v[..., None], 3, -1) + jitter(rng, (CELL_H, CELL_W, 1), 3)
    head = yy < 10
    rgb[head] = 206
    rgb[head & (xx % 6 == 0)] = 168
    rgb[yy == 10] = 150
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    return np.concatenate([rgb, a], -1)


def lace(rng):
    """Lace net curtain: white, a repeating flower and diamond mesh, a scalloped hem; holes let
    half the glass show through."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([232, 230, 222], float), (CELL_H, CELL_W, 1))
    a = np.full((CELL_H, CELL_W, 1), 150.0)
    mesh = ((xx + yy) % 4 == 0) | ((xx - yy) % 4 == 0)
    a[mesh] = 235.0
    lx, ly = xx % 16 - 8, yy % 16 - 8
    flower = (lx ** 2 + ly ** 2) < 12
    a[flower] = 250.0
    rgb[flower & ((lx ** 2 + ly ** 2) < 3)] = (210, 206, 196)
    hem = (yy > CELL_H - 6) & (((xx % 8) - 4) ** 2 + (yy - (CELL_H - 6)) ** 2 * 2 > 16)
    a[hem] = 0.0
    return np.concatenate([rgb, a], -1)


def sheet(rng):
    """A bedsheet or a beach towel hung over a rod: plain neutral fabric (the shader prints a stripe,
    plaid or plain pattern on it in the household's colour), hanging in folds from two clips that
    sag it in the middle and fade out toward the hem."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([214, 212, 206], float), (CELL_H, CELL_W, 1)) + jitter(rng, (CELL_H, CELL_W, 1), 3)
    # folds fall from the clips and open out: flat value bands, strongest near the top
    fold = np.cos((xx - 32) * np.pi / (10 + yy * 0.12)) * np.clip(1.0 - yy / 110.0, 0.15, 1.0)
    rgb -= (np.floor((fold[..., None] + 1.0) * 1.5) * 9)
    rgb[yy > CELL_H - 4] -= 22                                     # the hem
    sag = yy < (3 + 4 * np.sin(np.pi * xx / CELL_W))
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    a[sag] = 0.0
    rgb[(yy < 6) & ((xx < 4) | (xx > CELL_W - 5))] = (60, 60, 64)   # the clips
    a[(yy < 6) & ((xx < 4) | (xx > CELL_W - 5))] = 255.0
    return np.concatenate([rgb, a], -1)


def foil(rng):
    """Kitchen foil taped over the glass: crinkled facets in flat silver greys, duct tape along the
    edges. The tell of a grow room (06_activities.md, small grows); the shader leaks light round it."""
    yy, xx = _cell(rng)
    n = _wrap_noise(rng, 128, 16)[:CELL_H, :CELL_W]
    facet = np.floor(n * 6) / 6
    v = 120 + facet * 110
    rgb = np.repeat(v[..., None], 3, -1)
    rgb[..., 2] += 6
    tape = (xx < 5) | (xx > CELL_W - 6) | (yy < 5) | (yy > CELL_H - 6)
    rgb[tape] = (120, 122, 118)
    rgb[tape & ((xx + yy) % 7 == 0)] = (100, 102, 98)
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    return np.concatenate([rgb, a], -1)


def newspaper(rng):
    """Newspaper taped up in an empty unit: grey-white pages, columns of blocky print lines, one
    headline bar and a photo block, yellowed tape at the corners."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([200, 196, 182], float), (CELL_H, CELL_W, 1)) + jitter(rng, (CELL_H, CELL_W, 1), 3)
    page2 = yy > 66
    rgb[page2] = (190, 184, 166)
    cols = ((xx % 16) > 1) & ((xx % 16) < 14)
    lines = (yy % 3 == 0) & cols
    rgb[lines] = (130, 128, 122)
    rgb[(yy > 6) & (yy < 13) & (xx > 4) & (xx < 58)] = (52, 52, 54)           # headline
    rgb[(yy > 18) & (yy < 40) & (xx > 34) & (xx < 60)] = (92, 92, 96)          # photo
    rgb[(yy > 74) & (yy < 79) & (xx > 6) & (xx < 44)] = (60, 60, 62)
    rgb[(yy == 66)] = (150, 146, 132)
    for cy, cx in ((2, 2), (2, 58), (124, 2), (124, 58)):
        rgb[(abs(yy - cy) < 3) & (abs(xx - cx - 2) < 4)] = (206, 184, 120)
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    return np.concatenate([rgb, a], -1)


def cardboard(rng):
    """A flattened box taped over a broken lower pane: brown board, flap creases, packing tape,
    a black marker arrow from the box print."""
    yy, xx = _cell(rng)
    rgb = np.tile(np.array([150, 116, 78], float), (CELL_H, CELL_W, 1)) + jitter(rng, (CELL_H, CELL_W, 1), 4)
    rgb[(yy == 30) | (xx == 32)] = (122, 92, 60)
    rgb[(abs(xx - 32) < 4)] = (176, 150, 104)                                   # tape down the seam
    rgb[(yy > 70) & (yy < 74) & (xx > 10) & (xx < 26)] = (40, 34, 30)           # arrow print
    rgb[(yy > 64) & (yy < 80) & (xx > 8) & (xx < 12)] = (40, 34, 30)
    a = np.full((CELL_H, CELL_W, 1), 255.0)
    return np.concatenate([rgb, a], -1)


def coverings(rng):
    atlas = np.zeros((256, 256, 4), float)
    for k, fn in enumerate([shade, blind, curtain, lace, sheet, foil, newspaper, cardboard]):
        cx, cy = (k % 4) * CELL_W, (k // 4) * CELL_H
        atlas[cy:cy + CELL_H, cx:cx + CELL_W] = fn(np.random.default_rng(300 + k))
    return atlas


# ---- the kit's atlas -----------------------------------------------------------------------------

def _put(img, name, arr):
    x0, y0, x1, y1 = REGIONS[name]
    img[y0:y1, x0:x1] = arr


def _fill(name, rgb, rng, j=4):
    x0, y0, x1, y1 = REGIONS[name]
    return np.tile(np.array(rgb, float), (y1 - y0, x1 - x0, 1)) + jitter(rng, (y1 - y0, x1 - x0, 1), j)


def kit_atlas(rng):
    img = np.full((256, 256, 3), 128.0)   # unused texels mid grey (no pure black: style_check value range)
    # aluminium awning: light neutral (tinted), a white stripe every 8 px, ribs between
    r = _fill('awning_alu', (196, 196, 192), rng, 3)
    yy, xx = np.mgrid[0:64, 0:64]
    r[(xx % 16) < 6] = (232, 232, 228)
    r[(xx % 16) == 6] = (150, 150, 148)
    r[(yy % 16) == 0] = (170, 170, 166)
    _put(img, 'awning_alu', r)
    # canvas: wide bold stripes, tinted; a darker hem band at the bottom
    r = _fill('awning_canvas', (200, 200, 196), rng, 3)
    r[(xx % 20) < 10] = (236, 234, 226)
    r[yy > 56] = r[yy > 56] * 0.8
    _put(img, 'awning_canvas', r)
    # planter box: painted wood planks (tinted)
    r = _fill('planter_box', (200, 196, 186), rng, 4)
    py, px = np.mgrid[0:32, 0:64]
    r[(py % 8) == 7] = (150, 146, 138)
    r[(py % 8 == 3) & (px % 21 == 0)] = (110, 104, 98)
    _put(img, 'planter_box', r)
    # plants: ivy and geraniums, flat leaf blobs
    r = _fill('planter_plants', (62, 92, 46), rng, 6)
    n = _wrap_noise(rng, 64, 8)[:32]
    r[n > 0.6] = (84, 118, 56)
    r[n < 0.3] = (44, 66, 36)
    blossom = (_wrap_noise(rng, 64, 12)[:32] > 0.8)
    r[blossom] = (186, 52, 48)
    r[blossom & (_wrap_noise(rng, 64, 20)[:32] > 0.6)] = (214, 92, 84)
    _put(img, 'planter_plants', r)
    # plywood: a CDX sheet left out a few winters, bleached grey at the top, darker and stained
    # where rain runs off the sill; a stencilled warning and two rows of screws on the battens
    r = _fill('plywood', (168, 150, 120), rng, 5)
    r[(_wrap_noise(rng, 64, 4) > 0.55) & ((xx * 3 + yy) % 9 < 2)] = (146, 126, 94)
    r *= (1.0 - np.clip((yy - 30) / 34.0, 0, 1) * 0.22)[..., None]          # weathered toward the bottom
    drip = (_wrap_noise(rng, 64, 6) > 0.62) & (yy > 40)
    r[drip] = r[drip] * 0.82
    r[(yy % 32 == 0)] = (120, 102, 76)                                      # the sheet's ply edge
    for ry in (12, 50):                                                     # screw heads along the battens
        r[(abs(yy - ry) < 1) & (xx % 10 == 4)] = (78, 74, 70)
    small = np.zeros((32, 32, 3))                                           # drawn small, doubled: 20 cm letters
    pixel_font.draw_centered(small, 'NO', (0, 0, 32, 32), 8, (1, 1, 1), size=5)
    pixel_font.draw_centered(small, 'ENTRY', (0, 0, 32, 32), 17, (1, 1, 1), size=3)
    stencil = small.repeat(2, 0).repeat(2, 1)
    ink = (stencil[..., 0] > 0.5) & ((xx + yy * 3) % 11 != 0)               # sprayed, a few gaps
    r[ink] = (56, 54, 52)
    _put(img, 'plywood', r)
    # steel and flat paint (tinted)
    _put(img, 'steel', _fill('steel', (186, 186, 186), rng, 4))
    _put(img, 'paint_flat', _fill('paint_flat', (210, 210, 210), rng, 2))
    # box fan face: grey plastic frame, round guard with rings, dark blades behind
    r = _fill('fan_face', (176, 178, 176), rng, 3)
    fy, fx = np.mgrid[0:64, 0:64]
    d = np.hypot(fx - 31.5, fy - 31.5)
    r[d < 28] = (60, 62, 66)
    r[(d < 28) & ((np.round(d) % 4) == 0)] = (150, 152, 150)
    ang = np.arctan2(fy - 31.5, fx - 31.5)
    r[(d < 22) & (d > 5) & ((np.floor((ang + np.pi) / (2 * np.pi) * 5) % 1 == 0)
                             & (((ang + np.pi) * 5 / (2 * np.pi)) % 1 < 0.45))] = (96, 100, 108)
    r[d < 5] = (120, 122, 126)
    r[(fy > 56) & (abs(fx - 50) < 4)] = (40, 40, 40)                            # the knob
    _put(img, 'fan_face', r)
    _put(img, 'fan_body', _fill('fan_body', (170, 172, 170), rng, 3))
    # satellite dish: light grey reflector, a darker rim and a grey badge
    r = _fill('dish_face', (206, 206, 202), rng, 3)
    d = np.hypot(fx - 31.5, fy - 31.5)
    r[d > 28] = (170, 170, 166)
    r[(abs(fx - 31) < 6) & (abs(fy - 46) < 3)] = (90, 90, 96)
    _put(img, 'dish_face', r)
    _put(img, 'dish_arm', _fill('dish_arm', (150, 150, 148), rng, 3))
    # flag: 13 stripes and a blue canton with dot stars, 64 x 40 px (1.5 x 0.9 m house flag)
    x0, y0, x1, y1 = REGIONS['flag']
    r = np.zeros((y1 - y0, x1 - x0, 3))
    sy, sx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    stripe = (sy * 13 // (y1 - y0)) % 2 == 0
    r[stripe] = (168, 40, 46)
    r[~stripe] = (226, 222, 210)
    canton = (sx < 26) & (sy < 22)
    r[canton] = (44, 52, 96)
    r[canton & ((sx % 4) == 2) & ((sy % 4) == 2)] = (226, 222, 210)
    _put(img, 'flag', r)
    _put(img, 'flag_pole', _fill('flag_pole', (200, 198, 186), rng, 2))
    # house numbers: brass digits on a black plate, 3x5 font doubled (blocky, readable at 2 m)
    for k, num in enumerate(['127', '43', '1308', '9']):
        name = 'numbers_%d' % k
        x0, y0, x1, y1 = REGIONS[name]
        r = np.tile(np.array([34, 32, 30], float), (y1 - y0, x1 - x0, 1))
        small = np.zeros((16, 16, 3))
        pixel_font.draw_centered(small, num, (0, 0, 16, 16), 5, (196, 160, 82), size=3)
        big = small.repeat(2, 0).repeat(2, 1)
        mask = big.sum(-1) > 0
        r[mask] = big[mask]
        _put(img, name, r)
    # mailbox: black-painted steel (tinted), a lid line and a name slot
    r = _fill('mailbox', (200, 200, 200), rng, 3)
    my, mx = np.mgrid[0:32, 0:32]
    r[my == 7] = (120, 120, 120)
    r[(my > 14) & (my < 19) & (mx > 8) & (mx < 24)] = (226, 222, 208)
    _put(img, 'mailbox', r)
    # buzzer panel: brushed aluminium, a speaker grid and three buttons with name strips
    r = _fill('buzzer', (176, 176, 172), rng, 3)
    r[(my > 3) & (my < 12) & (mx > 8) & (mx < 24) & ((mx + my) % 2 == 0)] = (90, 90, 92)
    for k in range(3):
        y = 15 + k * 5
        r[(my >= y) & (my < y + 3) & (mx > 5) & (mx < 9)] = (40, 40, 42)
        r[(my >= y) & (my < y + 3) & (mx > 11) & (mx < 26)] = (226, 224, 214)
    _put(img, 'buzzer', r)
    # window signs, 0.5 x 0.25 m at 128 px/m: hardware-store card signs
    signs = [('FOR', 'RENT', (226, 134, 40), (24, 22, 20), 5),
             ('BEWARE', 'OF DOG', (214, 186, 54), (24, 22, 20), 5),
             ('NO', 'MENUS', (226, 222, 210), (160, 36, 36), 5),
             ('NO', 'SOLICITING', (226, 222, 210), (24, 22, 20), 3)]
    for k, (l1, l2, bg, fg, size) in enumerate(signs):
        name = 'sign_%d' % k
        x0, y0, x1, y1 = REGIONS[name]
        r = np.tile(np.array(bg, float), (y1 - y0, x1 - x0, 1))
        r[[0, -1], :] = fg
        r[:, [0, -1]] = fg
        h = pixel_font.text_height(size)
        top = (32 - (2 * h + 3)) // 2
        pixel_font.draw_centered(r, l1, (0, 0, 64, 32), top, fg, size=5 if len(l1) * 6 < 60 else 3)
        pixel_font.draw_centered(r, l2, (0, 0, 64, 32), top + h + 3, fg, size=size)
        _put(img, name, r)
    _put(img, 'card_white', _fill('card_white', (224, 220, 206), rng, 2))
    _put(img, 'tape', _fill('tape', (190, 176, 130), rng, 3))
    return img


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                            '..', '..', 'game', 'assets', 'textures', 'src')
    os.makedirs(out, exist_ok=True)
    save_rgba(out, 'window_coverings.png', coverings(np.random.default_rng(70)))
    save_rgb(out, 'window_dress_kit.png', kit_atlas(np.random.default_rng(71)))
    print('wrote window_coverings.png, window_dress_kit.png to', out)


if __name__ == '__main__':
    main()
