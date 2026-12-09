"""Authors source textures for the Phase 3B pass 4 street prop kit (Clean PS2 style).

Each prop's main "body" mesh is UV'd with Blender's cube_project: every face maps the SAME
tiled material consistently by world axis and world-space scale, so a periodic (sine-based)
pattern lines up seam-free across every face, at a fixed 128 px/m texel density (texture px
size == cube_size_m * 128). Because every face of an object shares that one tile, a one-off
graphic (a stencilled placard, a masthead, an ad, a cap colour) can't be a patch pasted into
the body image: any other face sized close to the tile would show it too. Instead each of
those gets its OWN small "_decal" texture on its own material slot, used only by the one or
two faces built for it (manually UV'd 0..1, never touched by cube_project) -- named with
"decal" so style_check.py's ONE_OFF rule skips the tiling check on it.

Usage: python author_props.py   (writes into game/assets/textures/props_src)
"""
import json
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import texel  # same dir: tools/texture_bake/texel.py

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures', 'props_src')

# Native px/m per texture, measured in Blender from each prop's UVs (see texel.json's own
# comment history / PROGRESS.md): anything over texel.MAX_PX_PER_M gets pixelated down to match
# the world's 64 px/m projection, so small props don't read sharper than the walls beside them.
_TEXEL_PATH = os.path.join(OUT, 'texel.json')
_NATIVE_PX_PER_M = json.load(open(_TEXEL_PATH)) if os.path.exists(_TEXEL_PATH) else {}


def save(name: str, rgb: np.ndarray, alpha=None) -> None:
    os.makedirs(OUT, exist_ok=True)
    if alpha is None:
        img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB')
    else:
        rgba = np.concatenate([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)[..., None]], -1)
        img = Image.fromarray(rgba.astype(np.uint8), 'RGBA')
    native = _NATIVE_PX_PER_M.get(name)
    if native and native > texel.MAX_PX_PER_M:
        colors = 6 + abs(hash(name)) % 3  # 6-8, deterministic per texture
        scale = texel.MAX_PX_PER_M / native
        img = texel.chunky(img, img.width * scale, img.height * scale, colors=colors)
        # chunky()'s own floor (9) sits close enough to style_check's 0.03 black floor that
        # print_bake's grime/AO can push a texture under it; a little extra headroom here,
        # after chunky, keeps that from happening without touching texel.py itself.
        arr = np.array(img)
        arr[..., :3] = np.clip(arr[..., :3], 20, None)
        img = Image.fromarray(arr, img.mode)
    img.save(os.path.join(OUT, name))


def grid(size):
    yy, xx = np.mgrid[0:size, 0:size]
    return yy / size, xx / size


def jitter(rng, shape, amount):
    return (rng.random(shape) - 0.5) * amount


def paint_wear(rgb, rng, wear_color, n=12, r_range=(1.5, 3.0)):
    """Paint chips: small clustered blobs where real paint wears (edges, corners, the bottom),
    not scattered single bright pixels. wear_color is a darker primer/rust tone, not white.
    Distances wrap so the result stays tileable."""
    size = rgb.shape[0]
    yy, xx = grid(size)
    d_edge = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
    edge_w = np.clip(1.0 - d_edge * 7.0, 0, 1)
    bottom_w = np.clip(1.0 - np.minimum(yy, 1 - yy) * 4.0, 0, 1)  # both bands: bottom and the rim
    weight = np.maximum(edge_w, bottom_w * 0.7)
    yyi, xxi = np.mgrid[0:size, 0:size]
    placed = 0
    tries = 0
    while placed < n and tries < n * 25:
        tries += 1
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        if rng.random() > weight[cy, cx] + 0.04:
            continue
        r = rng.uniform(*r_range)
        dy = np.minimum(np.abs(yyi - cy), size - np.abs(yyi - cy))
        dx = np.minimum(np.abs(xxi - cx), size - np.abs(xxi - cx))
        dist = np.sqrt(dy ** 2 + dx ** 2)
        blob = np.clip(1.0 - dist / r, 0, 1) * rng.uniform(0.6, 0.9)
        rgb = rgb * (1 - blob[..., None]) + np.array(wear_color) * blob[..., None]
        placed += 1
    return rgb


