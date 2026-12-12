"""furn_stove_a round 2: textures for the gas range (L-036: a read cue per surface, dirt only where hands
and heat go, the 'interior' bake preset for fitted fixtures).

Two textures at 128 px/m (texel.py cap), flat values only (R4: no soft noise, no gradients, no ink):
  furn_stove_a_enamel.png  256 x 256 (2 x 2 m). Slot 'enamel', never tinted (landlord appliance). Clean
                           white porcelain gone faintly ivory. Each enamel face gets its own elevation
                           (furn_stove_a_layout.py): door, drawer, the body's ends, the cooktop deck and
                           the backguard's clock panel; a clean tile for edges, frame strips and backs.
                           Crisp chips to black steel only at edges feet and pots hit, grease only round
                           the burners, along the door's top edge and the cooktop's front.
                           Cooktop: a chrome drip pan round each burner, painted as a bowl (bright rolled
                           rim, darker wall with a reflection band, a highlight arc, a burnt ring).
                           Backguard: a chrome-bezelled clock and timer panel with a round dial and hands.
  furn_stove_a_metal.png   128 x 128 (1 x 1 m). Slot 'metal', never tinted. Bands (v, metres):
                           0.875..1.0  burner: top cell (black cap, silver port ring with dark ports),
                                       the head's side band
                           0.625..0.875 the oven window's glass: smoked, the inner door liner and its
                                        glass offset inside, two oven racks seen through, one faint
                                        glare (L-013)
                           0.5..0.625  manifold panel: brushed steel, chrome trim rows top and bottom,
                                        a printed dial ring round each knob (OFF tick, HI and LO blocks,
                                        the oven's temperature ticks), grease round the knobs
                           0.375..0.5  knobs: fluted black Bakelite, the face cell with a white pointer
                           0.25..0.375 chrome (handle, pull, cap, nose strip, bezel, knob skirts)
                           0..0.25     cast iron (grates)

Run with any Python that has numpy, scipy and Pillow (paths relative to this file):
    python3 assets/blender/furniture/furn_stove_a_tex.py
Writes the sources to game/assets/textures/props_src/, the bakes (print_bake 'interior') to
game/assets/textures/props/, merges their entries into props/baked.json and props_src/texel.json,
writes furn_stove_a_tex.json (sizes and verdicts for the build script) and prints the verdicts.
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
import furn_stove_a_layout as L  # noqa: E402
import print_bake  # noqa: E402
import style_check  # noqa: E402
import texel  # noqa: E402

SRC_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props_src')
OUT_DIR = os.path.join(ROOT, 'game', 'assets', 'textures', 'props')
PX = L.PX_PER_M
PRESET = 'interior'

ENAMEL = 'furn_stove_a_enamel.png'
METAL = 'furn_stove_a_metal.png'

BASE = (236, 233, 222)       # porcelain, faintly ivory
SEAM = (204, 200, 188)       # a joint between pressed panels
STEEL = (46, 46, 50)         # chip core
RUST = (124, 88, 60)         # chip rim
GREASE = (216, 204, 172)
GREASE_D = (186, 166, 124)
BURNT = (128, 102, 76)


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
        self.img[max(0, y - h + 1):y + 1, x:x + w] = rgb(*col)

    def disc(self, uc, vc, r0, r1, col, a0=None, a1=None):
        """Texels whose centre is r0 <= r < r1 metres from (uc, vc), optionally in the angle range a0..a1
        (degrees, 0 = +u, counter-clockwise)."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        u = (xx + 0.5) / PX
        v = (self.h - yy - 0.5) / PX
        d = np.hypot(u - uc, v - vc)
        m = (d >= r0) & (d < r1)
        if a0 is not None:
            a = (np.degrees(np.arctan2(v - vc, u - uc)) - a0) % 360
            m &= a <= (a1 - a0) % 360
        self.img[m] = rgb(*col)


