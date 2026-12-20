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

Style fix 6b (2026-12-20) repainted the seven street props that still used sine ramps and noise
(hydrant, dumpster, newsbox, mailbox, bench, pallet stack, AC unit) in flat paint, and bakes them
here with print_bake's 'prop' preset, which adds no grime or grain (ground grime is vertex colour).

Usage: python author_props.py [NAME.png ...]   (default: every texture; writes the sources into
game/assets/textures/props_src; the 6b textures are also baked into game/assets/textures/props and
merged into its baked.json)
"""
import hashlib
import json
import os
import sys
import zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import texel  # same dir: tools/texture_bake/texel.py
import pixel_font
import prop_decal_layout as layout
from flat_paint import big_width, clusters, draw_big, fill, grain, patches, runs, wear_groups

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
        colors = 6 + zlib.crc32(name.encode()) % 3  # 6-8, the same on every run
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
# The street kit's flat paint (style fix 6b) uses flat_paint's helpers; ground grime is vertex colour
# (props_pass5.py), so nothing here darkens toward the bottom.

# ---------------------------------------------------------------------------
# prop_hydrant_a: East Coast fire hydrant, red body, yellow caps (own decal). The casting's bands,
# bonnet and nozzles are geometry; the paint is one red with a near-match repaint, primer chips at
# the rims and a little rust low down.
HYDRANT_SIZE = 128
HYDRANT_RED = (150.0, 82.0, 75.0)  # fire-engine red, muted to clear style_check's 0.55 cap


def hydrant(rng):
    size = HYDRANT_SIZE
    rgb = fill(size, HYDRANT_RED)
    rgb = patches(rgb, rng, (140.0, 74.0, 68.0), 3, (10, 26), (8, 20))
    rgb = wear_groups(rgb, rng, (96.0, 64.0, 56.0), 8)   # dark primer through the red
    rgb = wear_groups(rgb, rng, (78.0, 60.0, 52.0), 6, (2, 4), 3, (1, 2))   # chips to the iron
    rgb = runs(rgb, rng, 3, (112.0, 64.0, 44.0), (130.0, 74.0, 60.0), (6, 16))
    return rgb


def hydrant_cap_decal(rng):
    img = fill(HYDRANT_SIZE, (190.0, 175.0, 120.0))
    yy, xx = np.mgrid[0:HYDRANT_SIZE, 0:HYDRANT_SIZE]
    r = np.hypot(yy - 63.5, xx - 63.5)
    img[(r > 48) & (r <= 51)] = (130.0, 115.0, 75.0)                # the cap's raised ring, flat
    img = wear_groups(img, rng, (150.0, 132.0, 88.0), 6)
    img = wear_groups(img, rng, (96.0, 80.0, 60.0), 4, (2, 4), 3, (1, 2))
    return img


# ---------------------------------------------------------------------------
# prop_dumpster_a: front-load dumpster. Ribs, fork pockets, lid lips and corner posts are geometry
# now (props_6b.py); the steel is one municipal green with rust chips, a near-match repaint and a few
# flat rust runs. The hauler's stencil is its own decal at 128 px/m; the lids are black plastic.
DUMPSTER_SIZE = 128
DUMPSTER_GREEN = (44.0, 78.0, 46.0)


def dumpster(rng):
    size = DUMPSTER_SIZE
    rgb = fill(size, DUMPSTER_GREEN)
    rgb = patches(rgb, rng, (50.0, 84.0, 50.0), 2, (16, 34), (12, 26))
    rgb = wear_groups(rgb, rng, (112.0, 64.0, 34.0), 8)  # rust where forks and bins hit
    rgb = wear_groups(rgb, rng, (70.0, 46.0, 30.0), 6, (2, 4), 3, (1, 2))
    rgb = runs(rgb, rng, 5, (88.0, 58.0, 34.0), (56.0, 70.0, 42.0), (12, 34))
    return rgb


def dumpster_stencil_decal(rng):
    """CARVER WASTE and the phone number stencilled in off-white, words 14 texels tall. Only the
    letters are opaque (the scene cuts the rest with alpha scissor), so the green round them is the
    body's own paint and grime, not a lighter panel standing 2 mm off it."""
    w, h = layout.WIDE
    img = fill(w, DUMPSTER_GREEN, h)
    x0, y0, x1, y1 = layout.DUMPSTER_STENCIL
    paint = (198.0, 196.0, 178.0)
    for text, y in (('CARVER WASTE', y0 + 4), ('555-0143', y0 + 26)):
        draw_big(img, text, x0 + (x1 - x0 - big_width(text)) // 2, y, paint)
    # stencil bridges: one-texel gaps down the letters, as a cut stencil leaves
    for x in range(x0 + 3, x1, 9):
        col = img[y0:y1, x]
        col[(col == paint).all(-1)] = DUMPSTER_GREEN
    alpha = np.where((img == paint).all(-1), 255.0, 0.0)
    return img, alpha


def dumpster_lid_decal(rng):
    """Black plastic lid, box-projected over the lid slabs and their moulded ribs: flat black with
    grey scuffs where bags drag; no rust."""
    size = 128
    rgb = fill(size, (30.0, 30.0, 32.0))
    rgb = wear_groups(rgb, rng, (48.0, 48.0, 50.0), 10)
    rgb = grain(rgb, rng, (62.0, 62.0, 64.0), 10, (4, 12))          # straight drag scratches
    return rgb


# ---------------------------------------------------------------------------
# prop_trashcan_a: galvanized steel can
TRASHCAN_SIZE = 128


def _flat_blotches(size, rng, n_bands=4, swing=9.0):
    """Mottled flat blotches (galvanized spangle), not a smooth gradient: blur then
    floor-quantize the noise into a few bands so each patch of the surface reads as one
    flat tone, not a sine ramp."""
    noise = rng.random((size, size))
    acc = np.zeros((size, size))
    for dx, dy in ((0, 0), (3, 0), (-3, 0), (0, 3), (0, -3)):
        acc += np.roll(np.roll(noise, dy, axis=0), dx, axis=1)
    acc /= 5.0
    bands = np.floor(acc * n_bands) / max(n_bands - 1, 1)
    return (bands - 0.5) * swing


def trashcan(rng):
    """Galvanized steel can body: 16-sided smooth-shaded geometry carries the ribs, rolled
    rim and taper now, so the texture is just the metal finish -- flat zinc blotches, a
    blocky (not gradient) grime step near the bottom, a few rust/dent blobs at the foot, and
    a darker worn band lined up exactly on each of the 3 raised ribs.

    The body's UV is cylindrical and built in Blender (not cube_project): v = z / 0.79 at
    each ring, and image row 0 (yy=0 here) renders at the TOP of the can (confirmed with a
    throwaway two-stripe test texture, not assumed) -- so yy = 1 - v. The ribs sit at raw
    z 0.19/0.40/0.60 (profile in the Blender build script), giving v 0.2405/0.5063/0.7595
    and therefore yy 0.7595/0.4937/0.2405.
    """
    size = TRASHCAN_SIZE
    yy, xx = grid(size)
    base = np.array([150.0, 150.0, 152.0])
    rgb = np.ones((size, size, 3)) * base + _flat_blotches(size, rng)[..., None]

    rib_yy = (0.7595, 0.4937, 0.2405)
    band = np.zeros((size, size))
    for ry in rib_yy:
        band = np.maximum(band, np.clip(1.0 - np.abs(yy - ry) / 0.028, 0, 1))
    rgb = rgb * (1 - band[..., None] * 0.45) + np.array([78.0, 74.0, 68.0]) * (band[..., None] * 0.45)

    grime_step = np.clip(np.floor((yy - 0.72) * 4), 0, 2) / 2.0  # yy near 1 is the can's foot
    rgb = rgb * (1 - grime_step[..., None] * 0.4) + np.array([70.0, 66.0, 60.0]) * (grime_step[..., None] * 0.4)
    rgb = paint_wear(rgb, rng, (120.0, 80.0, 50.0), n=10, r_range=(1.5, 3.0))  # rust at the foot ring
    rgb = paint_wear(rgb, rng, (100.0, 102.0, 104.0), n=6, r_range=(2.0, 4.0))  # dents/scuffs
    rgb += jitter(rng, rgb.shape, 4)
    return rgb


def trashcan_lid(rng):
    """Lid gets its own texture region: same zinc finish but with a radial (concentric)
    pattern, since the lid UV is a top-down planar projection, plus one off-centre grime
    patch at the dome's low point (it sits a little askew)."""
    size = TRASHCAN_SIZE
    yy, xx = grid(size)
    base = np.array([148.0, 148.0, 150.0])
    rgb = np.ones((size, size, 3)) * base + _flat_blotches(size, rng, n_bands=3, swing=7.0)[..., None]
    dist = np.sqrt((xx - 0.5) ** 2 + (yy - 0.5) ** 2)
    ring = (np.floor(dist * 9.0) % 3 - 1) * 9.0
    rgb += ring[..., None]
    low = np.sqrt((xx - 0.62) ** 2 + (yy - 0.42) ** 2)
    grime = np.clip(1.0 - low * 6.0, 0, 1)[..., None]
    rgb = rgb * (1 - grime * 0.5) + np.array([70.0, 66.0, 58.0]) * (grime * 0.5)
    rgb = paint_wear(rgb, rng, (115.0, 78.0, 50.0), n=6, r_range=(1.5, 2.5))
    rgb += jitter(rng, rgb.shape, 4)
    return rgb


# ---------------------------------------------------------------------------
# prop_newsbox_a: The Carver Ledger coin-op paper box (rebuilt in pass 5)
# Flat enamelled sheet steel: the read comes from the geometry (door frame, recessed window, coin box,
# cap) and from wear: primer chips along edges, two scraps of torn-off sticker, rust runs from the top.
NEWSBOX_SIZE = 128
LEDGER_RED = (146.0, 80.0, 72.0)  # muted to clear style_check's 0.55 saturation cap


def _stickers(rgb, rng, n, colors, w_range=(5, 11), h_range=(3, 7)):
    """Torn sticker scraps: small flat rectangles with one ragged side, in faded paper tones."""
    size = rgb.shape[0]
    for _ in range(n):
        w, h = rng.integers(*w_range), rng.integers(*h_range)
        x, y = rng.integers(0, size - w), rng.integers(8, size - h - 8)
        col = np.array(colors[rng.integers(0, len(colors))], float)
        rgb[y:y + h, x:x + w] = col
        for yy in range(y, y + h):  # ragged right edge: the part that tore off
            rgb[yy, x + w - rng.integers(0, 3):x + w] = rgb[yy, max(x - 1, 0)]
    return rgb


def newsbox(rng):
    size = NEWSBOX_SIZE
    rgb = fill(size, LEDGER_RED)
    rgb = patches(rgb, rng, (138.0, 74.0, 68.0), 2, (12, 28), (10, 22))
    rgb = runs(rgb, rng, 3, (96.0, 52.0, 34.0), (122.0, 68.0, 56.0), (12, 30))
    rgb = _stickers(rgb, rng, 2, [(196.0, 190.0, 172.0), (178.0, 170.0, 120.0)])
    rgb = wear_groups(rgb, rng, (70.0, 58.0, 54.0), 8)   # grey primer through the red
    rgb = wear_groups(rgb, rng, (104.0, 66.0, 58.0), 5, (2, 4), 3, (1, 2))
    return rgb


def _decal_canvas(fill_color):
    return np.ones((layout.SIZE, layout.SIZE, 3)) * np.array(fill_color, float)


def newsbox_masthead_decal(rng):
    """Masthead band (cream plate, red keyline, THE CARVER small over LEDGER big) and the coin
    box face (steel plate, coin slot, price). Drawn texel by texel at 128 px/m."""
    img = _decal_canvas(LEDGER_RED)
    ink, paper, red = (22.0, 22.0, 24.0), (226.0, 220.0, 204.0), LEDGER_RED
    x0, y0, x1, y1 = layout.NEWSBOX_MASTHEAD
    img[y0:y1, x0:x1] = paper
    img[y1 - 1, x0:x1] = red
    pixel_font.draw_centered(img, 'THE CARVER', layout.NEWSBOX_MASTHEAD, y0 + 0, ink, size=3)
    pixel_font.draw_centered(img, 'LEDGER', layout.NEWSBOX_MASTHEAD, y0 + 6, ink, size=5)
    img[y0:y1 - 1, x0] = red
    img[y0:y1 - 1, x1 - 1] = red

    x0, y0, x1, y1 = layout.NEWSBOX_COIN
    img[y0:y1, x0:x1] = (150.0, 150.0, 146.0)
    img[y0:y1, x0] = (110.0, 110.0, 106.0)
    img[y0, x0:x1] = (178.0, 178.0, 172.0)
    img[y0 + 2:y0 + 7, x0 + 4] = (28.0, 28.0, 30.0)        # coin slot
    pixel_font.draw(img, '50', x0 + 1, y0 + 9, ink, size=3)  # 50 cents
    img[y1 - 3:y1 - 1, x0 + 2:x1 - 2] = (40.0, 40.0, 42.0)   # coin return

    x0, y0, x1, y1 = layout.NEWSBOX_SIDE  # side name plate: cream name on a dark band, red keyline
    img[y0:y1, x0:x1] = ink
    img[y1 - 1, x0:x1] = red
    pixel_font.draw_centered(img, 'LEDGER', layout.NEWSBOX_SIDE, y0 + 1, paper, size=5)
    return img


def newsbox_window_decal(rng):
    """Today's front page behind the door glass: a dark cabinet margin, the folded paper with a
    small masthead, a two-line headline, a photo block and body columns, then one flat glass tint
    and one diagonal glare band so it reads as glass, not a poster."""
    img = _decal_canvas((40.0, 40.0, 44.0))
    x0, y0, x1, y1 = layout.NEWSBOX_WINDOW
    paper, ink, grey = (214.0, 208.0, 192.0), (26.0, 26.0, 28.0), (150.0, 146.0, 136.0)
    px0, py0, px1, py1 = x0 + 1, y0 + 2, x1 - 1, y1
    img[py0:py1, px0:px1] = paper
    pixel_font.draw_centered(img, 'LEDGER', (px0, 0, px1, 0), py0 + 1, ink, size=3)
    img[py0 + 7, px0 + 1:px1 - 1] = ink
    pixel_font.draw_centered(img, 'PORT', (px0, 0, px1, 0), py0 + 9, ink, size=5)
    pixel_font.draw_centered(img, 'STRIKE', (px0, 0, px1, 0), py0 + 17, ink, size=5)
    img[py0 + 26:py0 + 35, px0 + 2:px0 + 17] = (96.0, 94.0, 90.0)        # photo
    img[py0 + 30:py0 + 35, px0 + 4:px0 + 12] = (60.0, 58.0, 56.0)
    for row in range(py0 + 26, py1 - 1, 2):                              # body columns
        img[row, px0 + 19:px1 - 2] = grey
    yy, xx = np.mgrid[0:layout.SIZE, 0:layout.SIZE]
    inside = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)
    tint = np.array([118.0, 130.0, 138.0])
    img[inside] = np.round(img[inside] * 0.84 + tint * 0.16)
    glare = inside & (np.abs((xx - x0) - (yy - y0) * 0.6 - 8) < 2.0)
    img[glare] = np.round(img[glare] * 0.6 + np.array([226.0, 230.0, 232.0]) * 0.4)
    return img