def flat_decal(size, draw_fn) -> np.ndarray:
    """A standalone one-off image (not tiled, not shared): draw_fn(draw, w, h) fills the whole
    canvas. Decals are still 128-256 px (style_check's PS2 floor applies to every baked file)."""
    img = Image.new('RGB', (size, size), (0, 0, 0))
    draw_fn(ImageDraw.Draw(img), size, size)
    return np.asarray(img).astype(float)


def bold_text(draw, w, h, text, fg, bg, lines=1):
    draw.rectangle((0, 0, w, h), fill=bg)
    font = ImageFont.load_default()
    ly = h / (lines * 2)
    for i, line in enumerate(text.split('\n')):
        bbox = draw.textbbox((0, 0), line, font=font)
        tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
        draw.text((w / 2 - tw / 2, ly * (2 * i + 1) - th / 2), line, fill=fg, font=font)


# ---------------------------------------------------------------------------
# prop_hydrant_a: East Coast fire hydrant, red body, yellow caps (own decal)
HYDRANT_SIZE = 128


def hydrant(rng):
    size = HYDRANT_SIZE
    yy, xx = grid(size)
    red = np.array([150.0, 82.0, 75.0])  # fire-engine red, muted to clear style_check's 0.55 cap
    rgb = np.ones((size, size, 3)) * red
    rib = np.sin(xx * 2 * np.pi * 10) * 0.5 + 0.5
    rgb *= (0.88 + rib[..., None] * 0.12)
    low = np.clip((0.18 - (np.sin(yy * 2 * np.pi * 3) * 0.5 + 0.5)) * 6.0, 0, 1)[..., None]
    rgb = rgb * (1 - low * 0.55) + np.array([82.0, 30.0, 26.0]) * (low * 0.55)
    rgb = paint_wear(rgb, rng, (78.0, 60.0, 52.0), n=12)  # dark primer showing through at edges/rim
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


def hydrant_cap_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(190, 175, 120))
        d.ellipse((w * 0.1, h * 0.1, w * 0.9, h * 0.9), outline=(130, 115, 75), width=3)
    img = flat_decal(HYDRANT_SIZE, draw)
    img += jitter(rng, img.shape, 10)
    return img


# ---------------------------------------------------------------------------
# prop_dumpster_a: front-load dumpster, green chipped-to-rust steel, stencilled placard
DUMPSTER_SIZE = 256


def dumpster(rng):
    size = DUMPSTER_SIZE
    yy, xx = grid(size)
    green = np.array([46.0, 70.0, 42.0])
    rgb = np.ones((size, size, 3)) * green
    ridge = np.sin(xx * 2 * np.pi * 18) * 0.5 + 0.5
    rgb *= (0.85 + ridge[..., None] * 0.15)
    bottom_rust = np.clip((0.16 - (np.sin(yy * 2 * np.pi * 3) * 0.5 + 0.5)) * 5.0, 0, 1)[..., None]
    rgb = rgb * (1 - bottom_rust * 0.6) + np.array([104.0, 62.0, 32.0]) * (bottom_rust * 0.6)
    for _ in range(5):
        cx = rng.random()
        d = np.minimum(np.abs(xx - cx), 1 - np.abs(xx - cx))
        streak = np.clip(1 - d * 50.0, 0, 1) * rng.uniform(0.3, 0.55)
        rgb = rgb * (1 - streak[..., None]) + np.array([96.0, 60.0, 30.0]) * streak[..., None]
    splash = np.clip((np.sin(yy * 2 * np.pi * 3 + 1.6) * 0.5 + 0.5 - 0.82) * 6.0, 0, 1)[..., None]
    rgb = rgb * (1 - splash * 0.5) + np.array([40.0, 36.0, 28.0]) * (splash * 0.5)
    rgb = paint_wear(rgb, rng, (90.0, 56.0, 34.0), n=14)  # rust showing through at corners/bottom
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