def chip(s, u, v, big=False):
    """A crisp chip to black steel: a 2 x 2 core with a part rust rim (R4: clustered, not single pixels)."""
    s.dot(u - 1 / PX, v, RUST, 4 if big else 3, 1)
    s.dot(u, v - 1 / PX, STEEL, 2, 2 if big else 1)
    if big:
        s.dot(u + 2 / PX, v - 2 / PX, RUST, 1, 1)


def grease(s, rng, u0, v0, u1, v1, n, dark=0.25):
    """Flat grease blotches (2 x 1 and 2 x 2 texels) scattered in a box."""
    for _ in range(n):
        u, v = rng.uniform(u0, u1), rng.uniform(v0, v1)
        col = GREASE_D if rng.random() < dark else GREASE
        s.dot(u, v, col, 2, int(rng.integers(1, 3)))


# ---- enamel
def enamel(rng):
    s = Sheet(*L.ENAMEL_PX, BASE)

    # clean tile: edges, frame strips, kick, back, ends of the backguard. A few chips only.
    for u, v in ((0.18, 0.12), (0.71, 0.33), (0.42, 0.86), (0.88, 0.62), (0.27, 0.54)):
        chip(s, u, v)

    # ---- door face (x -0.365..0.365 from DOOR_UV0, z 0.265..0.765)
    du, dv = L.DOOR_UV0
    dw, dh = 2 * L.DOOR[0], L.DOOR[2] - L.DOOR[1]
    # grease along the top edge where hands open it, two short drips under it
    grease(s, rng, du + 0.08, dv + dh - 0.022, du + dw - 0.08, dv + dh - 0.006, 8, dark=0.0)
    for i in range(3):
        s.dot(du + 0.52, dv + dh - 0.03 - i / PX, GREASE)
    # the handle's standoffs throw a short shadow on the face
    hz = L.HANDLE[1] - L.DOOR[1]
    for x in (-L.HANDLE[0], L.HANDLE[0]):
        s.rect(du + x + L.DOOR[0] - 0.012, dv + hz - 0.02, du + x + L.DOOR[0] + 0.012, dv + hz - 0.012,
               (200, 196, 184))
    # a darker band under the window where the oven's heat yellows the enamel (flat, one step)
    gz0 = L.WIN_Z0 - L.DOOR[1]
    s.rect(du + L.DOOR[0] - L.WIN_HW, dv + gz0 - 0.012, du + L.DOOR[0] + L.WIN_HW, dv + gz0,
           (226, 220, 202))
    # chips at the bottom corners (feet) and one on the top edge by the handle
    chip(s, du + 0.03, dv + 0.02, big=True)
    chip(s, du + dw - 0.04, dv + 0.025)
    chip(s, du + 0.62, dv + dh - 0.012)

    # ---- drawer face (z 0.085..0.245)
    ru, rv = L.DRAWER_UV0
    rh = L.DRAWER[2] - L.DRAWER[1]
    for _ in range(9):   # scuffs from shoes along the bottom
        s.dot(ru + rng.uniform(0.05, dw - 0.05), rv + rng.uniform(0.008, 0.03), (196, 190, 176), 3, 1)
    pz = L.PULL[1] - L.DRAWER[1]
    s.rect(ru + L.DRAWER[0] - L.PULL[0], rv + pz - L.PULL[3] - 0.008, ru + L.DRAWER[0] + L.PULL[0],
           rv + pz - L.PULL[3], (206, 202, 190))                    # the lip pull's shadow
    chip(s, ru + 0.02, rv + 0.02, big=True)
    chip(s, ru + dw - 0.11, rv + rh - 0.015)

    # ---- the body's ends (y from Y_NOSE, z from the floor): plain enamel, one seam, two chips
    su, sv = L.SIDE_UV0

    def side_u(y):
        return su + (y - L.Y_NOSE)
    # seam where the cooktop's pressed top meets the body side, 25 mm under the deck
    s.rect(side_u(L.Y_FRAME + 0.004), sv + L.Z_BODY, side_u(L.Y_BACK), sv + L.Z_BODY + 1 / PX, SEAM)
    # the kick recess shows as a darker strip on the end's front edge low down
    chip(s, side_u(-0.27), sv + 0.10, big=True)
    chip(s, side_u(-0.27), sv + 0.84)

    # ---- cooktop deck (x from -HW, y from Y_NOSE)
    cu, cv = L.COOK_UV0

    def cook(x, y):
        return cu + x - L.COOK_XY0[0], cv + y - L.COOK_XY0[1]
    for bx, by in L.BURNERS:
        uc, vc = cook(bx, by)
        # grease ring on the enamel round the pan (flat blotches, more to the front)
        for _ in range(9):
            a = rng.uniform(0, 2 * math.pi)
            r = rng.uniform(L.PAN_R + 0.006, L.PAN_R + 0.03)
            s.dot(uc + r * math.cos(a), vc + r * math.sin(a) * (1.25 if math.sin(a) < 0 else 0.8),
                  GREASE_D if rng.random() < 0.3 else GREASE, 2, 1)
        R = L.PAN_R
        s.disc(uc, vc, R - 0.010, R, (226, 230, 236))                   # bright rolled rim
        s.disc(uc, vc, R - 0.002, R, (150, 156, 166))                   # where the rim meets the enamel
        s.disc(uc, vc, 0.0, R - 0.010, (170, 176, 186))                 # the bowl's wall
        s.disc(uc, vc, R - 0.032, R - 0.020, (116, 122, 134), 200, 340)  # reflection band, far side
        s.disc(uc, vc, R - 0.030, R - 0.020, (236, 238, 242), 30, 120)  # highlight arc, near the light
        s.disc(uc, vc, 0.040, 0.050, BURNT)                             # burnt ring round the burner
        s.disc(uc, vc, 0.0, 0.040, (62, 60, 58))                        # throat under the burner
    # a scorch and spatter by the front left burner, a boil-over run to the front edge
    uc, vc = cook(*L.BURNERS[0])
    s.rect(uc + 0.10, vc - 0.03, uc + 0.12, vc + 0.01, (190, 170, 132))
    for i in range(5):
        s.dot(uc + 0.02, vc - L.PAN_R - 0.01 - i / PX, GREASE, 2, 1)
    grease(s, rng, cu + 0.08, cv + 0.02, cu + 0.70, cv + 0.035, 6, dark=0.0)   # along the front edge

    # ---- backguard clock panel (x from -HW, arc length up from the deck)
    gu, gv = L.GUARD_UV0
    foot = L.GUARD[5][1] - L.GUARD[6][1]
    slope = math.hypot(L.GUARD[4][0] - L.GUARD[5][0], L.GUARD[4][1] - L.GUARD[5][1])
    mid_u = gu + L.HW
    mid_v = gv + foot + slope * 0.5
    s.rect(gu, gv + foot - 1 / PX, gu + 2 * L.HW, gv + foot, SEAM)    # the bend from the foot to the slope
    s.rect(gu, gv, gu + 2 * L.HW, gv + 1 / PX, GREASE)                  # grease line along the deck
    # chrome bezel panel 0.29 x 0.118 m
    s.rect(mid_u - 0.145, mid_v - 0.059, mid_u + 0.145, mid_v + 0.059, (150, 156, 166))
    s.rect(mid_u - 0.137, mid_v - 0.051, mid_u + 0.137, mid_v + 0.051, (206, 212, 220))
    s.rect(mid_u - 0.137, mid_v + 0.043, mid_u + 0.137, mid_v + 0.051, (232, 236, 240))
    INK = (36, 36, 40)
    # the clock: a round white dial in a dark rim, four hour blocks, two solid hands, a red hub
    ck = (mid_u - 0.055, mid_v)
    s.disc(*ck, 0.0, 0.049, INK)
    s.disc(*ck, 0.0, 0.041, (236, 232, 218))
    for a in (90, 0, 270, 180):
        s.dot(ck[0] + 0.031 * math.cos(math.radians(a)) - 0.5 / PX, ck[1] + 0.031 * math.sin(math.radians(a)), INK)
    for t in range(3):                                   # minute hand, straight up (three o'clock)
        s.dot(ck[0], ck[1] + (t + 1) / PX, INK)
    for t in range(2):                                   # hour hand, to the three
        s.dot(ck[0] + (t + 1) / PX, ck[1], INK)
    s.dot(ck[0], ck[1], (176, 64, 44))                  # the hub
    # the minute timer: a smaller dial with a red pointer
    tm = (mid_u + 0.07, mid_v)
    s.disc(*tm, 0.0, 0.040, INK)
    s.disc(*tm, 0.0, 0.032, (230, 226, 212))
    for t in range(3):
        s.dot(tm[0] + t * 0.0075, tm[1] + t * 0.0075, (176, 64, 44))
    s.dot(tm[0] - 0.5 / PX, tm[1] + 0.024, INK)
    # oven light rocker switches either side of the panel
    for k in (-1, 1):
        x = mid_u + k * 0.21
        s.rect(x - 0.016, mid_v - 0.014, x + 0.016, mid_v + 0.014, (150, 156, 166))
        s.rect(x - 0.008, mid_v - 0.008, x + 0.008, mid_v + 0.010, (44, 44, 48))
    grease(s, rng, gu + 0.05, gv + 0.01, gu + 0.72, gv + foot - 0.01, 5, dark=0.0)
    return s.img


