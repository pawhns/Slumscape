"""furn_fridge_a round 2: textures for the top-freezer refrigerator (L-036: a read cue per surface, dirt
only where hands go, the 'interior' bake preset for fitted fixtures and appliances).

Two textures at 128 px/m (texel.py cap), flat values only (R4: no soft noise, no gradients, no ink), never
tinted (landlord appliance):
  furn_fridge_a_enamel.png  256 x 256 (2 x 2 m). Slot 'enamel'. Clean almond baked enamel. Each door's
                            face is its own elevation (furn_fridge_a_layout.py), and so are the cabinet's
                            ends; a clean tile for the door edges, cap, back, toe and hinge covers.
                            Doors: crisp chips to dark steel at the latch edge and along the bottom,
                            flat hand grime only round the handles. The pieces on the doors take their
                            colour from the elevation under them: the takeout menu's print (paper, red
                            header with a pizza disc, grey line blocks, a bold phone block), the four
                            magnets, the chrome nameplate with a plain script mark (no brand: the bible
                            names no appliance maker). So the LOD1 doors, which drop those pieces, show
                            them painted in the same place.
  furn_fridge_a_metal.png   128 x 128 (1 x 1 m). Slot 'metal'. Bands (v, metres):
                            0.875..1.0  door gasket: dark warm grey vinyl
                            0.75..0.875 chrome (the handles' face strip)
                            0.625..0.75 the handles' dark brown moulded plastic, a ridge line along it
                            0.5..0.625  grille plate behind the louvres: near black
                            0.375..0.5  louvre blades: mid grey, a lit row every four
                            0..0.375    the LOD1/LOD2 grille face with the five louvres painted, at the
                                        louvres' own heights (layout GRILLE_PAINT_UV0)

Run with any Python that has numpy, scipy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_fridge_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake 'interior') to
game/assets/textures/props/, merges their entries into props/baked.json and props_src/texel.json,
writes furn_fridge_a_tex.json (sizes and verdicts for the build script) and prints the verdicts.
"""
import hashlib
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import furn_fridge_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'

ENAMEL = 'furn_fridge_a_enamel.png'
METAL = 'furn_fridge_a_metal.png'

BASE = (222, 205, 168)       # almond
STEEL = (52, 50, 48)         # chip core
RUST = (128, 92, 62)         # chip rim
GRIME = (204, 186, 148)      # hand grime, flat
GRIME_D = (184, 164, 126)
PAPER = (236, 232, 220)
INK = (60, 58, 62)


def rgb(*c):
    return np.array(c, np.uint8)


class Sheet:
    """Paints in sheet metres (u right, v up), so every island lands where the build's UVs put it."""

    def __init__(self, w, h, base):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 3), np.uint8)
        self.img[:] = rgb(*base)

    def px(self, u, v):
        return int(math.floor(u * PX)), self.h - 1 - int(math.floor(v * PX))

    def rect(self, u0, v0, u1, v1, col):
        """Fills the texels whose centres lie inside u0..u1, v0..v1."""
        c0, c1 = int(round(u0 * PX)), int(round(u1 * PX))
        r0, r1 = self.h - int(round(v1 * PX)), self.h - int(round(v0 * PX))
        self.img[max(0, r0):max(0, r1), max(0, c0):max(0, c1)] = rgb(*col)

    def dot(self, u, v, col, w=1, h=1):
        x, y = self.px(u, v)
        self.img[max(0, y - h + 1):y + 1, max(0, x):x + w] = rgb(*col)


def chip(s, u, v, big=False):
    """A crisp chip to dark steel: a 2 x 1 (or 2 x 2) core with a part rust rim (R4: clustered)."""
    s.dot(u - 1 / PX, v, RUST, 4 if big else 3, 1)
    s.dot(u, v - 1 / PX, STEEL, 2, 2 if big else 1)
    if big:
        s.dot(u + 2 / PX, v - 2 / PX, RUST, 1, 1)


def door_uv(door, x, z):
    """Sheet (u, v) of a point on a door's face."""
    u0, v0 = L.FRESH_UV0 if door == 'door_fresh' else L.FREEZER_UV0
    z0 = (L.FRESH if door == 'door_fresh' else L.FREEZER)[0]
    return u0 + x + L.HW, v0 + z - z0


def door_rect(s, door, x0, z0, x1, z1, col):
    u0, v0 = door_uv(door, x0, z0)
    u1, v1 = door_uv(door, x1, z1)
    s.rect(u0, v0, u1, v1, col)