# ---------------------------------------------------------------------------
# prop_mailbox_a: curbside collection box (rebuilt in pass 5)
# Postal blue enamel with a buffed-over tag in a near-match blue, the stickers every city mailbox
# collects (blank name tags, a red and a yellow scrap) and a black marker tag. The arch, chute and
# legs carry the shape.
MAILBOX_SIZE = 128
POSTAL_BLUE = (50.0, 64.0, 100.0)  # same cap


def mailbox(rng):
    size = MAILBOX_SIZE
    rgb = fill(size, POSTAL_BLUE)
    rgb = patches(rgb, rng, (44.0, 58.0, 92.0), 2, (14, 30), (8, 16))  # painted-over tags
    rgb = _stickers(rgb, rng, 4, [(212.0, 208.0, 196.0), (196.0, 60.0, 52.0), (190.0, 176.0, 96.0)],
                    w_range=(4, 9), h_range=(3, 6))
    for _ in range(2):  # marker tags: a short wobbly black stroke, a texel wide
        x, y = rng.integers(10, size - 30), rng.integers(10, size - 12)
        for i in range(rng.integers(10, 18)):
            rgb[y + int(3 * np.sin(i * 0.9)) + 4, x + i] = (24.0, 24.0, 30.0)
    rgb = wear_groups(rgb, rng, (78.0, 82.0, 88.0), 8)  # bare galvanised steel
    rgb = wear_groups(rgb, rng, (36.0, 44.0, 66.0), 5, (2, 4), 3, (1, 2))
    return rgb