# ---- metal
def metal(rng):
    s = Sheet(*L.METAL_PX, (52, 50, 48))
    n = s.w

    def rows(band):
        return n - int(round(band[1] * PX)), n - int(round(band[0] * PX))
    img = s.img
    # cast iron: black, worn lighter in flat clusters, a little rust
    r0, r1 = rows(L.IRON_V)
    for _ in range(22):
        y, x = rng.integers(r0, r1 - 1), rng.integers(0, n - 2)
        img[y:y + 2, x:x + 2] = rgb(72, 70, 66)
    for _ in range(7):
        y, x = rng.integers(r0, r1), rng.integers(0, n - 2)
        img[y, x:x + 2] = rgb(98, 68, 48)
    # chrome: cool light grey, a dark reflection row and a bright row in every six (reads as polish at 3 px)
    r0, r1 = rows(L.CHROME_V)
    img[r0:r1] = rgb(198, 204, 212)
    for r in range(r0, r1):
        k = (r - r0) % 6
        if k == 0:
            img[r] = rgb(236, 238, 242)
        elif k == 3:
            img[r] = rgb(116, 122, 132)
    # knobs: fluted black Bakelite, the face cell with a white pointer from the centre up
    r0, r1 = rows(L.KNOB_V)
    img[r0:r1] = rgb(32, 32, 34)
    img[r0:r1, 1::3] = rgb(48, 48, 50)
    fu, fv = L.KNOB_FACE_C
    s.rect(fu - 0.03, fv - 0.03, fu + 0.03, fv + 0.03, (32, 32, 34))
    s.rect(fu - 0.5 / PX, fv, fu + 0.5 / PX, fv + 0.019, (232, 230, 222))
    # manifold panel: brushed steel, chrome rows top and bottom, a printed dial round each knob
    r0, r1 = rows(L.PANEL_V)
    img[r0:r1] = rgb(150, 152, 150)
    for r in range(r0 + 2, r1 - 2, 2):
        x0 = int(rng.integers(0, n))
        for i in range(int(rng.integers(20, 50))):
            img[r, (x0 + i) % n] = rgb(162, 164, 162)
    pv0 = L.PANEL_V[0] + 0.01                 # the build maps the panel's z0 here
    ph = L.PANEL[5] - L.PANEL[2]
    top, bot = n - 1 - int((pv0 + ph) * PX), n - 1 - int(pv0 * PX)
    img[top] = rgb(234, 236, 240)             # chrome trim along the top, under the nose
    img[top + 1] = rgb(112, 116, 124)
    img[bot] = rgb(234, 236, 240)             # and along the bottom edge
    img[bot - 1] = rgb(112, 116, 124)
    for x in (L.PANEL[0], L.PANEL[3]):        # and the two ends
        c = int((L.PANEL_U0 + x - L.PANEL[0]) * PX) - (1 if x > 0 else 0)
        img[top:bot + 1, c] = rgb(234, 236, 240)
    kv = pv0 + (L.KNOB_Z - L.PANEL[2])
    for kx in L.KNOB_X:
        ku = L.PANEL_U0 + kx - L.PANEL[0]
        oven = kx == 0.0
        # grease round the knob first (fingers), then the print over it
        for _ in range(2):
            a = rng.uniform(0, 2 * math.pi)
            s.dot(ku + 0.042 * math.cos(a), kv + 0.03 * math.sin(a), (176, 166, 134), 2, 1)
        # the dial ring: dark ticks from OFF (top) round the left side to LO at the bottom right
        for a in range(120, 400, 40 if not oven else 25):
            s.dot(ku + L.DIAL_R * math.cos(math.radians(a)) - 0.5 / PX, kv + L.DIAL_R * math.sin(math.radians(a)),
                  (44, 44, 48))
        s.dot(ku - 0.5 / PX, kv + L.DIAL_R, (240, 240, 236))   # OFF
        if oven:
            s.dot(ku + 0.05, kv + 0.02, (170, 60, 44), 2, 2)                    # pilot light
        else:
            s.dot(ku - L.DIAL_R - 1 / PX, kv + 0.012, (184, 70, 44), 2, 2)    # HI
            s.dot(ku + L.DIAL_R - 1 / PX, kv - 0.018, (64, 92, 156), 2, 1)    # LO
    # oven window glass: smoked, the liner and inner glass offset inside, racks, one faint glare
    gu, gv = L.GLASS_UV0
    gw, gh = 2 * L.GLASS[0], L.GLASS[2] - L.GLASS[1]
    s.rect(gu, gv, gu + gw, gv + gh, (30, 28, 28))
    # inner door liner seen through the outer glass: lighter frame, thicker top and left (perspective
    # from a standing eye), its own glass a step darker inside
    s.rect(gu + 0.02, gv + 0.02, gu + gw - 0.02, gv + gh - 0.016, (58, 56, 54))
    s.rect(gu + 0.036, gv + 0.028, gu + gw - 0.028, gv + gh - 0.036, (20, 19, 19))
    # oven racks: two wire shelves, a lit front bar and wire dashes behind it
    for z in (0.40, 0.70):
        y = gv + gh * z
        s.rect(gu + 0.04, y, gu + gw - 0.03, y + 1 / PX, (86, 82, 78))
        for x in np.arange(gu + 0.05, gu + gw - 0.04, 3 / PX):
            s.dot(x, y + 2 / PX, (46, 44, 42))
    for i in range(7):                                   # one faint glare streak (L-013)
        s.dot(gu + 0.06 + i / PX, gv + gh - 0.04 - i / PX, (60, 58, 58), 2, 1)
    # burner top cell: black cap in the middle, silver port ring with dark ports round it
    bu, bv = L.BURNER_C
    s.rect(bu - 0.05, L.BURNER_V[0], bu + 0.05, L.BURNER_V[1], (140, 140, 136))
    s.disc(bu, bv, 0.026, 0.040, (164, 164, 160))
    for a in range(0, 360, 30):
        s.dot(bu + 0.031 * math.cos(math.radians(a)), bv + 0.031 * math.sin(math.radians(a)), (44, 42, 40))
    s.disc(bu, bv, 0.0, 0.026, (30, 30, 32))
    s.dot(bu - 0.004, bv + 0.008, (56, 56, 58), 2, 1)   # a dull glint on the cap
    # the head's side: aluminium with a row of dark ports
    c0, c1 = int(L.BURNER_SIDE_U[0] * PX), int(L.BURNER_SIDE_U[1] * PX)
    r0, r1 = rows(L.BURNER_V)
    img[r0:r1, c0:c1] = rgb(150, 150, 146)
    img[(r0 + r1) // 2, c0:c1:2] = rgb(44, 42, 40)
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
    rng = np.random.default_rng(1977)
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
    with open(os.path.join(HERE, 'furn_stove_a_tex.json'), 'w') as f:
        json.dump(layout, f, indent=1)
    print(json.dumps(layout['verdicts']))


if __name__ == '__main__':
    main()