def dumpster_lid_decal(rng):
    """Black plastic lid, distinct from the green steel body: ribbed, flat-lit, no rust."""
    size = 128
    yy, xx = grid(size)
    black = np.array([26.0, 26.0, 28.0])
    rgb = np.ones((size, size, 3)) * black
    rib = np.sin(xx * 2 * np.pi * 6) * 0.5 + 0.5
    rgb *= (0.82 + rib[..., None] * 0.18)
    rgb += jitter(rng, rgb.shape, 6)
    return rgb


def dumpster_placard_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(210, 206, 190))
        bold_text(d, w, h, "CARVER WASTE\n555-0143", (20, 20, 20), (210, 206, 190), lines=2)
    img = flat_decal(128, draw)
    img += jitter(rng, img.shape, 6)
    return img


# ---------------------------------------------------------------------------
# prop_trashcan_a: galvanized steel can
TRASHCAN_SIZE = 128


def trashcan(rng):
    size = TRASHCAN_SIZE
    yy, xx = grid(size)
    grey = np.array([132.0, 136.0, 138.0])
    rgb = np.ones((size, size, 3)) * grey
    mottle = (np.sin(xx * 2 * np.pi * 5 + np.sin(yy * 2 * np.pi * 3) * 2) * 0.5
              + np.sin(yy * 2 * np.pi * 7) * 0.5)
    rgb *= (0.92 + mottle[..., None] * 0.08)
    rib = np.sin(yy * 2 * np.pi * 6) * 0.5 + 0.5
    rib = np.clip((rib - 0.75) * 8.0, 0, 1)[..., None]
    rgb = rgb * (1 - rib * 0.3) + np.array([100.0, 104.0, 106.0]) * (rib * 0.3)
    rim = np.sin(yy * 2 * np.pi * 4) * 0.5 + 0.5
    rim = np.clip((rim - 0.9) * 10.0, 0, 1)[..., None]
    rgb = rgb * (1 - rim) + np.array([70.0, 72.0, 74.0]) * rim
    grime = np.clip((np.sin(yy * 2 * np.pi * 4 + 2.4) * 0.5 + 0.5 - 0.84) * 7.0, 0, 1)[..., None]
    rgb = rgb * (1 - grime * 0.45) + np.array([60.0, 58.0, 54.0]) * (grime * 0.45)
    dy, dx = 0.42, 0.28
    dd = np.sqrt(((yy - dy) * 1.0) ** 2 + ((xx - dx) * 2.2) ** 2)
    dent = np.clip((0.09 - dd) * 10.0, 0, 1)[..., None]
    rgb = rgb * (1 - dent * 0.35) + np.array([95.0, 98.0, 100.0]) * (dent * 0.35)
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


# ---------------------------------------------------------------------------
# prop_newsbox_a: The Carver Ledger paper box
NEWSBOX_SIZE = 128


def newsbox(rng):
    size = NEWSBOX_SIZE
    yy, xx = grid(size)
    red = np.array([150.0, 85.0, 78.0])  # muted, same fire-engine family as the hydrant
    rgb = np.ones((size, size, 3)) * red
    rib = np.sin(xx * 2 * np.pi * 8) * 0.5 + 0.5
    rgb *= (0.9 + rib[..., None] * 0.1)
    rgb = paint_wear(rgb, rng, (82.0, 62.0, 56.0), n=9)
    rgb += jitter(rng, rgb.shape, 4)
    return rgb


def newsbox_masthead_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(240, 236, 224))
        bold_text(d, w, h, "THE CARVER LEDGER", (20, 20, 20), (240, 236, 224))
    return flat_decal(128, draw)


def newsbox_window_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(232, 228, 216))
        bold_text(d, w, int(h * 0.32), "CITY HALL\nIN CRISIS", (24, 24, 24), (232, 228, 216), lines=2)
        for row in range(int(h * 0.4), h - 4, 6):
            d.line((6, row, w - 6, row), fill=(170, 168, 158), width=1)
    return flat_decal(128, draw)