def mailbox_label_decal(rng):
    """Side wordmark (white U.S. MAIL on a dark band with a red keyline) and the chute front
    (MAIL above a dark lip line where the pull handle sits)."""
    img = _decal_canvas(POSTAL_BLUE)
    white, dark, red = (224.0, 224.0, 222.0), (26.0, 36.0, 66.0), (170.0, 50.0, 46.0)
    x0, y0, x1, y1 = layout.MAILBOX_SIDE
    img[y0:y1, x0:x1] = dark
    img[y1 - 2, x0:x1] = red
    pixel_font.draw_centered(img, 'U.S. MAIL', layout.MAILBOX_SIDE, y0 + 3, white, size=5)

    x0, y0, x1, y1 = layout.MAILBOX_CHUTE
    img[y0:y1, x0:x1] = POSTAL_BLUE
    img[y0:y0 + 2, x0:x1] = (22.0, 26.0, 36.0)       # the mail slot shadow under the handle lip
    img[y0 + 2, x0:x1] = (70.0, 86.0, 124.0)         # light catch on the door's top edge
    pixel_font.draw_centered(img, 'MAIL', layout.MAILBOX_CHUTE, y0 + 8, white, size=5)
    img[y1 - 1, x0:x1] = dark
    return img


def mailbox_placard_decal(rng):
    """Collection-times plate: black header strip, two short rows of small print."""
    img = _decal_canvas(POSTAL_BLUE)
    x0, y0, x1, y1 = layout.MAILBOX_PLACARD
    plate, ink = (222.0, 222.0, 216.0), (26.0, 26.0, 28.0)
    img[y0:y1, x0:x1] = plate
    img[y0:y0 + 6, x0:x1] = ink
    pixel_font.draw_centered(img, 'PICKUP', layout.MAILBOX_PLACARD, y0 + 1, plate, size=3)
    pixel_font.draw(img, 'M-F 5', x0 + 2, y0 + 8, ink, size=3)
    img[y0 + 8:y0 + 13, x1 - 5:x1 - 2] = (196.0, 60.0, 52.0)  # the red "last pickup" tab
    return img


