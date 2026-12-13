"""furn_counter_a round 2: textures for the kitchen counter (R6: the review judges the material).

Round 2 answers the lead's quality review of round 1: the paint read as mottled grey cloud (the default
bake's soft grime), the fronts as flat slabs, the laminate fleck as dashes and the sink as blue plastic.
Every texture is now baked with print_bake's 'interior' preset (almost no cloud grime: dirt is painted
here as flat blotches where hands and water go), and the paint carries a painted elevation of the whole
front, so panel lines, hinges, pull shadows and grime sit exactly where the geometry puts them.

Three textures, all at or under 128 px/m (texel.py cap), flat values only (R4):
  furn_counter_a_paint.png     256 x 256 (2 m x 2 m). Slot 'paint'. Rows 0..112: the front elevation of
                               the run (furn_counter_a_layout.elev_px: 116 px/m across, 128 px/m down):
                               cream enamel fronts with a lit top edge and a shaded bottom edge, the
                               recessed panel's shadow line (top) and catch light (bottom), the face frame
                               a step darker with a 1 px shadow under and beside each front, black kick
                               board with scuffs, antique brass hinge leaves on the hinge stile and frame,
                               a contact shadow and a hand-grime blotch round every pull, flat water stains under the
                               sink, crisp chips to grey undercoat and wood at the edges hands and feet hit.
                               Rows 112..256: plain enamel tile for every other paint face (ends, sides
                               of fronts, frame returns), a few chips.
  furn_counter_a_laminate.png  256 x 128 (2 m x 1 m). Slot 'laminate'. Almond boomerang laminate: small
                               V-shaped flecks in three close tones on a flat ground, a pot-burn ring,
                               knife scratches, a worn patch in front of the sink. The build lays u along
                               the run and v from the front edge back across the deck and up the splash.
  furn_counter_a_metal.png     128 x 128 (1 m x 1 m). Slot 'metal'. Bands (v in metres, from the bottom):
                               0.656..1.0   sink bowl bottom: basket strainer at (0.25, 0.828), mineral ring
                               0.484..0.656 bowl walls: darker brushed steel, a water line near the bottom
                               0.453..0.484 the rolled lip: bright highlight
                               0.297..0.453 rim: warm brushed stainless
                               0.172..0.297 chrome (faucet): bright with a dark reflection stripe
                               0.078..0.172 polished brass (pulls): a bright stripe down the middle
                               0.039..0.078 ribbed aluminium edge band (the worktop's 38 mm front edge)
                               0..0.039     plain aluminium (backsplash cap)

Run with any Python that has numpy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_counter_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes to game/assets/textures/props/, merges
their entries into props/baked.json and props_src/texel.json, writes furn_counter_a_tex.json (layout for
the build script) and prints the verdicts.
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import furn_counter_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX_PER_M = 128
PRESET = 'interior'

NAME = 'furn_counter_' + L.VARIANT
PAINT = NAME + '_paint.png'   # the short run (COUNTER_VARIANT=b) paints its own elevation, shares the rest
LAMINATE = 'furn_counter_a_laminate.png'
METAL = 'furn_counter_a_metal.png'

# metal bands, v in metres from the bottom (the build reads these from furn_counter_a_tex.json)
METAL_BANDS = {'bottom_v': [0.656, 1.0], 'wall_v': [0.484, 0.656], 'lip_v': [0.453, 0.484],
               'rim_v': [0.297, 0.453], 'chrome_v': [0.172, 0.297], 'brass_v': [0.078, 0.172],
               'edge_v': [0.039, 0.078], 'cap_v': [0.0, 0.039], 'drain_at': [0.25, 0.828]}

CREAM = (229, 221, 197)


def rgb(*c):
    return np.array(c, np.uint8)


def shade(c, k):
    return np.clip(np.array(c, float) * k, 0, 255).astype(np.uint8)


def chip(img, rng, cy, cx, big=False, rows=None):
    """A crisp paint chip: a 2 to 4 texel cluster of grey undercoat, bare wood in the bigger ones."""
    h, w = img.shape[:2]
    r0, r1 = rows if rows else (0, h)
    cells = [(0, 0), (0, 1)] + [tuple(rng.integers(-1, 2, 2)) for _ in range(rng.integers(0, 3 if big else 2))]
    for dy, dx in cells:
        y = int(np.clip(cy + dy, r0, r1 - 1))
        img[y, (cx + dx) % w] = rgb(178, 173, 160)
    if big:
        img[int(np.clip(cy, r0, r1 - 1)), cx % w] = rgb(132, 102, 70)


def blotch(img, rng, y0, y1, x0, x1, k):
    """Flat grime: a union of a few offset rectangles, darkened by k, crisp edges (R4)."""
    h, w = img.shape[:2]
    for _ in range(3):
        dy0, dy1 = rng.integers(0, 2, 2)
        dx0, dx1 = rng.integers(0, 2, 2)
        ya, yb = int(max(0, y0 + dy0)), int(min(h, y1 - dy1))
        xa, xb = int(max(0, x0 + dx0)), int(min(w, x1 - dx1))
        if ya < yb and xa < xb:
            region = img[ya:yb, xa:xb].astype(float)
            img[ya:yb, xa:xb] = np.clip(region * k, 0, 255).astype(np.uint8)


def px_rect(x0, x1, z0, z1):
    """Elevation rectangle in texels: (row0, row1, col0, col1), rounded to the texel grid."""
    c0, r1 = L.elev_px(x0, z0)
    c1, r0 = L.elev_px(x1, z1)
    return int(round(r0)), int(round(r1)), int(round(c0)), int(round(c1))


def paint(rng):
    n = L.PAINT_PX
    img = np.zeros((n, n, 3), np.uint8)
    cream = rgb(*CREAM)
    img[:] = cream
    E = L.ELEV_ROWS
    # ---- elevation: face frame a step darker (it sits 16 mm behind the fronts, in their shade)
    img[:E] = shade(CREAM, 0.80)
    rk0, rk1, _, _ = px_rect(-L.L_TOP, L.L_TOP, 0.0, L.Z_KICK)
    img[rk0:E] = rgb(62, 58, 54)                       # black-painted kick board
    for _ in range(9):                                 # scuffs from shoes: lighter grey dashes
        y = rng.integers(rk0 + 2, E - 1)
        x = rng.integers(0, n - 6)
        img[y, x:x + rng.integers(3, 7)] = rgb(96, 90, 82)
    for _ in range(5):
        chip(img, rng, rng.integers(rk0 + 1, E - 1), rng.integers(0, n), rows=(rk0, E))
    img[rk0] = rgb(44, 41, 38)                         # the shadow line under the bottom rail
    fronts = L.openings()
    for o in fronts:
        r0, r1, c0, c1 = px_rect(*L.front_rect(o))
        # reveal: 1 texel shadow on the frame beside and under the front (it stands 16 mm proud)
        img[r1:r1 + 1, c0:c1 + 1] = shade(CREAM, 0.52)
        img[r0:r1 + 1, c1:c1 + 1] = shade(CREAM, 0.62)
        img[r0:r1, c0 - 1:c0] = shade(CREAM, 0.68)
        img[r0:r1, c0:c1] = cream
        img[r0, c0:c1] = shade(CREAM, 1.04)            # lit top edge
        img[r1 - 1, c0:c1] = shade(CREAM, 0.86)        # bottom edge in shade
        # recessed panel: shadow along the top slope, catch light along the bottom, sides a half step
        p0, p1, q0, q1 = px_rect(*L.panel_rect(o))
        img[p0, q0:q1] = shade(CREAM, 0.70)
        img[p0 + 1, q0 + 1:q1 - 1] = shade(CREAM, 0.90)
        img[p1 - 1, q0:q1] = shade(CREAM, 1.06)
        img[p0:p1, q0] = shade(CREAM, 0.80)
        img[p0 + 1:p1 - 1, q1 - 1] = shade(CREAM, 0.95)
    # chips where hands and feet hit: the bottom edge of the doors, the pull-side edge, drawer corners
    for o in fronts:
        r0, r1, c0, c1 = px_rect(*L.front_rect(o))
        for _ in range(4 if o[4] == 'door' else 2):
            chip(img, rng, r1 - 1 - rng.integers(0, 2), rng.integers(c0, c1 - 1), big=rng.random() < 0.5)
        if o[5] in ('l', 'r'):
            ce = c1 - 1 if o[5] == 'r' else c0
            for _ in range(3):
                chip(img, rng, rng.integers(r0 + 3, r1 - 3), ce - (1 if o[5] == 'r' else 0), big=rng.random() < 0.4)
        chip(img, rng, r0, c0 if rng.random() < 0.5 else c1 - 2, big=True)
    # hinges: an antique brass leaf on the door's hinge stile and one on the frame beside it, with a dark
    # knuckle line on the edge and a 1 texel shadow under each leaf
    brass, brass_dk, knuckle = rgb(150, 118, 66), rgb(112, 86, 46), rgb(58, 46, 32)
    for o in fronts:
        for xe, side, zc in L.hinges_at(o):
            rr0, rr1, _, _ = px_rect(0, 0, zc - L.HINGE_H / 2, zc + L.HINGE_H / 2)
            ce = int(round(L.elev_px(xe, 0)[0]))
            if side < 0:     # hinge on the left edge: door leaf to the right of it, frame leaf to the left
                door_cols, frame_cols, kcol = (ce, ce + 3), (ce - 3, ce), ce
            else:
                door_cols, frame_cols, kcol = (ce - 3, ce), (ce, ce + 3), ce - 1
            for a, b in (door_cols, frame_cols):
                img[rr0:rr1, a:b] = brass
                img[rr0 + 1:rr1 - 1:3, (a + b) // 2] = brass_dk   # screw heads
                img[rr1, a:b] = shade(CREAM, 0.6)
            img[rr0:rr1, kcol] = knuckle
    # pulls: a hand-grime blotch round the grab, then the contact shadow under the bar and posts
    for o in fronts:
        p = L.pull_at(o)
        if p is None:
            continue
        cx, cz, vertical, _seat = p
        hc = L.PULL_C / 2 + L.PULL_H
        if vertical:
            rr0, rr1, cc0, cc1 = px_rect(cx - L.PULL_H, cx + L.PULL_H, cz - hc, cz + hc)
        else:
            rr0, rr1, cc0, cc1 = px_rect(cx - hc, cx + hc, cz - L.PULL_H, cz + L.PULL_H)
        # hand grime: faint, only round the grab (a strong box read as a backing plate at 1 m, round 2 check)
        if vertical:
            blotch(img, rng, rr0 + 2, rr1 - 1, cc0 - 2, cc1 + 3, 0.975)
        else:
            blotch(img, rng, rr0 - 1, rr1 + 3, cc0 + 3, cc1 - 2, 0.975)
        cc1 = max(cc1, cc0 + 1)
        rr1 = max(rr1, rr0 + 1)
        if vertical:   # shadow: one texel beside and under the bar, where the 22 mm standoff throws it
            img[rr0 + 1:rr1 + 1, cc1:cc1 + 1] = shade(CREAM, 0.72)
            img[rr1:rr1 + 1, cc0:cc1 + 1] = shade(CREAM, 0.72)
            posts = ((rr0, cc0), (rr1 - 1, cc0))
        else:
            img[rr1:rr1 + 1, cc0 + 1:cc1 + 1] = shade(CREAM, 0.72)
            posts = ((rr0, cc0), (rr0, cc1 - 1))
        for yy, xx in posts:
            img[yy, xx] = shade(CREAM, 0.50)                             # post footprints
    # water: a faint flat stain along the false front's foot, under the sink's front edge, where drips land
    # (ticks, dotted rows and a darker box all read as marks at 1 m: round 2 checks)
    for o in fronts:
        if o[4] == 'false':
            r0, r1, c0, c1 = px_rect(*L.front_rect(o))
            blotch(img, rng, r1 - 4, r1 - 1, (c0 + c1) // 2 - 16, (c0 + c1) // 2 + 18, 0.985)
    # ---- the plain enamel tile below: one colour, a few crisp chips (no grain lines, no cloud)
    for _ in range(10):
        chip(img, rng, rng.integers(E + 2, n - 2), rng.integers(0, n), big=rng.random() < 0.3, rows=(E + 1, n))
    return img


def laminate(rng):
    w, h = 256, 128
    img = np.zeros((h, w, 3), np.uint8)
    img[:] = rgb(216, 205, 182)
    # boomerang laminate: V flecks (two 2 to 3 texel arms) in three close tones, one per 7 x 7 cell with
    # jitter, four orientations; low contrast so it reads as a pattern at 1 m and as plain almond at 4 m
    tones = [rgb(201, 188, 163), rgb(226, 217, 197), rgb(196, 178, 140)]
    arms = [((0, 0), (1, 1), (2, 2), (1, 3), (0, 4)), ((0, 0), (1, 1), (2, 2), (3, 1), (4, 0)),
            ((2, 0), (1, 1), (0, 2), (1, 3), (2, 4)), ((0, 2), (1, 1), (2, 0), (3, 1), (4, 2))]
    for cy in range(0, h, 7):
        for cx in range(0, w, 7):
            if rng.random() < 0.18:
                continue
            c = tones[rng.integers(0, 3)]
            shape = arms[rng.integers(0, 4)]
            ln = rng.integers(3, 6)
            y0, x0 = cy + rng.integers(0, 3), cx + rng.integers(0, 3)
            for dy, dx in shape[:ln]:
                img[(y0 + dy) % h, (x0 + dx) % w] = c
    # knife scratches: short one-texel lines, a step darker, on the deck rows (v 0.05..0.55 m)
    for _ in range(8):
        y0, x0 = rng.integers(h - 70, h - 8), rng.integers(0, w)
        ln = rng.integers(5, 12)
        sl = rng.uniform(-0.4, 0.4)
        for i in range(ln):
            img[int(round(y0 + sl * i)) % h, (x0 + i) % w] = rgb(190, 177, 152)
    # pot-burn ring on the left cabinet's deck (u 0.28 m = x -0.79 m, v 0.30 m back from the edge)
    cy, cx = h - int(0.30 * PX_PER_M), int(0.28 * PX_PER_M)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(yy - cy, xx - cx)
    img[(d > 4.6) & (d < 6.4)] = rgb(150, 116, 82)
    img[(d > 5.2) & (d < 5.8) & ((xx + yy) % 3 == 0)] = rgb(122, 92, 64)
    # worn patch in front of the sink (u ~0.96 m; v 0.03..0.10 m from the edge): pattern rubbed flat
    x0, x1 = int(0.80 * PX_PER_M), int(1.12 * PX_PER_M)
    for x in range(x0, x1):
        top = h - int(0.10 * PX_PER_M) + rng.integers(0, 3)
        img[top:h - int(0.03 * PX_PER_M), x] = rgb(222, 212, 190)
    return img


def metal(rng):
    n = 128
    img = np.zeros((n, n, 3), np.uint8)

    def rows(band):
        return n - int(round(band[1] * PX_PER_M)), n - int(round(band[0] * PX_PER_M))

    def brushed(band, base, lo, hi, step=2):
        r0, r1 = rows(band)
        img[r0:r1] = base
        for r in range(r0, r1, step):
            x0 = rng.integers(0, n)
            for i in range(rng.integers(24, 80)):
                img[r, (x0 + i) % n] = hi if (r // step) % 2 else lo
    B = METAL_BANDS
    # bowl bottom: the darkest steel; a mineral ring a few texels inside where the bottom meets the walls
    brushed(B['bottom_v'], rgb(124, 120, 113), rgb(116, 112, 106), rgb(132, 128, 121), 3)
    r0, r1 = rows(B['bottom_v'])
    cy, cx = n - int(round(B['drain_at'][1] * PX_PER_M)), int(round(B['drain_at'][0] * PX_PER_M))
    ry, rx = 18, 28       # the bowl bottom's half size in texels (0.30 x 0.44 m, v at 0.95: the build)
    for y in range(r0, r1):
        for x in range(0, 64):
            e = max(abs(y - cy) / ry, abs(x - cx) / rx)
            if 0.84 < e < 0.92 and (x * 7 + y * 3) % 13:
                img[y, x] = rgb(156, 151, 140)
    # basket strainer: chrome flange, dark basket with a grid of holes, the post in the middle,
    # a brown stain round the flange
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.hypot(yy - cy, xx - cx)
    m = yy < r1
    img[m & (d < 8.6) & (d >= 7.2)] = rgb(138, 122, 98)
    img[m & (d < 7.2)] = rgb(208, 209, 206)
    img[m & (d < 5.6)] = rgb(86, 84, 80)
    img[m & (d < 5.0) & ((yy - cy) % 2 == 0) & ((xx - cx) % 2 == 0)] = rgb(52, 50, 48)
    img[m & (d < 1.6)] = rgb(176, 176, 172)
    # walls: darker brushed steel, the water line 2 to 3 cm above the bottom
    brushed(B['wall_v'], rgb(148, 144, 136), rgb(140, 136, 128), rgb(157, 153, 145))
    r0, r1 = rows(B['wall_v'])
    img[r1 - 4] = rgb(164, 160, 148)
    img[r1 - 4, 3::17] = rgb(148, 144, 136)
    for _ in range(8):
        y, x = rng.integers(r0 + 2, r1 - 6), rng.integers(0, n - 2)
        img[y:y + 2, x:x + 2] = rgb(166, 162, 152)
    # the rolled lip: the rim's bright edge
    r0, r1 = rows(B['lip_v'])
    img[r0:r1] = rgb(226, 224, 218)
    img[r1 - 1] = rgb(198, 196, 190)
    # rim: warm brushed stainless
    brushed(B['rim_v'], rgb(180, 176, 168), rgb(170, 166, 158), rgb(190, 186, 178))
    r0, r1 = rows(B['rim_v'])
    for _ in range(6):
        y, x = rng.integers(r0 + 1, r1 - 2), rng.integers(0, n - 2)
        img[y:y + 2, x:x + 2] = rgb(200, 198, 192)
    # chrome: bright with a dark reflection stripe through the middle
    r0, r1 = rows(B['chrome_v'])
    img[r0:r1] = rgb(212, 214, 216)
    img[r0] = rgb(232, 232, 232)
    mid = (r0 + r1) // 2
    img[mid - 2:mid + 2] = rgb(92, 94, 98)
    img[mid + 2:mid + 4] = rgb(160, 162, 166)
    for _ in range(4):
        y, x = rng.integers(r0 + 1, r1 - 1), rng.integers(0, n - 2)
        img[y, x:x + 2] = rgb(150, 152, 156)
    # polished brass: mid gold with a bright stripe and a dark foot
    r0, r1 = rows(B['brass_v'])
    img[r0:r1] = rgb(176, 140, 74)
    mid = (r0 + r1) // 2
    img[mid - 2:mid + 1] = rgb(218, 186, 112)
    img[r1 - 2:r1] = rgb(122, 94, 50)
    for _ in range(5):
        y, x = rng.integers(r0, r1), rng.integers(0, n - 2)
        img[y, x:x + 2] = rgb(140, 108, 58)
    # ribbed aluminium edge band (5 texels over the 38 mm edge): bright top lip, ribs, grime at the foot
    r0, r1 = rows(B['edge_v'])
    for i, c in enumerate([(214, 214, 210), (128, 128, 126), (190, 190, 186), (128, 128, 126), (168, 168, 164)]):
        img[r0 + i] = c
    img[r1 - 1] = rgb(150, 150, 146)   # the foot: one flat step darker (grime dashes read as specks)
    # plain aluminium cap
    r0, r1 = rows(B['cap_v'])
    img[r0:r1] = rgb(186, 186, 182)
    img[r0] = rgb(208, 208, 204)
    return img


def bake_one(name, arr):
    src = Image.fromarray(arr, 'RGB')
    src.save(os.path.join(SRC_DIR, name))
    p = print_bake.PRESETS[PRESET]
    baked, edges = print_bake.bake(src, p, 2, with_edges=True)
    baked = baked.resize(src.size, Image.NEAREST)
    edges = edges[::2, ::2]
    out = os.path.join(OUT_DIR, name)
    baked.save(out)
    style = style_check.check(name, src, baked, p, edges)
    cw, ch = texel.effective_px(np.array(Image.open(os.path.join(SRC_DIR, name)).convert('RGBA')))
    density = PX_PER_M * max(cw / src.width, ch / src.height)
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    return {'preset': PRESET, 'md5': md5, 'style': style, 'texel_px_per_m': round(density, 1),
            'size_px': list(src.size)}


def merge_json(path, entries, sort):
    data = json.load(open(path)) if os.path.exists(path) else {}
    data.update(entries)
    with open(path, 'w') as f:
        json.dump(data, f, indent=1 if sort else 2, sort_keys=sort)
        if not sort:
            f.write('\n')


def main():
    rng = np.random.default_rng(1979)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {PAINT: bake_one(PAINT, paint(rng))}
    if L.VARIANT == 'a':
        res[LAMINATE] = bake_one(LAMINATE, laminate(rng))
        res[METAL] = bake_one(METAL, metal(rng))
    else:   # the long run's laminate and metal, as baked
        shared = json.load(open(os.path.join(HERE, 'furn_counter_a_tex.json')))
        for k, key in ((LAMINATE, 'laminate'), (METAL, 'metal')):
            v = shared['verdicts'][k]
            res[k] = {'preset': v['preset'], 'style': [] if v['style_check'] == 'pass' else v['style_check'],
                      'texel_px_per_m': v['texel_px_per_m'], 'size_px': shared[key]['size_px']}
    mine = {k: v for k, v in res.items() if 'md5' in v}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in mine.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX_PER_M) for k in mine}, False)
    layout = {
        'px_per_m': PX_PER_M,
        'paint': {'texture': PAINT, 'size_px': res[PAINT]['size_px'], 'tile_v': [0.0, (L.PAINT_PX - L.ELEV_ROWS) / PX_PER_M]},
        'laminate': {'texture': LAMINATE, 'size_px': res[LAMINATE]['size_px']},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px'], **METAL_BANDS},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, NAME + '_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
