"""Authors procedural graffiti decal atlases (10_art_direction.md, Grime decal kit) for
Slumscape's walls: handstyle tags, throw-ups, stencils, scrawled messages, crossed-out rival
tags and stickers/slaps, drawn with a hand-coded vector stroke alphabet built from curves
(graffiti_letters.py, no font files). Every cell gets its own seed and its own text+style
combination, so no two pieces in the whole set repeat; the final self-check also hashes every
cell to prove no two are pixel-identical.

Words come from docs/bible/01_world.md (crew names, districts, places) plus invented tag names
and messages; nothing real. No em dashes, per CLAUDE.md's writing style rules.

Usage: python author_graffiti.py   (writes game/assets/textures/src/graffiti_atlas_NN.png and
                                     game/assets/textures/graffiti_index.json), then print_bake.py
"""
import os
import json
import hashlib

import numpy as np
from PIL import Image

from author_base import OUT
from graffiti_letters import layout_word, rasterize, rasterize_symbol, stroke_mask, quad, SYMBOLS
# Arrows promise somewhere to go, so random pieces never draw one; an arrow is only ever placed
# on purpose, pointing at something real (10_art_direction.md, Graffiti).
DECOR = [k for k in SYMBOLS if k != 'arrow']

CELL = 128
PAD = 8
GRID = 4
ATLASES = 16  # 16 atlases x 16 cells = 256 unique pieces
BG = (128.0, 128.0, 128.0)  # exactly neutral grey (zero saturation); alpha 0 everywhere it's not
                            # painted, so it's invisible in game but still inside style_check's
                            # value range, and it leaves the saturation budget for vivid paint

YY, XX = np.mgrid[0:CELL, 0:CELL].astype(float)

# ---- world word lists (invented, from docs/bible/01_world.md: crews, districts, places) ----
CREW_TAGS = ['MB', 'VC', 'FF', 'QFP', 'DBS']  # Mercer Boys, Vosko Crew, Ferrante Family,
                                              # Quintero Fresh Produce, Duffy Bros. Salvage
TAG_NAMES = ['REKT', 'DOBBS', 'SNIP', 'MOTH', 'CHOMP', 'KILR', 'TAGG', 'RYZE', 'VANDL', 'GUTTR',
             'OXID', 'NERVE', 'FELIX', 'CROW', 'SKEW', 'DRIP', 'LOKI', 'HALO', 'FUZZ', 'SPIKE',
             'RASP', 'DICE', 'FADE', 'GLUE', 'VEX']
PLACES = ['MERCER', 'FLATS', 'DOCKS', 'PIER9', 'DORSEY', 'HARBOR', 'IRONSIDE']
MESSAGES = [
    'RIP LITTLE J', 'TINA WAS HERE', 'MERCER BOYS RUN THIS', 'VOSKO GO HOME', 'CALL 555 0142',
    'DOBBS LOVES RITA', 'NO SNITCH ST', 'FERRANTE WATCH YOUR BACK', 'ST BRENDANS LIVES',
    'LUCKYS GOT RATS', 'OKAFOR 2A SAYS HI', 'FREE TEDDY', 'DOCKS 4 LIFE', 'PRAY FOR PIER 9',
    'REKT WAS HERE', 'CALL 555 0199', 'MB OWNS MERCER', 'RYZE AND VEX 4EVER', 'DORSEY KINGS',
    'HALO SEES ALL',
]

# Real spray-paint colours (vivid, not muddy): a few neutrals plus a full hue spread.
SPRAY = [(225, 40, 40), (235, 140, 30), (230, 205, 35), (60, 170, 70), (35, 130, 210),
         (150, 75, 205), (230, 85, 160), (35, 190, 200), (235, 235, 230), (25, 25, 28),
         (205, 205, 210)]
