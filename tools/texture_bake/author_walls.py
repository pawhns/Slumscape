"""Style fix 6d (2026-12-20): the five wall textures the style audit found painted with soft clouds or
speckle, repainted in flat paint (R4, first-pass line 3, docs/modelling/style_audit.md step 4).

  brick_sooty       common brick under coal and traffic soot: soot laid brick by brick in two flat steps,
                    in runs down the wall and a few blotches, never a cloud
  cast_stone        buff cast-stone blocks, one flat tone each, a replaced block, flat spalls and pits
  siding_weathered  silver-grey clapboard in board lengths with butt joints, hard grain runs, rot along
                    some board bottoms; no white specks
  plywood_boarded   three CDX sheets across, two up, each its own tan, vertical grain runs, veneer
                    patches, a flat water stain along each sheet's foot, nail lines at the seams
  corrugated_metal  galvanized sheets, ribs in four flat steps, rust weeping from the screw lines in
                    two flat steps that keep the ribs

Every layout (brick bond, block size and joints, board height, sheet seams) matches the textures they
replace, so brick_normal and stone_normal still line up. 256 px = 4 m at 64 px/m, every one tiles.
They bake with print_bake's 'wall' preset (no grime cloud or grain): the street adds its own base and
eave grime and drips in world_surface.gdshader.

Usage: python author_walls.py   (writes the sources into game/assets/textures/src, bakes them into
game/assets/textures and merges their entries into baked.json)
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

from flat_paint import clusters, fill, grain, patches, wear_groups

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
SRC = os.path.join(ROOT, 'game', 'assets', 'textures', 'src')
BAKED = os.path.join(ROOT, 'game', 'assets', 'textures')
S = 256


def _grid():
    return np.mgrid[0:S, 0:S]


def _tone(ids, n):
    """A stable pick in 0..n-1 per id (brick, block, board), from the same hash the old textures used."""
    h = (np.sin(np.asarray(ids, float) * 12.9898) * 43758.5453) % 1.0
    return np.minimum((h * n).astype(int), n - 1)


# ---------------------------------------------------------------------------------------------------
def brick_sooty(rng):
    yy, xx = _grid()
    bw, bh = 13, 4                                  # author_base.brick: 0.20 x 0.065 m, running bond
    row = yy // bh
    offset = (row % 2) * (bw // 2)
    col = (xx + offset) // bw
    mortar = (yy % bh == 0) | ((xx + offset) % bw == 0)
    tones = np.array([(124, 66, 52), (114, 60, 48), (132, 72, 57), (70, 40, 34)], float)
    bid = row * 10007 + col
    pick = _tone(bid, 12)
    pick = np.where(pick == 0, 3, pick % 3)         # about one brick in twelve is a dark clinker
    rgb = tones[pick]
    rgb[mortar] = (120, 112, 100)

    # Soot level per brick (0 clean, 1, 2): set on the brick grid so every step follows the bond.
    rows, cols = S // bh, S // bw + 2
    level = np.zeros((rows, cols), int)
    for _ in range(9):                              # runs down from sills and copings, darkest at the top
        c0, r0 = int(rng.integers(0, cols)), int(rng.integers(0, rows))
        width, length = int(rng.integers(1, 3)), int(rng.integers(10, 30))
        for i in range(length):
            for c in range(c0, c0 + width):
                lv = 2 if i < length // 3 else 1
                level[(r0 + i) % rows, c % cols] = max(level[(r0 + i) % rows, c % cols], lv)
    for _ in range(4):                              # blotches where a flue or a vent breathed on it
        r, c = int(rng.integers(0, rows)), int(rng.integers(0, cols))
        for _ in range(int(rng.integers(10, 22))):
            level[r % rows, c % cols] = max(level[r % rows, c % cols], 1)
            if rng.random() < 0.5:
                c += int(rng.choice((-1, 1)))
            else:
                r += int(rng.choice((-1, 1)))
    brick_level = level[row % rows, col % cols]
    # the joint under and beside a sooted brick takes the soot with it
    shade = np.array([1.0, 0.8, 0.64])[brick_level]
    return rgb * shade[..., None]


# ---------------------------------------------------------------------------------------------------
def cast_stone(rng):
    yy, xx = _grid()
    bw, bh = 51, 26                                 # 0.8 x 0.4 m, five across, as before
    row = yy // bh
    offset = (row % 2) * 25
    joint = (yy % bh < 2) | ((xx + offset) % bw < 2)
    bid = row * 101 + (xx + offset) // bw
    tones = np.array([(182, 172, 150), (175, 165, 144), (189, 179, 157)], float)
    rgb = tones[_tone(bid, 3)]
    # one block replaced years later in a greyer cement mix, edge to edge
    ids = np.unique(bid)
    for b in rng.choice(ids, 2, replace=False):
        rgb[bid == b] = (166, 163, 152)
    # spalls: the face flaked to a paler layer, in small groups; pits one or two texels, darker
    wear_groups(rgb, rng, np.array((198, 190, 170), float), groups=10, per_group=(2, 3), spread=3, cells=(5, 10))
    clusters(rgb, rng, np.array((150, 141, 122), float), 24, cells=(2, 4))
    rgb[joint] = (118, 110, 96)
    return rgb


# ---------------------------------------------------------------------------------------------------
def siding_weathered(rng):
    yy, xx = _grid()
    board_h = 10                                    # author_base.clapboard: 15 cm boards
    board = yy // board_h
    ly = yy % board_h
    tones = np.array([(138, 134, 124), (130, 127, 118), (146, 142, 131)], float)
    rgb = np.zeros((S, S, 3))
    joints = np.zeros((S, S), bool)
    for b in range(S // board_h + 1):               # each course in board lengths, butt joints staggered
        x = int(rng.integers(0, 40))
        y0, y1 = b * board_h, min(S, (b + 1) * board_h)
        if y0 >= S:
            break
        start = x
        while start < x + S:
            ln = int(rng.integers(40, 96))
            seg = (np.arange(start, start + ln)) % S
            rgb[y0:y1, seg] = tones[int(rng.integers(0, 3))]
            joints[y0:y1 - 2, start % S] = True
            start += ln
    grained = rgb.copy()
    grain(grained, rng, np.array((120, 117, 108), float), 260, length=(8, 30))
    rgb = np.where((ly < board_h - 3)[..., None], grained, rgb)
    # rot along some board bottoms, the course just above the shadow, ragged one row up
    rot = np.array((98, 92, 82), float)
    for _ in range(14):
        b, x0, ln = int(rng.integers(0, S // board_h)), int(rng.integers(0, S)), int(rng.integers(8, 32))
        for i in range(ln):
            for r in range(board_h - 4 if rng.random() < 0.35 else board_h - 3, board_h - 2):
                rgb[(b * board_h + r) % S, (x0 + i) % S] = rot
    rgb[joints] = (84, 80, 70)
    rgb[ly >= board_h - 2] = (40, 38, 32)           # the hard shadow under each board's lap
    return rgb


# ---------------------------------------------------------------------------------------------------
def plywood_boarded(rng):
    yy, xx = _grid()
    sheet = (yy // 128) * 3 + (xx * 3) // 256      # three sheets across, two up, as before
    tones = [(164, 140, 104), (156, 138, 112), (148, 125, 93), (160, 136, 100), (152, 132, 104), (166, 144, 110)]
    rgb = np.zeros((S, S, 3))
    for k in range(6):
        t = np.array(tones[int(rng.integers(0, len(tones)))], float)
        layer = fill(S, t)
        grain(layer.transpose(1, 0, 2), rng, t - 14, 150, length=(10, 40))  # face veneer runs up the sheet
        patches(layer, rng, t + 10, 2, (4, 7), (2, 4))                       # football veneer repairs
        # rain wicked up from the sill: a flat darker foot with a stepped top edge
        foot = 128 - int(rng.integers(8, 16))
        x = 0
        while x < S:
            run = int(rng.integers(3, 9))
            top = foot - int(rng.integers(0, 4))
            layer[np.r_[top:128, 128 + top:256], x:x + run] = (t * 0.84).round()
            x += run
        rgb[sheet == k] = layer[sheet == k]
    seam = ((xx * 3) % 256 < 3) | (yy % 128 < 2)
    rgb[seam] = (78, 66, 52)
    nails = ((xx * 3) % 256 >= 3) & ((xx * 3) % 256 < 6) & (yy % 21 == 10)
    rgb[nails] = (60, 52, 46)
    return rgb


# ---------------------------------------------------------------------------------------------------
def corrugated_metal(rng):
    yy, xx = _grid()
    rib = np.array([18, 18, -4, -22], float)[xx % 4]  # crest two texels wide, shaded flank, valley: 64 ribs, 6.25 cm
    sheet = (yy // 128) * 4 + xx // 64              # 1 m sheets across, 2 m up
    tones = np.array([(148, 152, 150), (140, 145, 144), (156, 158, 154)], float)
    base = tones[_tone(sheet * 7 + 3, 3)]
    rust_lvl = np.zeros((S, S), int)
    # screw lines at the purlins (top, middle, bottom of each sheet), one screw every other crest
    screws = [(y, x) for y in (6, 64, 121, 134, 192, 249) for x in range(1, S, 8)]
    for i in rng.choice(len(screws), 26, replace=False):
        y, x = screws[i]
        ln = int(rng.integers(10, 44))
        x = x + 2                                   # the stain runs down the valley beside the screw
        for k in range(ln):
            for dx in (0, 1):
                rust_lvl[(y + k) % S, (x + dx) % S] = max(rust_lvl[(y + k) % S, (x + dx) % S], 2 if k < ln // 2 else 1)
    # rust along the laps, where water sits between the sheets: a flat band under the lap, ragged foot
    for y0 in (2, 130):
        for _ in range(4):
            x0, ln = int(rng.integers(0, S)), int(rng.integers(8, 24))
            for i in range(ln):
                for k in range(int(rng.integers(2, 5))):
                    rust_lvl[(y0 + k) % S, (x0 + i) % S] = 2 if k < 2 else 1
    rust = np.array([(0, 0, 0), (140, 104, 80), (122, 72, 44)], float)[rust_lvl]
    rgb = np.where((rust_lvl > 0)[..., None], rust + rib[..., None] * 0.6, base + rib[..., None])
    for y, x in screws:
        rgb[y, x] = (92, 94, 92)
    rgb[(yy % 128) < 2] = (70, 72, 70)              # sheet lap every 2 m
    rgb[(xx % 64 == 63) & ((yy % 128) >= 2)] = (96, 100, 98)  # side lap: the next sheet's edge rib
    return rgb


MAKERS = {'brick_sooty.png': (brick_sooty, 32), 'cast_stone.png': (cast_stone, 37),
          'siding_weathered.png': (siding_weathered, 35), 'plywood_boarded.png': (plywood_boarded, 36),
          'corrugated_metal.png': (corrugated_metal, 40)}


def write_sources(names=None):
    for name in names or MAKERS:
        fn, seed = MAKERS[name]
        rgb = np.clip(fn(np.random.default_rng(seed)), 0, 255).astype(np.uint8)
        Image.fromarray(rgb, 'RGB').save(os.path.join(SRC, name))


def bake_flat(names=None):
    """Bake each source alone with the 'wall' preset (print_bake over the whole folder would rebake every
    other texture) and merge its verdict into baked.json, as author_props.bake_flat does for props."""
    import print_bake
    import style_check
    p = print_bake.PRESETS['wall']
    path = os.path.join(BAKED, print_bake.MANIFEST)
    manifest = json.load(open(path))
    problems = {}
    for name in names or MAKERS:
        src = Image.open(os.path.join(SRC, name))
        baked, edges = print_bake.bake(src, p, 2, with_edges=True)
        baked = baked.resize(src.size, Image.NEAREST)
        out = os.path.join(BAKED, name)
        baked.save(out)
        style = style_check.check(name, src, baked, p, edges[::2, ::2])
        manifest[name] = {'md5': hashlib.md5(open(out, 'rb').read()).hexdigest(), 'preset': 'wall', 'style': style}
        if style:
            problems[name] = style
    with open(path, 'w') as f:
        json.dump(manifest, f, indent=1, sort_keys=True)
    return problems


if __name__ == '__main__':
    wanted = sys.argv[1:] or list(MAKERS)
    write_sources(wanted)
    bad = bake_flat(wanted)
    for name in wanted:
        a = np.asarray(Image.open(os.path.join(SRC, name)).convert('RGB'))
        import style_check
        print(f'{name}: {len(np.unique(a.reshape(-1, 3), axis=0))} colours, '
              f'{style_check.flat_share(Image.open(os.path.join(SRC, name))):.0%} flat')
    for name, q in bad.items():
        print(f'  OFF STYLE {name}: ' + '; '.join(q))
    if bad:
        sys.exit('Some wall textures are off style.')