# ---------------------------------------------------------------------------
# prop_bench_a: bus bench. Cast-iron end frames painted near black (prop_bench_a.png), four painted
# wooden seat slats (prop_bench_a_slat.png), the ad on the back of the backrest board (decal).
BENCH_SIZE = 128
BENCH_TEAL = (50.0, 92.0, 84.0)


def bench(rng):
    """The iron: near-black green paint, rust chips where shoes and the mower hit."""
    size = BENCH_SIZE
    rgb = fill(size, (40.0, 50.0, 44.0))
    rgb = wear_groups(rgb, rng, (96.0, 62.0, 40.0), 8)
    rgb = wear_groups(rgb, rng, (66.0, 72.0, 66.0), 6, (2, 4), 3, (1, 2))
    return rgb


def bench_slat(rng):
    """Teal paint over wood, box-projected so u runs along each slat: the grain shows through the
    paint as long darker runs, and the paint has worn to grey wood in clusters where people sit."""
    size = BENCH_SIZE
    rgb = fill(size, BENCH_TEAL)
    rgb = grain(rgb, rng, (44.0, 82.0, 75.0), 70, (8, 30))
    rgb = wear_groups(rgb, rng, (122.0, 114.0, 98.0), 10, (4, 8), 3)  # bare weathered wood
    rgb = wear_groups(rgb, rng, (92.0, 86.0, 74.0), 6, (2, 4), 3, (1, 2))
    return rgb