THROW_COMBOS = [((205, 205, 210), (25, 25, 28)), ((235, 235, 230), (25, 25, 28)),
                 ((235, 235, 230), (190, 30, 30)), ((25, 25, 28), (235, 235, 230)),
                 ((230, 205, 35), (25, 25, 28)), ((60, 170, 70), (235, 235, 230))]
BRIDGE_LETTERS = set('OABDPRQ089')

STYLES = (['handstyle'] * 72 + ['throwup'] * 40 + ['stencil'] * 32 + ['message'] * 48 +
          ['crossout'] * 24 + ['sticker'] * 40)
assert len(STYLES) == ATLASES * GRID * GRID
GROUND_ONLY = {'handstyle': True, 'message': True, 'crossout': True, 'throwup': False,
               'stencil': False, 'sticker': False}


def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def vivid_color(rng, min_gap=75):
    """A real spray colour, pushed away from BG's luminance if a jitter landed it too close
    (the bake only inks a real value step, so a colour too close to BG leaves nothing to ink)."""
    c = np.clip(np.array(SPRAY[rng.integers(len(SPRAY))], float) + rng.integers(-10, 11, 3), 10, 245)
    bg_lum, lum = _lum(BG), _lum(c)
    if abs(lum - bg_lum) < min_gap:
        c = np.clip(c + (-1 if lum >= bg_lum else 1) * (min_gap - abs(lum - bg_lum) + 10), 10, 245)
    return tuple(c)


def pick_text(rng, style, used):
    """A style+text combo not already used anywhere in the set; retries with a numbered
    suffix if the pool runs dry so uniqueness always holds."""
    pools = {
        'handstyle': TAG_NAMES + CREW_TAGS, 'throwup': CREW_TAGS + TAG_NAMES[:10],
        'stencil': TAG_NAMES + PLACES, 'message': MESSAGES, 'crossout': TAG_NAMES + CREW_TAGS,
        'sticker': TAG_NAMES,
    }[style]
    for _ in range(50):
        text = pools[rng.integers(len(pools))]
        key = (style, text)
        if key not in used:
            used.add(key)
            return text
    n = 0  # pool exhausted (shouldn't happen at this set size): make it unique with a number
    while (style, f'{text}{n}') in used:
        n += 1
    text = f'{text}{n}'
    used.add((style, text))
    return text


def random_box(rng, avail, min_frac=0.45, max_frac=1.0):
    """A random-width, randomly-placed box inside the padded cell: the main lever for 'some
    pieces fill the cell, some are small' without every style needing its own size logic."""
    w = avail * rng.uniform(min_frac, max_frac)
    x0 = PAD + rng.uniform(0, avail - w)
    return x0, w


def paint_combo(mask_bg_color, shape_layers):
    """Composites (mask, colour, alpha) layers back to front onto a fresh BG canvas."""
    rgb = np.tile(np.array(BG), (CELL, CELL, 1))
    a = np.zeros((CELL, CELL))
    for mask, colour, alpha in shape_layers:
        rgb[mask] = colour
        a[mask] = alpha
    return rgb, a