def hand_grime(s, rng, door, za, zb):
    """Flat blotches where fingers go: behind the grip, round its end caps and on the latch edge
    beside it (pulling the door open). Nothing anywhere else."""
    x = L.HANDLE_X
    for _ in range(16):
        u, v = door_uv(door, x + rng.uniform(-0.028, 0.026), rng.uniform(za + 0.03, zb - 0.03))
        s.dot(u, v, GRIME_D if rng.random() < 0.3 else GRIME, 2, int(rng.integers(1, 3)))
    for z in (za, zb):        # a ring of thumb marks round each end cap
        for _ in range(4):
            a = rng.uniform(0, 2 * math.pi)
            u, v = door_uv(door, x + 0.026 * math.cos(a), z + 0.04 * math.sin(a))
            s.dot(u, v, GRIME, 2, 1)
    for _ in range(7):        # the latch edge, level with the grip
        u, v = door_uv(door, rng.uniform(-L.HW + 0.004, -L.HW + 0.03), rng.uniform(za, zb))
        s.dot(u, v, GRIME_D if rng.random() < 0.4 else GRIME, 2, int(rng.integers(1, 3)))


def enamel(rng):
    s = Sheet(*L.ENAMEL_PX, BASE)

    # clean tile (door edges, cap, back, toe, hinge covers): a few chips only
    tu0, tv0, tu1, tv1 = L.TILE
    for u, v in ((0.12, 0.2), (0.33, 0.71), (0.21, 1.33), (0.40, 1.62), (0.08, 1.86)):
        chip(s, tu0 + u, tv0 + v)

    # cabinet ends (y from the cabinet front, z from the floor): plain, chips low on the front edge where
    # feet and the mop hit, one up by the freezer
    su, sv = L.SIDE_UV0
    chip(s, su + 0.02, sv + 0.13, big=True)
    chip(s, su + 0.05, sv + 0.22)
    chip(s, su + 0.015, sv + 1.31)
    chip(s, su + 0.60, sv + 0.05)

    # ---- doors
    for door, (z0, z1) in (('door_fresh', L.FRESH), ('door_freezer', L.FREEZER)):
        za, zb = L.HANDLES['handle_fresh' if door == 'door_fresh' else 'handle_freezer']
        hand_grime(s, rng, door, za, zb)
        # chips along the latch edge, level with the handle and above it
        for z in np.linspace(z0 + 0.06, z1 - 0.06, 4 if door == 'door_fresh' else 2):
            u, v = door_uv(door, -L.HW + 0.006, z + rng.uniform(-0.03, 0.03))
            chip(s, u, v, big=rng.random() < 0.5)
        # chips along the bottom edge (kicks, the mop)
        for x in ((-0.31, -0.12, 0.05, 0.27) if door == 'door_fresh' else (-0.24, 0.18)):
            u, v = door_uv(door, x, z0 + 0.007)
            chip(s, u, v, big=door == 'door_fresh')
    # a short line of shoe scuffs at the very foot of the fresh-food door (flat, one value)
    for x in (-0.2, -0.05, 0.12, 0.22):
        u, v = door_uv('door_fresh', x, L.FRESH[0] + 0.02)
        s.dot(u, v, GRIME, 3, 1)

    # ---- the takeout menu (Big Nero's Pizza, bible 01_world: Parody brands), print painted flat
    x0, z0, x1, z1, _t = L.CARD
    D = 'door_fresh'
    door_rect(s, D, x0, z0, x1, z1, PAPER)
    door_rect(s, D, x0 + 0.008, z1 - 0.055, x1 - 0.008, z1 - 0.008, (178, 48, 40))     # red header
    u, v = door_uv(D, x0 + 0.03, z1 - 0.032)                                            # the pizza disc
    s.rect(u - 2 / PX, v - 2 / PX, u + 2 / PX, v + 2 / PX, (232, 196, 120))
    s.dot(u - 1 / PX, v, (178, 48, 40))
    door_rect(s, D, x0 + 0.07, z1 - 0.04, x1 - 0.02, z1 - 0.032, (240, 226, 206))       # the name, a bar
    for k in range(4):                                                                  # menu lines
        z = z1 - 0.078 - k * 0.019
        door_rect(s, D, x0 + 0.012, z - 1 / PX, x0 + 0.012 + (0.15 if k % 2 == 0 else 0.11), z, (150, 146, 138))
    door_rect(s, D, x0 + 0.012, z0 + 0.012, x0 + 0.13, z0 + 0.012 + 2 / PX, (60, 56, 58))  # phone, bold
    # the curled corner's shadow on the card's edge
    door_rect(s, D, x1 - L.CARD_CURL, z0, x1, z0 + 1 / PX, (206, 200, 188))

    # ---- magnets: their colour on the door under them, a lit top row and a darker foot row
    for name, door, mx0, mz0, mx1, mz1 in L.MAGNETS:
        c = L.MAG_COL[name]
        door_rect(s, door, mx0, mz0, mx1, mz1, c)
        door_rect(s, door, mx0, mz1 - 1 / PX, mx1, mz1, tuple(min(255, int(v * 1.18)) for v in c))
        door_rect(s, door, mx0, mz0, mx1, mz0 + 1 / PX, tuple(int(v * 0.7) for v in c))

    # ---- chrome nameplate with a plain script mark (no readable brand)
    bx0, bz0, bx1, bz1, _bt, _bi = L.BADGE
    F = 'door_freezer'
    door_rect(s, F, bx0, bz0, bx1, bz1, (124, 128, 136))                  # rim
    door_rect(s, F, bx0 + 1 / PX, bz0 + 1 / PX, bx1 - 1 / PX, bz1 - 1 / PX, (204, 208, 214))
    # a plain script mark in straight strokes on the texel grid (L-037): a tall capital stem with a hook,
    # a joined baseline with three short risers and one ascender; it says nothing
    u, v = door_uv(F, bx0 + 0.5 / PX, bz0 + 0.5 / PX)     # the centre of the plate's bottom-left texel

    def t(col, row):
        s.dot(u + col / PX, v + row / PX, INK)
    for row in (1, 2, 3):
        t(2, row)
    t(3, 3)
    for col in range(3, 13):
        t(col, 1)
    for col in (5, 8, 11):
        t(col, 2)
    t(9, 3)
    return s.img