def bench_ad_decal(rng):
    """Cash Hustle's ad: cream board, the name twice size, then the pitch in the 5 x 7 font."""
    w, h = layout.WIDE
    img = fill(w, BENCH_TEAL, h)
    x0, y0, x1, y1 = layout.BENCH_AD
    cream, ink, red = (230.0, 226.0, 214.0), (30.0, 30.0, 30.0), (170.0, 50.0, 46.0)
    img[y0:y1, x0:x1] = cream
    img[y0:y0 + 2, x0:x1] = red
    img[y1 - 2:y1, x0:x1] = red
    draw_big(img, 'CASH HUSTLE', x0 + (x1 - x0 - big_width('CASH HUSTLE')) // 2, y0 + 5, red)
    for text, y in (('PAYDAY ADVANCE', y0 + 22), ('SHORT-TERM LOANS.', y0 + 32),
                    ('LONG-TERM RELATIONSHIPS.', y0 + 41)):
        pixel_font.draw_centered(img, text, layout.BENCH_AD, y, ink, size=5)
    board = np.zeros(img.shape[:2], bool)
    board[y0:y1, x0:x1] = (img[y0:y1, x0:x1] == cream).all(-1)  # scuffs on the cream, never the letters
    worn = wear_groups(img.copy(), rng, (204.0, 198.0, 180.0), 6)
    img[board] = worn[board]
    return img


# ---------------------------------------------------------------------------
# prop_pallet_stack_a: weathered wooden shipping pallets, climbing step aid
PALLET_SIZE = 128


def pallet_stack(rng):
    """Grey-brown pine: grain as hard runs along u, board joints as one dark texel line every 16
    rows (the stack's boards are 12.5 cm), a few knots, grey weathering in clusters."""
    size = PALLET_SIZE
    rgb = fill(size, (112.0, 94.0, 74.0))
    rgb = grain(rgb, rng, (98.0, 82.0, 64.0), 90, (8, 34))
    rgb = grain(rgb, rng, (124.0, 106.0, 84.0), 30, (6, 20))
    rgb[15::16, :] = (50.0, 42.0, 34.0)
    rgb = clusters(rgb, rng, (72.0, 60.0, 46.0), 10, (3, 4))         # knots
    rgb = wear_groups(rgb, rng, (128.0, 122.0, 110.0), 8, (4, 7), 4)  # sun-greyed wood
    return rgb


# ---------------------------------------------------------------------------
# prop_ac_unit_a: through-wall AC box, climbing step aid
AC_SIZE = 128
AC_BEIGE = (188.0, 180.0, 160.0)


def ac_unit(rng):
    """Beige enamelled sheet steel: one flat tone, rust weeping from the top seams in two flat steps,
    primer chips at the edges. The louvres, guard bars and rails are geometry."""
    size = AC_SIZE
    rgb = fill(size, AC_BEIGE)
    rgb = runs(rgb, rng, 4, (128.0, 86.0, 54.0), (164.0, 136.0, 108.0), (12, 34))
    rgb = wear_groups(rgb, rng, (120.0, 112.0, 96.0), 7)
    rgb = wear_groups(rgb, rng, (146.0, 104.0, 70.0), 4, (2, 4), 3, (1, 2))
    return rgb


def ac_unit_grille_decal(rng):
    """Condenser coil behind the guard: dark aluminium fins as 1-texel vertical lines on a darker
    core, rust in one flat band at the foot where water sits; and the rating sticker for the side."""
    img = _decal_canvas(AC_BEIGE)
    x0, y0, x1, y1 = layout.AC_COIL
    img[y0:y1, x0:x1] = (58.0, 60.0, 62.0)
    img[y0:y1, x0:x1:2] = (92.0, 94.0, 94.0)                  # fins
    for k in range(3):                                         # copper tube bends crossing the fins
        row = y0 + 8 + k * 20
        img[row:row + 2, x0:x1] = (110.0, 82.0, 62.0)
    foot = img[y1 - 6:y1, x0:x1]
    img[y1 - 6:y1, x0:x1] = np.round(foot * 0.7 + np.array([110.0, 72.0, 44.0]) * 0.3)
    x0, y0, x1, y1 = layout.AC_STICKER
    img[y0:y1, x0:x1] = (214.0, 210.0, 196.0)
    img[y0 + 1, x0 + 1:x1 - 1] = (40.0, 40.0, 44.0)
    for r in (y0 + 3, y0 + 5):
        img[r, x0 + 1:x1 - 3] = (120.0, 118.0, 112.0)
    return img


# ---------------------------------------------------------------------------
# prop_fence_chainlink_a: alpha-cut chain-link mesh, tileable diamond weave (whole object, one material)
FENCE_SIZE = 128


def fence_chainlink(rng):
    # Style fix 6a (2026-12-20): hard-edged wire twice the old width, so after save()'s chunky pass the
    # wire is two texels wide and still covers about half of each mip once the fence is 10 m off (the
    # old one-texel wire averaged away and left moire). RGB is one flat galvanised hue everywhere,
    # under the cut-out too, so mipmaps never pull a dark fringe into the wire.
    size = FENCE_SIZE
    yy, xx = grid(size)
    FREQ = 8  # diamonds per tile, integer so it wraps exactly
    WIRE = 0.13  # half-width in diamond periods
    u = (xx + yy) * FREQ
    v = (xx - yy) * FREQ
    du = np.abs(((u + 0.5) % 1.0) - 0.5)
    dv = np.abs(((v + 0.5) % 1.0) - 0.5)
    alpha = np.where(np.minimum(du, dv) < WIRE, 255.0, 0.0)
    rgb = np.ones((size, size, 3)) * np.array([176.0, 178.0, 180.0])
    return rgb, alpha


# The textures style fix 6b repainted: baked here with the 'prop' preset, each at 128 px/m (box UVs at
# one 128 px tile per metre, decals sized from prop_decal_layout's rects).
FLAT_BAKED = ('prop_hydrant_a.png', 'prop_hydrant_a_decal.png', 'prop_dumpster_a.png',
              'prop_dumpster_a_decal.png', 'prop_dumpster_a_decal2.png', 'prop_newsbox_a.png',
              'prop_newsbox_a_decal.png', 'prop_newsbox_a_decal2.png', 'prop_mailbox_a.png',
              'prop_mailbox_a_decal.png', 'prop_mailbox_a_decal2.png', 'prop_bench_a.png',
              'prop_bench_a_slat.png', 'prop_bench_a_decal.png', 'prop_pallet_stack_a.png',
              'prop_ac_unit_a.png', 'prop_ac_unit_a_decal.png')
BAKED_DIR = os.path.join(os.path.dirname(OUT), 'props')


def bake_flat(names):
    """Bake each source alone (print_bake over the whole folder would rebake the furniture with the
    wrong preset) and merge its verdict into baked.json, as the furniture scripts do."""
    import print_bake
    import style_check
    p = print_bake.PRESETS['prop']
    manifest_path = os.path.join(BAKED_DIR, print_bake.MANIFEST)
    manifest = json.load(open(manifest_path))
    problems = {}
    for name in names:
        src = Image.open(os.path.join(OUT, name))
        baked, edges = print_bake.bake(src, p, 2, with_edges=True)
        baked = baked.resize(src.size, Image.NEAREST)
        out = os.path.join(BAKED_DIR, name)
        baked.save(out)
        style = style_check.check(name, src, baked, p, edges[::2, ::2])
        manifest[name] = {'md5': hashlib.md5(open(out, 'rb').read()).hexdigest(), 'preset': 'prop',
                          'style': style}
        if style:
            problems[name] = style
    with open(manifest_path, 'w') as f:
        json.dump(manifest, f, indent=1, sort_keys=True)
    return problems


if __name__ == '__main__':
    makers = {
        'prop_hydrant_a.png': hydrant,
        'prop_hydrant_a_decal.png': hydrant_cap_decal,
        'prop_dumpster_a.png': dumpster,
        'prop_dumpster_a_decal.png': dumpster_stencil_decal,
        'prop_dumpster_a_decal2.png': dumpster_lid_decal,
        'prop_trashcan_a.png': trashcan,
        'prop_trashcan_a_decal.png': trashcan_lid,
        'prop_newsbox_a.png': newsbox,
        'prop_newsbox_a_decal.png': newsbox_masthead_decal,
        'prop_newsbox_a_decal2.png': newsbox_window_decal,
        'prop_mailbox_a.png': mailbox,
        'prop_mailbox_a_decal.png': mailbox_label_decal,
        'prop_mailbox_a_decal2.png': mailbox_placard_decal,
        'prop_bench_a.png': bench,
        'prop_bench_a_slat.png': bench_slat,
        'prop_bench_a_decal.png': bench_ad_decal,
        'prop_pallet_stack_a.png': pallet_stack,
        'prop_ac_unit_a.png': ac_unit,
        'prop_ac_unit_a_decal.png': ac_unit_grille_decal,
    }
    wanted = sys.argv[1:] or list(makers) + ['prop_fence_chainlink_a.png']
    for name in wanted:
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        if name == 'prop_fence_chainlink_a.png':
            rgb, alpha = fence_chainlink(rng)
            save(name, rgb, alpha)
        else:
            if name in FLAT_BAKED:
                _NATIVE_PX_PER_M[name] = float(texel.MAX_PX_PER_M)
            made = makers[name](rng)
            save(name, *made) if isinstance(made, tuple) else save(name, made)
        print('wrote', name)
    flat = [n for n in wanted if n in FLAT_BAKED]
    if flat:
        with open(_TEXEL_PATH, 'w') as f:
            json.dump(_NATIVE_PX_PER_M, f, indent=2)
            f.write('\n')
        bad = bake_flat(flat)
        for name, probs in bad.items():
            print(f'  OFF STYLE {name}: ' + '; '.join(probs))
        if bad:
            sys.exit('Some street prop textures are off style.')
        print(f'baked {len(flat)} with the prop preset')