def handstyle_cell(rng, text):
    avail = CELL - 2 * PAD
    x0, w = random_box(rng, avail, 0.55, 1.0)
    h = rng.uniform(CELL * 0.14, CELL * 0.3)
    y0 = rng.uniform(PAD, CELL - PAD - h)
    slant = rng.uniform(10, 30) * rng.choice([-1, 1])
    thickness = rng.uniform(2, 4)
    strokes, xmin, xmax, last = layout_word(text, x0, y0, w, h, rng, slant=slant,
                                             wave=rng.uniform(1.5, 4), overlap=rng.uniform(0.15, 0.35),
                                             jitter=rng.uniform(0.6, 1.6))
    mask = np.zeros((CELL, CELL), bool)
    rasterize(mask, YY, XX, strokes, thickness, rng, width_jitter=0.4, connect=True)
    # a long flick off the last letter and an underline swoosh: a tag reads as one pen motion
    flick_end = (last[0] + rng.uniform(10, 22), last[1] + rng.uniform(-6, 10))
    flick = quad(last, ((last[0] + flick_end[0]) / 2, last[1] - 6), flick_end, 8)
    rasterize(mask, YY, XX, [flick], thickness * 0.8, rng, width_jitter=0.3)
    if rng.random() < 0.6:
        underline = quad((xmin, y0 + h + 3), ((xmin + xmax) / 2, y0 + h + 8), (xmax, y0 + h + 4), 10)
        rasterize(mask, YY, XX, [underline], thickness * 0.9, rng, width_jitter=0.3)
    for _ in range(rng.integers(1, 3)):  # a drip or two where the can paused
        x = rng.uniform(xmin, xmax)
        length = rng.uniform(6, 16)
        mask |= stroke_mask(YY, XX, (x, y0 + h * 0.6), (x + rng.uniform(-2, 2), y0 + h * 0.6 + length), thickness * 0.6)
    if rng.random() < 0.2:
        rasterize_symbol(mask, YY, XX, rng.choice(DECOR), flick_end[0] + 6, flick_end[1], 7, thickness)
    ink = vivid_color(rng)
    rgb, a = paint_combo(BG, [(mask, ink, (0.9 if rng.random() > 0.3 else 0.4))])
    return rgb, a, 2.0 * (xmax - xmin) / CELL