# ---------------------------------------------------------------------------
# prop_mailbox_a: generic blue curbside collection box
MAILBOX_SIZE = 128


def mailbox(rng):
    size = MAILBOX_SIZE
    yy, xx = grid(size)
    blue = np.array([42.0, 58.0, 96.0])
    rgb = np.ones((size, size, 3)) * blue
    rib = np.sin(xx * 2 * np.pi * 9) * 0.5 + 0.5
    rgb *= (0.9 + rib[..., None] * 0.1)
    scuff = np.clip((np.sin(yy * 2 * np.pi * 3) * 0.5 + 0.5 - 0.85) * 7.0, 0, 1)[..., None]
    rgb = rgb * (1 - scuff * 0.4) + np.array([24.0, 34.0, 56.0]) * (scuff * 0.4)
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


def mailbox_label_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(42, 58, 96))
        bold_text(d, w, h, "MAIL", (235, 235, 235), (42, 58, 96))
    return flat_decal(128, draw)


def mailbox_placard_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(225, 225, 220))
        bold_text(d, w, h, "COLLECTION TIMES\nMON-SAT 9AM\nNO SUNDAY PICKUP",
                   (24, 24, 24), (225, 225, 220), lines=3)
    return flat_decal(128, draw)


# ---------------------------------------------------------------------------
# prop_bench_a: bus bench, painted metal frame, ad panel on the backrest
BENCH_SIZE = 128


def bench(rng):
    size = BENCH_SIZE
    yy, xx = grid(size)
    teal = np.array([38.0, 70.0, 66.0])
    rgb = np.ones((size, size, 3)) * teal
    slat = np.sin(yy * 2 * np.pi * 10) * 0.5 + 0.5
    rgb *= (0.85 + slat[..., None] * 0.15)
    rgb = paint_wear(rgb, rng, (58.0, 60.0, 56.0), n=9)
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


def bench_ad_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(230, 226, 214))
        bold_text(d, w, h, "CASH HUSTLE\nPAYDAY ADVANCE\nSHORT-TERM LOANS.\nLONG-TERM\nRELATIONSHIPS.",
                   (30, 30, 30), (230, 226, 214), lines=5)
    return flat_decal(128, draw)


# ---------------------------------------------------------------------------
# prop_pallet_stack_a: weathered wooden shipping pallets, climbing step aid
PALLET_SIZE = 128


def pallet_stack(rng):
    size = PALLET_SIZE
    yy, xx = grid(size)
    wood = np.array([112.0, 94.0, 74.0])  # weathered grey-brown
    rgb = np.ones((size, size, 3)) * wood
    grain = np.sin(xx * 2 * np.pi * 14 + np.sin(yy * 2 * np.pi * 4) * 1.5) * 0.5 + 0.5
    rgb *= (0.85 + grain[..., None] * 0.15)
    plank = np.sin(yy * 2 * np.pi * 8) * 0.5 + 0.5
    plank = np.clip((plank - 0.82) * 6.0, 0, 1)[..., None]  # dark gap line between boards
    rgb = rgb * (1 - plank * 0.7) + np.array([50.0, 42.0, 34.0]) * (plank * 0.7)
    rgb = paint_wear(rgb, rng, (72.0, 62.0, 50.0), n=14)  # grey weathering, not paint, same clustering
    rgb += jitter(rng, rgb.shape, 6)
    return rgb


# ---------------------------------------------------------------------------
# prop_ac_unit_a: through-wall AC box, climbing step aid
AC_SIZE = 128