def metal(rng):
    s = Sheet(*L.METAL_PX, (40, 38, 36))
    n = s.w
    img = s.img

    def rows(band):
        return n - int(round(band[1] * PX)), n - int(round(band[0] * PX))
    # gasket: dark warm grey vinyl, a few lighter scuffs
    r0, r1 = rows(L.GASKET_V)
    img[r0:r1] = rgb(74, 70, 64)
    for _ in range(6):
        y, x = rng.integers(r0, r1), rng.integers(0, n - 2)
        img[y, x:x + 2] = rgb(92, 88, 80)
    # chrome: cool light grey, a dark reflection row and a bright row in every six
    r0, r1 = rows(L.CHROME_V)
    img[r0:r1] = rgb(198, 204, 212)
    for r in range(r0, r1):
        k = (r - r0) % 6
        if k == 0:
            img[r] = rgb(236, 238, 242)
        elif k == 3:
            img[r] = rgb(116, 122, 132)
    # the handles' moulded plastic: dark brown, a ridge line every five rows, a worn spot or two
    r0, r1 = rows(L.PLASTIC_V)
    img[r0:r1] = rgb(76, 58, 44)
    img[r0 + 2:r1:5] = rgb(98, 76, 58)
    for _ in range(5):
        y, x = rng.integers(r0, r1 - 1), rng.integers(0, n - 3)
        img[y:y + 2, x:x + 3] = rgb(92, 72, 56)
    # grille plate: near black
    r0, r1 = rows(L.GRILLE_V)
    img[r0:r1] = rgb(28, 26, 24)
    # louvre blades: dark grey, a lit row every four
    r0, r1 = rows(L.LOUVRE_V)
    img[r0:r1] = rgb(100, 96, 90)
    img[r0:r1:4] = rgb(128, 122, 114)
    # LOD1/2 grille face: the plate with the five louvres painted at their own heights
    gu, gv = L.GRILLE_PAINT_UV0
    hw, _yb, gz0, _yf, gz1 = L.GRILLE
    s.rect(gu, gv, gu + 2 * hw, gv + gz1 - gz0, (28, 26, 24))
    for zt in L.LOUVRES:
        v = gv + zt - gz0
        s.rect(gu + hw - L.LOUVRE_HW, v - 0.011, gu + hw + L.LOUVRE_HW, v, (100, 96, 90))
        s.rect(gu + hw - L.LOUVRE_HW, v - 1 / PX, gu + hw + L.LOUVRE_HW, v, (128, 122, 114))
    return s.img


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
    density = PX * max(cw / src.width, ch / src.height)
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
    rng = np.random.default_rng(1986)
    os.makedirs(SRC_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    res = {ENAMEL: bake_one(ENAMEL, enamel(rng)), METAL: bake_one(METAL, metal(rng))}
    merge_json(os.path.join(OUT_DIR, 'baked.json'),
               {k: {'md5': v['md5'], 'preset': v['preset'], 'style': v['style']} for k, v in res.items()}, True)
    merge_json(os.path.join(SRC_DIR, 'texel.json'), {k: float(PX) for k in res}, False)
    layout = {
        'px_per_m': PX,
        'enamel': {'texture': ENAMEL, 'size_px': res[ENAMEL]['size_px']},
        'metal': {'texture': METAL, 'size_px': res[METAL]['size_px']},
        'verdicts': {k: {'preset': v['preset'], 'style_check': v['style'] or 'pass',
                         'texel_px_per_m': v['texel_px_per_m'],
                         'texel_ok': v['texel_px_per_m'] <= texel.MAX_PX_PER_M + 1} for k, v in res.items()},
    }
    with open(os.path.join(HERE, 'furn_fridge_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