def throwup_cell(rng, text):
    avail = CELL - 2 * PAD
    x0, w = random_box(rng, avail, 0.75, 1.0)
    h = rng.uniform(CELL * 0.35, CELL * 0.62)
    y0 = rng.uniform(PAD, CELL - PAD - h)
    thickness = rng.uniform(9, 14)
    strokes, xmin, xmax, _ = layout_word(text[:4], x0, y0, w, h, rng, slant=rng.uniform(-6, 6),
                                          overlap=rng.uniform(0.25, 0.4), jitter=0.6)
    fill_c, outline_c = THROW_COMBOS[rng.integers(len(THROW_COMBOS))]
    layers = []
    if rng.random() < 0.4:  # a second, thinner outer outline on some pieces
        outer2 = np.zeros((CELL, CELL), bool)
        rasterize(outer2, YY, XX, strokes, thickness + 11, rng)
        layers.append((outer2, tuple(np.array(outline_c) * 0.7), 0.85))
    outline = np.zeros((CELL, CELL), bool)
    rasterize(outline, YY, XX, strokes, thickness + 6, rng)
    fill = np.zeros((CELL, CELL), bool)
    rasterize(fill, YY, XX, strokes, thickness, rng, width_jitter=0.15)
    layers += [(outline, outline_c, 0.95), (fill, fill_c, 1.0)]
    rgb, a = paint_combo(BG, layers)
    # shine marks: a couple of small bright dashes near the top of the letters
    shine = np.zeros((CELL, CELL), bool)
    pts = [p for s in strokes for p in s]
    pts.sort(key=lambda p: p[1])
    for p in pts[:max(1, len(pts) // 12)][:3]:
        shine |= stroke_mask(YY, XX, (p[0] - 2, p[1] - 2), (p[0] + 1, p[1] + 1), 2.5)
    rgb[shine] = (240, 240, 235)
    a[shine] = 0.9
    return rgb, a, 2.0 * (xmax - xmin) / CELL


def stencil_cell(rng, text):
    avail = CELL - 2 * PAD
    use_icon = rng.random() < 0.25
    mask = np.zeros((CELL, CELL), bool)
    if use_icon:
        name = rng.choice(DECOR)
        r = rng.uniform(CELL * 0.2, CELL * 0.32)
        rasterize_symbol(mask, YY, XX, name, CELL / 2, CELL / 2, r, rng.uniform(5, 7))
        xmin, xmax = CELL / 2 - r, CELL / 2 + r
    else:
        word = text[:5]
        x0, w = random_box(rng, avail, 0.5, 0.95)
        h = rng.uniform(CELL * 0.22, CELL * 0.4)
        y0 = rng.uniform(PAD, CELL - PAD - h)
        thickness = rng.uniform(5, 7.5)
        cursor = x0
        slot = w / max(len(word), 1)
        xmin, xmax = x0 + w, x0
        for ch in word:
            strokes, a, b, _ = layout_word(ch, cursor, y0, slot * 0.92, h, rng, overlap=0.0, jitter=0.0)
            rasterize(mask, YY, XX, strokes, thickness)
            if ch.upper() in BRIDGE_LETTERS:  # the stencil bridges that hold a cut letter together
                for frac in (0.28, 0.72):
                    by = y0 + h * frac
                    mask[int(by - 1.5):int(by + 1.5), int(cursor):int(cursor + slot)] = False
            xmin, xmax = min(xmin, a), max(xmax, b)
            cursor += slot
    # overspray: a few speckle dots just outside the cut edges
    ys, xs = np.nonzero(mask)
    speck = np.zeros((CELL, CELL), bool)
    if len(xs):
        for _ in range(int(rng.integers(6, 16))):
            i = rng.integers(len(xs))
            dx, dy = rng.uniform(-6, 6, 2)
            speck |= stroke_mask(YY, XX, (xs[i] + dx, ys[i] + dy), (xs[i] + dx + 0.5, ys[i] + dy + 0.5), rng.uniform(1, 2))
    ink = vivid_color(rng)
    rgb, a = paint_combo(BG, [(mask, ink, 1.0), (speck & ~mask, ink, rng.uniform(0.3, 0.6))])
    return rgb, a, 2.0 * (xmax - xmin) / CELL


def message_cell(rng, text):
    avail = CELL - 2 * PAD
    words = text.split(' ')
    n_lines = 1 if len(words) <= 2 else (2 if len(words) <= 4 else 3)
    chunks = np.array_split(words, n_lines)
    lines = [' '.join(c) for c in chunks if len(c)]
    thickness = rng.uniform(1.5, 2.2)
    mask = np.zeros((CELL, CELL), bool)
    line_h = CELL * 0.12
    y = CELL / 2 - len(lines) * line_h / 2
    xmin, xmax = PAD + avail / 2, PAD + avail / 2
    for line in lines:
        x0, w = random_box(rng, avail, 0.6, 0.95)
        strokes, a, b, _ = layout_word(line, x0, y, w, line_h, rng, slant=rng.uniform(-6, 6),
                                        overlap=0.0, jitter=rng.uniform(0.2, 0.6))
        rasterize(mask, YY, XX, strokes, thickness, rng, width_jitter=0.2)
        xmin, xmax = min(xmin, a), max(xmax, b)
        y += line_h * 1.3
    ink = vivid_color(rng)
    rgb, a = paint_combo(BG, [(mask, ink, 0.85 if rng.random() > 0.3 else 0.4)])
    return rgb, a, 2.0 * (xmax - xmin) / CELL


def crossout_cell(rng, text):
    avail = CELL - 2 * PAD
    x0, w = random_box(rng, avail, 0.55, 0.9)
    h = rng.uniform(CELL * 0.16, CELL * 0.26)
    y0 = rng.uniform(PAD, CELL - PAD - h)
    thickness = rng.uniform(2, 3)
    strokes, xmin, xmax, _ = layout_word(text, x0, y0, w, h, rng, slant=rng.uniform(-15, 15),
                                          wave=2.0, overlap=0.2, jitter=1.2)
    mask = np.zeros((CELL, CELL), bool)
    rasterize(mask, YY, XX, strokes, thickness, rng, width_jitter=0.3, connect=True)
    tag_colour = vivid_color(rng)
    cross = np.zeros((CELL, CELL), bool)
    cross_th = rng.uniform(5, 7)
    for p0, p1 in [((PAD, PAD), (CELL - PAD, CELL - PAD)), ((PAD, CELL - PAD), (CELL - PAD, PAD))]:
        cross |= stroke_mask(YY, XX, p0, p1, cross_th)
    cross_colour = (220, 30, 30) if rng.random() < 0.6 else (25, 25, 28)
    rgb, a = paint_combo(BG, [(mask, tag_colour, 0.6), (cross, cross_colour, 0.95)])
    return rgb, a, 2.0 * (xmax - xmin) / CELL


def sticker_cell(rng, text):
    cy, cx, r = CELL / 2, CELL / 2, rng.uniform(CELL * 0.2, CELL * 0.32)
    rr = (YY - cy) ** 2 / r ** 2 + (XX - cx) ** 2 / (r * 1.3) ** 2
    label = rr < 1
    rim = label & (rr > 0.55)  # a visible band inside the edge, so the bake has something to ink
    letters = np.zeros((CELL, CELL), bool)
    tag = text[:3]
    if rng.random() < 0.3:
        name = rng.choice(DECOR)
        rasterize_symbol(letters, YY, XX, name, cx, cy, r * 0.55, rng.uniform(3, 4.5))
        xmin, xmax = cx - r * 0.55, cx + r * 0.55
    else:
        strokes, xmin, xmax, _ = layout_word(tag, cx - r * 0.7, cy - r * 0.35, r * 1.4, r * 0.7, rng,
                                              overlap=0.1, jitter=0.4)
        rasterize(letters, YY, XX, strokes, rng.uniform(3, 4.5), rng, width_jitter=0.2)
    label_colour, ink = vivid_color(rng), vivid_color(rng)
    fresh = rng.random() > 0.3
    rgb, a = paint_combo(BG, [(label, label_colour, 0.9 if fresh else 0.5),
                              (rim, tuple(np.array(label_colour) * 0.6), 0.9 if fresh else 0.5),
                              (letters, ink, 1.0 if fresh else 0.6)])
    return rgb, a, 2.0 * (xmax - xmin) / CELL


RENDERERS = {'handstyle': handstyle_cell, 'throwup': throwup_cell, 'stencil': stencil_cell,
             'message': message_cell, 'crossout': crossout_cell, 'sticker': sticker_cell}


def main():
    rng_order = np.random.default_rng(1)
    styles = list(STYLES)
    rng_order.shuffle(styles)
    used = set()
    index = {}
    all_hashes = set()

    for atlas_idx in range(ATLASES):
        sheet = np.zeros((CELL * GRID, CELL * GRID, 4))
        sheet[..., :3] = np.array(BG)
        cells = []
        for cell_idx in range(GRID * GRID):
            style = styles[atlas_idx * GRID * GRID + cell_idx]
            seed = 10_000 + atlas_idx * 1000 + cell_idx
            rng = np.random.default_rng(seed)
            text = pick_text(rng, style, used)
            rgb, a, width_m = RENDERERS[style](rng, text)
            r, c = divmod(cell_idx, GRID)
            sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, :3] = rgb
            sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, 3] = np.clip(a * 255, 0, 255)
            h = hashlib.md5(rgb.astype(np.uint8).tobytes() + np.clip(a * 255, 0, 255).astype(np.uint8).tobytes()).hexdigest()
            assert h not in all_hashes, f'duplicate cell pixels: atlas {atlas_idx} cell {cell_idx}'
            all_hashes.add(h)
            cells.append({'row': r, 'col': c, 'style': style, 'text': text,
                          'width_m': round(float(np.clip(width_m, 0.1, 2.0 - 2 * PAD / CELL * 2)), 2),
                          'ground_only': GROUND_ONLY[style]})
        name = f'graffiti_atlas_{atlas_idx:02d}.png'
        Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, name))
        index[name] = {'cells': cells}
        print(f'wrote {name}')

    with open(os.path.join(os.path.dirname(OUT), 'graffiti_index.json'), 'w') as f:
        json.dump(index, f, indent=1, sort_keys=True)
    print(f'{len(all_hashes)} unique pieces, {len(used)} unique style+text combos')


if __name__ == '__main__':
    main()