def ac_unit(rng):
    size = AC_SIZE
    yy, xx = grid(size)
    beige = np.array([196.0, 188.0, 170.0])
    rgb = np.ones((size, size, 3)) * beige
    louvre = np.sin(yy * 2 * np.pi * 12) * 0.5 + 0.5
    rgb *= (0.88 + louvre[..., None] * 0.12)
    for _ in range(4):
        cx = rng.random()
        d = np.minimum(np.abs(xx - cx), 1 - np.abs(xx - cx))
        streak = np.clip(1 - d * 55.0, 0, 1) * rng.uniform(0.25, 0.5)
        streak = streak[..., None] * np.clip(yy[..., None] * 1.3, 0, 1)  # rust runs down from the top
        rgb = rgb * (1 - streak) + np.array([120.0, 78.0, 48.0]) * streak
    rgb = paint_wear(rgb, rng, (140.0, 128.0, 104.0), n=8)
    rgb += jitter(rng, rgb.shape, 5)
    return rgb


def ac_unit_grille_decal(rng):
    def draw(d, w, h):
        d.rectangle((0, 0, w, h), fill=(176, 170, 154))
        for row in range(int(h * 0.12), int(h * 0.78), 5):
            d.line((w * 0.08, row, w * 0.92, row), fill=(90, 86, 78), width=2)
        d.rectangle((w * 0.1, h * 0.82, w * 0.4, h * 0.92), fill=(70, 70, 70))   # control knob plate
        d.ellipse((w * 0.46, h * 0.83, w * 0.56, h * 0.93), fill=(60, 60, 60))   # knob
    img = flat_decal(AC_SIZE, draw)
    img += jitter(rng, img.shape, 8)
    return img


# ---------------------------------------------------------------------------
# prop_fence_chainlink_a: alpha-cut chain-link mesh, tileable diamond weave (whole object, one material)
FENCE_SIZE = 128


def fence_chainlink(rng):
    size = FENCE_SIZE
    yy, xx = grid(size)
    FREQ = 8  # diamonds per tile, integer so it wraps exactly
    u = (xx + yy) * FREQ
    v = (xx - yy) * FREQ
    du = np.abs(((u + 0.5) % 1.0) - 0.5)
    dv = np.abs(((v + 0.5) % 1.0) - 0.5)
    wire = np.clip(1 - np.minimum(du, dv) * 9.0, 0, 1)
    alpha = np.clip(wire * 3.0, 0, 1) * 255.0
    silver = np.array([176.0, 178.0, 180.0])
    rgb = np.ones((size, size, 3)) * silver
    rgb *= (0.75 + wire[..., None] * 0.25)
    rgb += jitter(rng, rgb.shape, 6)
    return rgb, alpha


if __name__ == '__main__':
    makers = {
        'prop_hydrant_a.png': hydrant,
        'prop_hydrant_a_decal.png': hydrant_cap_decal,
        'prop_dumpster_a.png': dumpster,
        'prop_dumpster_a_decal.png': dumpster_placard_decal,
        'prop_dumpster_a_decal2.png': dumpster_lid_decal,
        'prop_trashcan_a.png': trashcan,
        'prop_newsbox_a.png': newsbox,
        'prop_newsbox_a_decal.png': newsbox_masthead_decal,
        'prop_newsbox_a_decal2.png': newsbox_window_decal,
        'prop_mailbox_a.png': mailbox,
        'prop_mailbox_a_decal.png': mailbox_label_decal,
        'prop_mailbox_a_decal2.png': mailbox_placard_decal,
        'prop_bench_a.png': bench,
        'prop_bench_a_decal.png': bench_ad_decal,
        'prop_pallet_stack_a.png': pallet_stack,
        'prop_ac_unit_a.png': ac_unit,
        'prop_ac_unit_a_decal.png': ac_unit_grille_decal,
    }
    for name, fn in makers.items():
        rng = np.random.default_rng(abs(hash(name)) % (2 ** 32))
        save(name, fn(rng))
        print('wrote', name)
    rng = np.random.default_rng(abs(hash('prop_fence_chainlink_a.png')) % (2 ** 32))
    rgb, alpha = fence_chainlink(rng)
    save('prop_fence_chainlink_a.png', rgb, alpha)
    print('wrote prop_fence_chainlink_a.png')
