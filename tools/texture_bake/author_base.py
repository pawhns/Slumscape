"""Authors the base (pre-bake) source textures for Slumscape's "Print Run" look.

Clean flat painted shapes, seeded RNG so runs are deterministic, every texture tiles
seamlessly (drawn with wrap-around math, no border stitching needed). The bake step
(print_bake.py) adds ink lines, grime and grain on top of these; don't add noise here.

Usage: python author_base.py   (writes into game/assets/textures/src)
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'textures', 'src')


def save(name: str, rgb: np.ndarray) -> None:
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB').save(os.path.join(OUT, name))


def grid(size: int):
    yy, xx = np.mgrid[0:size, 0:size]
    return yy, xx


def jitter(rng: np.random.Generator, shape, amount: float) -> np.ndarray:
    """Per-pixel-independent noise added to a solid colour for subtle variation."""
    return (rng.random(shape) - 0.5) * amount


def jagged_crack(rng: np.random.Generator, y0, x0, length, size, fork_chance=0.3):
    """A short, jagged random walk: real crack, not a drawn curve. Step 1-2px, drifting
    direction, occasional short fork. Returns wrap-safe (y, x) integer points. `length` is
    the approximate total walk length in px."""
    def walk(y, x, angle, n):
        pts = []
        for _ in range(n):
            angle += rng.uniform(-0.7, 0.7)
            step = rng.uniform(1, 2)
            y += np.sin(angle) * step
            x += np.cos(angle) * step
            pts.append((int(round(y)) % size, int(round(x)) % size))
        return pts, y, x, angle

    steps = max(3, int(length / 1.4))
    angle0 = rng.uniform(0, 2 * np.pi)
    pts, y, x, angle = walk(float(y0), float(x0), angle0, steps)
    if rng.random() < fork_chance and steps > 6:
        branch_at = rng.integers(steps // 3, steps)
        by, bx = pts[branch_at]
        extra, _, _, _ = walk(float(by), float(bx), angle + rng.choice([-1, 1]) * rng.uniform(0.6, 1.4), steps // 3)
        pts += extra
    return pts


def ink_points(rgb, pts, color):
    """Paints a 2x2 blob per walk point: consecutive points are 1-2px apart, so the blobs
    chain into a continuous ~2-3px line, wide enough to survive the bake's box blur."""
    size = rgb.shape[0]
    for y, x in pts:
        for dy in (0, 1):
            for dx in (0, 1):
                rgb[(y + dy) % size, (x + dx) % size] = color


# ---------------------------------------------------------------------------
# Brick: running bond, 256x256 = 4m at 64 px/m. Brick ~0.20x0.065m = 12.8x4.16px.
# ---------------------------------------------------------------------------
def brick(rng: np.random.Generator, base_rgb, burnt_rgb, mortar_rgb):
    size = 256
    brick_w, brick_h = 13, 4  # px, close to 0.20m / 0.065m at 64px/m
    yy, xx = grid(size)
    row = yy // brick_h
    offset = (row % 2) * (brick_w // 2)  # running bond: alternate rows shift half a brick
    col = (xx + offset) // brick_w
    local_y = yy % brick_h
    local_x = (xx + offset) % brick_w
    mortar = (local_y == 0) | (local_x == 0)

    # per-brick colour variation, seeded by brick id so it's stable and tileable
    brick_id = row * 10007 + col
    rgb = np.zeros((size, size, 3), float)
    for c in range(3):
        rgb[..., c] = base_rgb[c]
    # hash-based per-brick variation (deterministic from brick_id, no extra RNG lookups needed)
    h = (np.sin(brick_id.astype(float) * 12.9898) * 43758.5453) % 1.0
    variation = (h - 0.5) * 18
    for c in range(3):
        rgb[..., c] += variation
    # a few burnt/darker bricks
    burnt = (h < 0.08)
    for c in range(3):
        rgb[..., c] = np.where(burnt, burnt_rgb[c], rgb[..., c])
    rgb += jitter(rng, (size, size, 1), 6)
    for c in range(3):
        rgb[..., c] = np.where(mortar, mortar_rgb[c], rgb[..., c])
    return rgb


# ---------------------------------------------------------------------------
# Clapboard: horizontal painted siding boards, ~0.15m boards at 64px/m -> ~9-10px.
# ---------------------------------------------------------------------------
def clapboard(rng: np.random.Generator, base_rgb=(168, 178, 182)):
    size = 256
    board_h = 10
    yy, xx = grid(size)
    local_y = yy % board_h
    base = np.array(base_rgb, float)  # pale blue-grey by default
    rgb = np.tile(base, (size, size, 1))
    # shadow line under each board: a flat, hard-edged dark band (2px) so the bake can ink it;
    # a gentle multiply gradient softens away under the box blur before the Sobel step runs
    shadow = (local_y == board_h - 2) | (local_y == board_h - 1)
    rgb[shadow] = base - 100
    # subtle vertical paint streak variation per board row, tileable along x via sine
    board_id = yy // board_h
    streak = 6 * np.sin(xx / size * 6 * np.pi + board_id[:, :1] * 1.0)
    rgb += streak[..., None]
    # a little peeling: scattered lighter patches (base coat showing through)
    peel = rng.random((size, size)) < 0.015
    rgb[peel] = np.array([196, 188, 164])
    rgb += jitter(rng, (size, size, 1), 5)
    return rgb


# ---------------------------------------------------------------------------
# Concrete block: 0.4 x 0.2m CMU, at 64px/m -> 25.6 x 12.8 px. Shared by docks + motel tint.
# ---------------------------------------------------------------------------
def block(rng: np.random.Generator, base_rgb, mortar_rgb, size=256):
    block_w, block_h = 26, 13
    yy, xx = grid(size)
    row = yy // block_h
    offset = (row % 2) * (block_w // 2)
    local_y = yy % block_h
    local_x = (xx + offset) % block_w
    mortar = (local_y < 2) | (local_x < 2)  # 2px joint: survives the bake's box blur
    rgb = np.tile(np.array(base_rgb, float), (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 8)
    # subtle blotchy concrete mottling; integer frequencies so it wraps exactly at the tile edge
    yy_n, xx_n = yy / size, xx / size
    tau = 2 * np.pi
    mottle = 5 * np.sin(xx_n * tau * 4 + np.sin(yy_n * tau * 2) * 2) * np.sin(yy_n * tau * 3)
    rgb += mottle[..., None]
    for c in range(3):
        rgb[..., c] = np.where(mortar, mortar_rgb[c], rgb[..., c])
    return rgb


# ---------------------------------------------------------------------------
# Sidewalk: a strip laid along the street (WalkFrames), 32 px per metre. Columns run along the
# street (256 px = 8 m), rows run out from the curb (128 px = 4 m; the walk is 2.5 m = 80 px, the
# rest is for wider pavement). Poured the way a city pours them: slabs the full width of the walk,
# a tooled joint across every 2 m, no lengthwise joint. Broom-finished across the walk.
# Decades of use run with it: a lighter worn path down the middle, gutter grime at the curb, dirt
# against the buildings, gum where people wait, cracks across slabs, a tar-sealed crack, a
# replaced slab, a couple of spalls. Every slab nearly the same grey, so it reads as one walk.
# ---------------------------------------------------------------------------
def tile_noise(rng: np.random.Generator, size, cells) -> np.ndarray:
    """Smooth value noise in -1..1 that wraps at the tile edge (bilinear over a wrapped grid).
    size and cells are ints, or (rows, cols) pairs for a non-square tile or stretched blotches."""
    h, w = (size, size) if np.isscalar(size) else size
    ch, cw = (cells, cells) if np.isscalar(cells) else cells
    g = rng.random((ch, cw)) * 2 - 1

    def axis(n, c):
        t = np.arange(n) * c / n
        i0 = np.floor(t).astype(int)
        f = t - i0
        return i0, (i0 + 1) % c, f * f * (3 - 2 * f)
    y0, y1, fy = axis(h, ch)
    x0, x1, fx = axis(w, cw)
    top = g[y0][:, x0] * (1 - fx) + g[y0][:, x1] * fx
    bot = g[y1][:, x0] * (1 - fx) + g[y1][:, x1] * fx
    return top * (1 - fy)[:, None] + bot * fy[:, None]


def wrap_dist(yy, xx, cy, cx, size):
    h, w = (size, size) if np.isscalar(size) else size
    dy = np.minimum(np.abs(yy - cy), h - np.abs(yy - cy))
    dx = np.minimum(np.abs(xx - cx), w - np.abs(xx - cx))
    return np.hypot(dy, dx)


def sidewalk(rng: np.random.Generator, variant: int = 0):
    """variant 0: 2m poured slabs (below). 1: 1m square slabs, lighter. 2: older patched
    slabs. (No brick pavers: the developer's call, 2026-12-08.) Picked per street piece in the shader (world_surface.gdshader)."""
    if variant == 1:
        return _sidewalk_1m(rng)
    if variant == 2:
        return _sidewalk_patched(rng)
    h, w = 128, 256
    walk = 80  # rows: curb to building line
    n_slabs = 4
    slab = w / n_slabs  # 2 m
    yy, xx = np.mgrid[0:h, 0:w]
    base = np.array([138, 140, 141], float)  # weathered cool grey: reads grey, not tan, under the warm sun
    rgb = np.tile(base, (h, w, 1))
    col = np.floor(xx / slab).astype(int)
    # nearly the same pour everywhere: a whisper of per-slab value
    pour = rng.uniform(-4, 4, n_slabs)
    rgb += pour[col][..., None]
    # one slab replaced at some point: lighter, cleaner
    rc = rng.integers(0, n_slabs)
    rgb[col == rc] += 12
    # blotches stretched along the walk, the way rain and traffic spread them
    rgb += (tile_noise(rng, (h, w), (4, 6)) * 7 + tile_noise(rng, (h, w), (16, 24)) * 3)[..., None]
    # across the walk: grime at the curb, a worn lighter path, dirt along the building line
    v = yy / walk
    across = np.where(yy < walk,
                      -16 * np.clip(1 - v / 0.12, 0, 1) ** 1.5      # gutter splash at the curb
                      + 7 * np.exp(-((v - 0.5) / 0.22) ** 2)        # the worn path
                      - 14 * np.clip((v - 0.78) / 0.22, 0, 1) ** 1.5,  # dirt against the building
                      -14)  # past the building line the dirt carries on: no step, no line
    wob = tile_noise(rng, (h, w), (8, 32)) * 0.35 + 1
    rgb += (across * wob)[..., None]
    # chunky aggregate speckle, low contrast so it reads as stone, not ink
    sp = rng.random((h, w))
    rgb[sp < 0.08] -= 14
    rgb[sp > 0.93] += 11
    # broom finish: faint streaks running across the walk, uneven from one sweep to the next
    broom = rng.normal(0, 1, w)
    broom = (broom + np.roll(broom, 1) * 0.5) * 3.5
    sweep = 0.6 + 0.4 * (tile_noise(rng, (h, w), (4, 16)) + 1) / 2
    rgb += (broom[None, :] * sweep)[..., None]
    # pitting: clusters of small dark pores where the cream wore off
    pores = (tile_noise(rng, (h, w), (8, 16)) > 0.25) & (rng.random((h, w)) < 0.12)
    rgb[pores] -= 18
    # fine grain blotches between the big ones
    rgb += (tile_noise(rng, (h, w), (32, 64)) * 5)[..., None]
    # joints across the walk every slab; dirt creeps out of them
    jx = np.abs(xx - np.round(xx / slab) * slab)
    jd = jx
    creep = np.clip(1 - jd / 4.0, 0, 1) ** 1.5 * (0.6 + 0.4 * (tile_noise(rng, (h, w), (16, 32)) + 1) / 2)
    rgb -= (creep * 20)[..., None]
    rgb[jx < 1.0] = base * 0.45
    chip = (jd < 2.0) & (tile_noise(rng, (h, w), (32, 64)) > 0.75)
    rgb[chip] = base * 0.5
    crack_rgb = base * 0.6  # Clean PS2: a dark grey crack, never a black ink stroke

    def crack_across(x0, length):
        # a crack that runs across the slab, the way slabs settle and break, wandering a little
        pts, x = [], float(x0)
        for y in range(2, min(length, walk - 2)):
            x += rng.uniform(-0.8, 0.8)
            pts.append((y % h, int(round(x)) % w))
        return pts
    for c in range(n_slabs):
        if c == rc:
            continue
        x_lo = c * slab
        r = rng.random()
        if r < 0.35:
            ink_points(rgb, crack_across(x_lo + rng.uniform(12, slab - 12), rng.integers(walk // 2, walk)), crack_rgb)
        elif r < 0.6:
            # a corner break at the curb or the building line
            y0 = 3 if rng.random() < 0.5 else walk - 4
            x0 = int(x_lo + (3 if rng.random() < 0.5 else slab - 4))
            ink_points(rgb, jagged_crack(rng, y0, x0, rng.uniform(8, 14), w, 0.2), crack_rgb)
    # one old crack sealed with tar, running across
    tc = (rc + 2) % n_slabs
    ink_points(rgb, crack_across(tc * slab + rng.uniform(14, slab - 14), walk - 4), base * 0.5)
    # spalls: shallow pits where the surface flaked off
    for _ in range(3):
        cy, cx = rng.integers(6, walk - 6), rng.integers(0, w)
        d = wrap_dist(yy, xx, cy, cx, (h, w))
        rad = rng.uniform(2.5, 4.0)
        rgb[d < rad] -= 26
        rgb[(d < rad) & (sp > 0.7)] -= 12
        rgb[(d >= rad) & (d < rad + 1.5)] += 10
    # gum: most near the curb where people wait to cross or for the bus
    for _ in range(40):
        y = int(min(abs(rng.normal(0, 0.3)), 0.95) * walk)
        x = rng.integers(0, w)
        d = wrap_dist(yy, xx, y, x, (h, w))
        rgb[d < rng.uniform(0.8, 1.5)] = base * 0.7 + rng.uniform(-6, 6)  # old gum, flattened grey
    # stains: soft blots, more toward the curb
    for _ in range(6):
        cy = int(abs(rng.normal(0, 0.35)) * walk) % walk
        d = wrap_dist(yy, xx, cy, rng.integers(0, w), (h, w))
        fall = np.clip(1 - d / rng.uniform(5, 10), 0, 1) ** 1.6
        rgb -= (fall * 22)[..., None]
    return rgb


# 1m square slabs, lighter grey, joints running both ways.
def _sidewalk_1m(rng: np.random.Generator):
    h, w, slab = 128, 256, 32  # 1m squares at 32px/m
    yy, xx = np.mgrid[0:h, 0:w]
    base = np.array([152, 153, 153], float)
    rgb = np.tile(base, (h, w, 1))
    cx, cy = xx // slab, yy // slab
    pour = (np.sin((cx * 7 + cy * 13).astype(float)) * 6)
    rgb += pour[..., None]
    rgb += (tile_noise(rng, (h, w), (4, 8)) * 6 + tile_noise(rng, (h, w), (16, 32)) * 3)[..., None]
    sp = rng.random((h, w))
    rgb[sp < 0.07] -= 12
    rgb[sp > 0.94] += 10
    jx = np.minimum(xx % slab, slab - xx % slab)
    jy = np.minimum(yy % slab, slab - yy % slab)
    joint = (jx < 1) | (jy < 1)
    rgb[joint] = base * 0.45
    # a worn path and curb grime, same shape as the 2m variant but gentler (newer-looking slabs)
    v = yy / h
    across = -10 * np.clip(1 - v / 0.1, 0, 1) ** 1.5 + 5 * np.exp(-((v - 0.5) / 0.22) ** 2)
    rgb += across[..., None]
    return rgb


# Older, patched slabs: darker, dirtier, with heavier cracking and one visibly newer patch.
def _sidewalk_patched(rng: np.random.Generator):
    h, w, slab = 128, 256, 64  # 2m slabs, same joint spacing as the base variant
    yy, xx = np.mgrid[0:h, 0:w]
    base = np.array([112, 111, 108], float)
    rgb = np.tile(base, (h, w, 1))
    rgb += jitter(rng, (h, w, 1), 9)
    rgb += (tile_noise(rng, (h, w), (4, 6)) * 9 + tile_noise(rng, (h, w), (16, 24)) * 4)[..., None]
    jx = np.abs(xx - np.round(xx / slab) * slab)
    rgb[jx < 1.5] = base * 0.55  # tooled joint, dark grey
    sp = rng.random((h, w))
    rgb[sp < 0.1] -= 16
    rgb[sp > 0.92] += 9
    # a lot of settling cracks
    for _ in range(6):
        y0, x0 = int(rng.integers(0, h)), int(rng.integers(0, w))
        pts = jagged_crack(rng, y0, x0, rng.uniform(16, 40), w, 0.35)
        ink_points(rgb, pts, base * 0.6)
    # one newer patch: a brighter, cleaner rectangle poured in later
    py, px, ph, pw = int(rng.integers(10, h - 40)), int(rng.integers(20, w - 70)), rng.integers(28, 40), rng.integers(40, 64)
    dy, dx = (yy - py) % h, (xx - px) % w
    patch = (dy < ph) & (dx < pw)
    rim = patch & ((dy < 2) | (dy >= ph - 2) | (dx < 2) | (dx >= pw - 2))
    rgb[patch] = np.array([148, 149, 147]) + jitter(rng, np.count_nonzero(patch), 6)[:, None]
    rgb[rim] = base * 0.82  # the seam round the newer pour
    return rgb


# ---------------------------------------------------------------------------
# Asphalt: 256x256 = 4m, dark grey with aggregate speckle; optional lane dashes.
# ---------------------------------------------------------------------------
def asphalt(rng: np.random.Generator, with_lane: bool):
    size = 256
    base = np.array([72, 73, 75], float)  # cool grey, not brown-black
    rgb = np.tile(base, (size, size, 1))
    speck = jitter(rng, (size, size, 1), 14)
    rgb += speck
    # faint blue-grey and green flecks in the aggregate, not just grey noise
    fleck = rng.random((size, size))
    rgb[fleck > 0.985] += np.array([-6, -2, 10])   # blue-grey chips
    rgb[fleck < 0.012] += np.array([-4, 6, -6])     # faint green/mossy flecks
    # a couple of darker patch rectangles (repair patches), tiled safely by using wrap indices.
    # Clean PS2: a slightly darker fill with a tar-sealed seam all round, grey not black.
    yy, xx = grid(size)
    patches = []
    for i in range(2):
        py, px = int(rng.integers(0, size)), int(rng.integers(0, size))
        ph, pw = int(rng.integers(40, 70)), int(rng.integers(50, 90))
        patches.append((py, px, ph, pw))
        dy = (yy - py) % size
        dx = (xx - px) % size
        inside = (dy < ph) & (dx < pw)
        rim = inside & ((dy < 2) | (dy >= ph - 2) | (dx < 2) | (dx >= pw - 2))
        rgb[inside] *= 0.88
        rgb[rim] = base * 0.62
    # 2-3 short jagged cracks (0.3-1.5m, random walk, not a long drawn line); plus a little
    # ravelling (scattered broken-edge speckle) right next to the patch seams
    for _ in range(int(rng.integers(3, 5))):
        y0, x0 = int(rng.integers(0, size)), int(rng.integers(0, size))
        length = rng.uniform(30, 96)  # 0.3 to 1.5m at 64px/m
        pts = jagged_crack(rng, y0, x0, length, size, fork_chance=0.25)
        ink_points(rgb, pts, base * 0.5)  # tar-filled, dark grey: no ink outlines in Clean PS2
    for py, px, ph, pw in patches:
        for _ in range(int(rng.integers(12, 20))):
            side = rng.integers(0, 2)
            y0 = (py + (0 if side == 0 else ph)) % size
            x0 = (px + int(rng.integers(0, pw))) % size
            yy0 = (y0 + int(rng.integers(-2, 3))) % size
            xx0 = (x0 + int(rng.integers(-2, 3))) % size
            ink_points(rgb, [(yy0, xx0)], base * 0.7)  # ravelled chips along the seam
    if with_lane:
        # one 2m dash centered vertically per 4m tile -> dash rows [64,192), gap elsewhere
        dash_w = 10
        cx = size // 2
        in_dash_x = np.abs(xx - cx) < dash_w // 2
        in_dash_y = (yy >= size // 4) & (yy < 3 * size // 4)
        lane = in_dash_x & in_dash_y
        yellow = np.array([210, 178, 60], float)
        for c in range(3):
            rgb[..., c] = np.where(lane, yellow[c], rgb[..., c])
    return rgb


# ---------------------------------------------------------------------------
# Curb: 128x128 pale concrete with a few chips.
# ---------------------------------------------------------------------------
def curb(rng: np.random.Generator, variant: int = 0):
    """variant 0: worn concrete (below). 1: granite, darker and crystalline. Picked per
    street piece in the shader, independently of the sidewalk variant."""
    if variant == 1:
        return _curb_granite(rng)
    # the same decades-old grey as the sidewalk, blotched and dirtied, so no edge looks new-poured
    size = 128
    base = np.array([142, 143, 143], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 8)
    rgb += (tile_noise(rng, size, 8) * 10 + tile_noise(rng, size, 32) * 5)[..., None]
    yy, xx = grid(size)
    # expansion joint: flat, hard-edged band (2px) so the bake's Sobel step catches it
    joint = (xx % 64 < 2)
    rgb[joint] = base * 0.45
    for i in range(5):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        dy = np.minimum(np.abs(yy - cy), size - np.abs(yy - cy))
        dx = np.minimum(np.abs(xx - cx), size - np.abs(xx - cx))
        r = rng.uniform(3, 7)
        chip = np.hypot(dy, dx) < r
        rim = (np.hypot(dy, dx) >= r) & (np.hypot(dy, dx) < r + 1.5)
        rgb[chip] *= 0.85
        rgb[rim] = base * 0.65  # the chip's shadowed edge, grey not ink
    return rgb


# Granite curb top: darker, bluish-grey, bigger crystalline speckle, almost no chips (granite
# doesn't spall like poured concrete).
def _curb_granite(rng: np.random.Generator):
    size = 128
    base = np.array([96, 98, 102], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 10)
    sp = rng.random((size, size))
    rgb[sp < 0.1] -= 16  # dark mica flecks
    rgb[sp > 0.9] += 14  # quartz flecks
    yy, xx = grid(size)
    joint = (xx % 64 < 2)
    rgb[joint] = base - 70
    return rgb


# Gutter pan variants (id==6 in the shader): an older, dirtier concrete pan, and a cobble/brick
# channel. Both 128x128 like the default pan (curb_concrete.png, reused as variant 0).
def gutter_dark(rng: np.random.Generator):
    size = 128
    base = np.array([90, 88, 84], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 9)
    rgb += (tile_noise(rng, size, 8) * 10 + tile_noise(rng, size, 32) * 6)[..., None]
    yy, xx = grid(size)
    rgb[xx % 64 < 2] = base - 60
    # oil and silt stains, heavier than the fresh pan
    for _ in range(5):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        d = wrap_dist(yy, xx, cy, cx, size)
        rgb -= (np.clip(1 - d / rng.uniform(8, 16), 0, 1) ** 1.5 * 24)[..., None]
    return rgb


def gutter_cobble(rng: np.random.Generator):
    size = 128
    cobble = 16  # ~0.25m setts at 64px/m
    yy, xx = grid(size)
    row = yy // cobble
    offset = (row % 2) * (cobble // 2)
    col = (xx + offset) // cobble
    local_y, local_x = yy % cobble, (xx + offset) % cobble
    mortar = (local_y < 2) | (local_x < 2)
    sett_id = row * 10007 + col
    hsh = (np.sin(sett_id.astype(float) * 12.9898) * 43758.5453) % 1.0
    base = np.array([108, 104, 98], float)
    rgb = np.tile(base, (size, size, 1)) + ((hsh - 0.5) * 24)[..., None]
    rgb += jitter(rng, (size, size, 1), 6)
    mortar_rgb = np.array([70, 68, 64], float)
    for c in range(3):
        rgb[..., c] = np.where(mortar, mortar_rgb[c], rgb[..., c])
    return rgb


# Curb face: 256 px along (4 m, 64 px/m) by 128 rows for the whole face, top edge at row 0.
# Painted on 8 bands of 16 rows, so a 15 cm curb gets texels about as tall as they are wide.
# Joints every 2 m line up with the sidewalk's slab joints (same along offset in the shader).
def curb_face(rng: np.random.Generator, variant: int = 0):
    """variant 0: worn concrete (below). 1: painted no-parking run, yellow or red, chipped."""
    if variant == 1:
        return _curb_face_painted(rng)
    h, w, band = 8, 256, 16
    # darker than the walk's top: the face takes road spray and never gets swept
    base = np.array([116, 117, 117], float)
    rgb = np.tile(base, (h, w, 1))
    rgb += jitter(rng, (h, w, 1), 10)
    rgb += (np.tile(tile_noise(rng, (1, w), (1, 20)), (h, 1)) * 10)[..., None]
    yy = np.arange(h)[:, None].repeat(w, 1)
    # the rounded top edge, polished by tyres and feet, with notches knocked out of it
    rgb[0] += 22
    rgb[1] += 6
    for _ in range(10):
        x0, n = rng.integers(0, w), rng.integers(2, 6)
        cols = (np.arange(x0, x0 + n)) % w
        rgb[0, cols] = base - 50
        if rng.random() < 0.4:
            rgb[1, cols[1:-1]] = base - 35
    # gutter grime climbing the foot, ragged along the curb, warm with road dirt
    rise = 2.0 + 1.5 * (tile_noise(rng, (1, w), (1, 24))[0] + 1)
    g = np.clip((yy - (h - 1 - rise[None, :])) / rise[None, :] + 0.3, 0, 1)
    rgb -= (g * 52)[..., None] * np.array([0.85, 1.0, 1.15])
    # tyre scuffs: black rubber rubbed along the face, heavy in the middle, fading at the ends
    for _ in range(6):
        y, x0, n = rng.integers(2, 5), rng.integers(0, w), rng.integers(16, 48)
        cols = (np.arange(x0, x0 + n)) % w
        fade = np.sin(np.linspace(0, np.pi, n)) ** 0.6
        rgb[y, cols] -= (rng.uniform(28, 42) * fade)[:, None]
    # joints every 2 m, a broken corner beside most
    for jx in (0, 128):
        rgb[:, [jx % w, (jx + 1) % w]] = base - 85
        if rng.random() < 0.7:
            x0 = jx + (2 if rng.random() < 0.5 else -4)
            rgb[:rng.integers(2, 4), (x0 + np.arange(3)) % w] = base - 40
    # a spall: a chunk gone from the face, darker and rough
    x0 = rng.integers(20, 100)
    rgb[1:4, x0:x0 + 9] = base - 28 + jitter(rng, (3, 9, 1), 12)
    return np.clip(np.repeat(rgb, band, axis=0), 0, 255)


# A no-parking run: the worn concrete face with a paint band over the top two thirds, chipped
# back to bare concrete in patches, picking a colour by RNG so it's deterministic.
def _curb_face_painted(rng: np.random.Generator):
    rgb = curb_face(rng)  # start from the plain worn face, then paint over it
    h, w = rgb.shape[:2]
    paint = np.array([196, 166, 40], float) if rng.random() < 0.5 else np.array([168, 42, 36], float)
    band = rgb[: int(h * 0.68)]
    mix = 0.78
    band[:] = band * (1 - mix) + paint * mix
    band += jitter(rng, band.shape[:2] + (1,), 10)
    # chips: paint worn through to bare concrete, more near the top edge
    yy, xx = np.mgrid[0:band.shape[0], 0:w]
    for _ in range(14):
        cy, cx = rng.integers(0, band.shape[0]), rng.integers(0, w)
        d = wrap_dist(yy, xx, cy, cx, (band.shape[0], w))
        chip = d < rng.uniform(3, 8)
        band[chip] = np.array([118, 117, 116]) + jitter(rng, np.count_nonzero(chip), 10)[:, None]
    return rgb


# ---------------------------------------------------------------------------
# Roof tar: 128x128 near-black with gravel speckle and seams.
# ---------------------------------------------------------------------------
def roof_tar(rng: np.random.Generator):
    size = 128
    base = np.array([34, 33, 32], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 10)
    yy, xx = grid(size)
    seam = (yy % 64 < 2)
    rgb[seam] = base + 90  # flat, lighter strip overlap: clear step, stays well under 0.95 lum
    return rgb


# ---------------------------------------------------------------------------
# Window frame: 128x128, cream frame + sill, dark glass with a reflection streak and mullion.
# ---------------------------------------------------------------------------
def window_frame(rng: np.random.Generator):
    size = 128
    rgb = np.tile(np.array([214, 204, 176], float), (size, size, 1))  # cream/stone frame
    yy, xx = grid(size)
    frame_w = 10
    glass = (yy >= frame_w) & (yy < size - frame_w - 14) & (xx >= frame_w) & (xx < size - frame_w)
    sill = (yy >= size - frame_w - 14) & (yy < size - frame_w)
    glass_rgb = np.array([26, 32, 44], float)
    sill_rgb = np.array([198, 188, 162], float)
    for c in range(3):
        rgb[..., c] = np.where(glass, glass_rgb[c], rgb[..., c])
        rgb[..., c] = np.where(sill, sill_rgb[c], rgb[..., c])
    # mullion: vertical bar splitting the glass
    mullion = glass & (np.abs(xx - size // 2) < 3)
    for c in range(3):
        rgb[..., c] = np.where(mullion, rgb[..., c] * 0 + 214, rgb[..., c])
    # faint diagonal reflection streak on glass
    streak = glass & (np.abs((xx - yy) - 10) < 4)
    rgb[streak] += 30
    rgb += jitter(rng, (size, size, 1), 4)
    return rgb


# ---------------------------------------------------------------------------
# Door: 128x256 painted wood door with panels and a dark knob.
# ---------------------------------------------------------------------------
def door_wood(rng: np.random.Generator):
    w, h = 128, 256
    yy, xx = np.mgrid[0:h, 0:w]
    base = np.array([112, 82, 72], float)  # painted wood, muted red-brown (kept under the saturation cap)
    rgb = np.tile(base, (h, w, 1))
    rgb += jitter(rng, (h, w, 1), 6)
    # two raised panels with an inset shadow border: flat fills with a crisp 2px line right at
    # each real edge (a wide multiply gradient reads soft to the eye but softens away entirely
    # under the bake's box blur, so the Sobel step never sees it)
    for py0, py1 in ((30, 110), (140, 220)):
        panel = (yy >= py0) & (yy < py1) & (xx >= 16) & (xx < w - 16)
        edge = panel & ((yy < py0 + 2) | (yy >= py1 - 2) | (xx < 18) | (xx >= w - 18))
        rgb[panel] = base + 10
        rgb[edge] = base - 60  # inset shadow, kept off pure black
    # knob
    ky, kx = h // 2, w - 22
    dy, dx = yy - ky, xx - kx
    knob = np.hypot(dy, dx) < 6
    rgb[knob] = np.array([30, 28, 26])
    return rgb


# Yard ground: 128x128 = 2m at 64px/m, matching the curb/roof tile convention. Flat lots and
# empty ground (SURF_DETAIL) pick one of these per lot instead of a flat painted colour.
# ---------------------------------------------------------------------------
def yard_dirt(rng: np.random.Generator):
    """Packed dirt with scattered gravel and a few weeds."""
    size = 128
    base = np.array([116, 100, 78], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 10)
    rgb += (tile_noise(rng, size, 6) * 14 + tile_noise(rng, size, 24) * 7)[..., None]
    yy, xx = grid(size)
    sp = rng.random((size, size))
    rgb[(sp > 0.9) & (sp <= 0.96)] += 22  # pale gravel
    rgb[sp > 0.96] -= 20  # dark stones
    # a few dry cracks
    for _ in range(4):
        y0, x0 = int(rng.integers(0, size)), int(rng.integers(0, size))
        pts = jagged_crack(rng, y0, x0, rng.uniform(14, 30), size, 0.3)
        ink_points(rgb, pts, base - 55)
    # sparse weed tufts: small green-tinted clusters
    for _ in range(10):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        d = wrap_dist(yy, xx, cy, cx, size)
        tuft = d < rng.uniform(1.5, 3.5)
        rgb[tuft] = np.array([84, 96, 58]) + jitter(rng, np.count_nonzero(tuft), 10)[:, None]
    return rgb


def dead_grass(rng: np.random.Generator):
    """Patchy dead grass over dirt: tan/olive mottling with bare patches showing through."""
    size = 128
    base = np.array([138, 126, 76], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 9)
    rgb += (tile_noise(rng, size, 5) * 16 + tile_noise(rng, size, 20) * 8)[..., None]
    mottle = tile_noise(rng, size, 10)
    rgb[mottle > 0.25] += np.array([-6, 10, -18])  # greener, living patches
    bare = mottle < -0.4
    rgb[bare] = np.array([112, 94, 62]) + jitter(rng, np.count_nonzero(bare), 10)[:, None]  # bare dirt
    sp = rng.random((size, size))
    rgb[sp > 0.95] -= 18
    return rgb


def concrete_pad_cracked(rng: np.random.Generator):
    """An old concrete slab pad: pale grey, heavily cracked, stained, moss in the cracks."""
    size = 128
    base = np.array([134, 134, 130], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 9)
    rgb += (tile_noise(rng, size, 8) * 9 + tile_noise(rng, size, 32) * 5)[..., None]
    yy, xx = grid(size)
    sp = rng.random((size, size))
    rgb[sp < 0.08] -= 14
    rgb[sp > 0.93] += 9
    # a lot of settling cracks, some with moss growing in them
    for _ in range(7):
        y0, x0 = int(rng.integers(0, size)), int(rng.integers(0, size))
        pts = jagged_crack(rng, y0, x0, rng.uniform(20, 48), size, 0.4)
        colour = base * 0.65 if rng.random() < 0.6 else np.array([70, 82, 50], float)
        ink_points(rgb, pts, colour)
    # dark stains
    for _ in range(4):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        d = wrap_dist(yy, xx, cy, cx, size)
        rgb -= (np.clip(1 - d / rng.uniform(6, 12), 0, 1) ** 1.6 * 20)[..., None]
    return rgb


# ---------------------------------------------------------------------------
# write all textures
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Fire escape steel: 128x128, old black-green paint over steel, rust in flat blotches where the
# paint has gone, rust bleeding downward in streaks, a few chipped highlights. Bold flat blocks.
# ---------------------------------------------------------------------------
def rusted_steel(rng: np.random.Generator):
    size = 128
    paint = np.array([46, 52, 46], float)
    rust = np.array([118, 64, 36], float)
    rust_dark = np.array([78, 44, 28], float)
    rgb = np.tile(paint, (size, size, 1)) + jitter(rng, (size, size, 1), 6)
    blot = tile_noise(rng, size, 6) + 0.5 * tile_noise(rng, size, 16)
    rgb[blot > 0.55] = rust_dark
    rgb[blot > 0.75] = rust
    # streaks: rust running down from the blotches (v grows downward), a few px wide, wrapping
    streak = tile_noise(rng, (size, size), (2, 24))
    rgb[(streak > 0.55) & (blot > 0.1)] = rust_dark
    yy, xx = grid(size)
    chips = tile_noise(rng, size, 32) > 0.82
    rgb[chips & (blot < 0.3)] = paint + 38
    return rgb



# ---------------------------------------------------------------------------
# Wall variety (2026-12-10): materials so one block reads as buildings put up at different times,
# and so a front can be made of parts (base, body, top band, sides). All 256 px at 64 px/m, tileable.
# ---------------------------------------------------------------------------
def _wrap_noise(rng: np.random.Generator, size: int, cells: int) -> np.ndarray:
    """Smooth 0..1 noise that tiles: bilinear upsample of a cells x cells random grid, wrapped."""
    g = rng.random((cells, cells))
    yy, xx = grid(size)
    fy, fx = yy * cells / size, xx * cells / size
    y0, x0 = fy.astype(int) % cells, fx.astype(int) % cells
    y1, x1 = (y0 + 1) % cells, (x0 + 1) % cells
    ty, tx = fy - np.floor(fy), fx - np.floor(fx)
    ty, tx = ty * ty * (3 - 2 * ty), tx * tx * (3 - 2 * tx)
    a = g[y0, x0] * (1 - tx) + g[y0, x1] * tx
    b = g[y1, x0] * (1 - tx) + g[y1, x1] * tx
    return a * (1 - ty) + b * ty


def brick_sooty(rng: np.random.Generator):
    """Common brick under decades of coal and traffic soot: darker in blotches and long vertical runs."""
    rgb = brick(rng, (124, 66, 52), (70, 40, 34), (120, 112, 100))
    soot = 0.55 * _wrap_noise(rng, 256, 4) + 0.45 * _wrap_noise(rng, 256, 16)
    runs = 0.5 + 0.5 * np.sin(grid(256)[1] / 256 * 2 * np.pi * 9 + 3 * _wrap_noise(rng, 256, 3))
    rgb *= (1.0 - 0.45 * np.clip(soot * 0.8 + runs * 0.3 - 0.25, 0, 1))[..., None]
    return rgb


def brick_painted(rng: np.random.Generator, paint_rgb=(206, 204, 194)):
    """Brick painted over in one flat colour, the paint flaking where the red shows through."""
    under = brick(rng, (150, 70, 58), (90, 48, 42), (170, 160, 144))
    yy, xx = grid(256)
    row = yy // 4
    offset = (row % 2) * 6
    mortar = (yy % 4 == 0) | ((xx + offset) % 13 == 0)
    paint = np.tile(np.array(paint_rgb, float), (256, 256, 1))
    paint[mortar] -= 38  # joints still read through the paint as shadow lines
    paint += jitter(rng, (256, 256, 1), 4)
    # Flaking in small chips, thicker low on the wall where it gets kicked and splashed.
    chips = (_wrap_noise(rng, 256, 32) > 0.83) & (_wrap_noise(rng, 256, 5) > 0.45)
    worn = paint * 0.9 + under * 0.1  # thin spots: paint gone chalky, red ghosting through
    rgb = np.where((_wrap_noise(rng, 256, 9) > 0.7)[..., None], worn, paint)
    return np.where(chips[..., None], under, rgb)


def brick_patched(rng: np.random.Generator):
    """Red brick with a run of later repair brick, a shade off, laid in a stepped patch."""
    rgb = brick(rng, (150, 70, 58), (90, 48, 42), (196, 182, 160))
    repair = brick(np.random.default_rng(99), (132, 78, 66), (84, 52, 44), (176, 170, 160))
    yy, xx = grid(256)
    patch = (_wrap_noise(rng, 256, 3) > 0.62) & ((yy // 4 + xx // 13) % 7 != 0)
    return np.where(patch[..., None], repair, rgb)


def siding_weathered(rng: np.random.Generator):
    """Unpainted wood siding gone silver-grey, with darker rot along some board bottoms."""
    rgb = clapboard(rng, (138, 134, 124))
    grain = 8 * np.sin(grid(256)[1] / 256 * 2 * np.pi * 23 + 4 * _wrap_noise(rng, 256, 8))
    rgb += grain[..., None]
    rot = (_wrap_noise(rng, 256, 6) > 0.7) & ((grid(256)[0] % 10) >= 7)
    rgb[rot] *= 0.7
    return rgb


def plywood(rng: np.random.Generator):
    """Plywood sheets nailed over a vacant front: three sheets across, two up, weathered to grey-tan."""
    yy, xx = grid(256)
    sheet = (yy // 128) * 3 + (xx * 3) // 256
    rgb = np.tile(np.array([164, 140, 104], float), (256, 256, 1))
    tone = (np.sin(sheet * 12.9898) * 43758.5453) % 1.0
    rgb += ((tone - 0.5) * 30)[..., None]
    rgb += (10 * np.sin(xx / 256 * 2 * np.pi * 17 + 6 * _wrap_noise(rng, 256, 5)))[..., None]
    rgb *= (1.0 - 0.3 * _wrap_noise(rng, 256, 6))[..., None]
    seam = ((xx * 3) % 256 < 3) | (yy % 128 < 2)
    rgb[seam] = (78, 66, 52)
    nails = ((xx * 3) % 256 < 6) & ((xx * 3) % 256 >= 3) & (yy % 21 == 10)
    rgb[nails] = (60, 52, 46)
    return rgb + jitter(rng, (256, 256, 1), 4)


def cast_stone(rng: np.random.Generator):
    """Buff cast-stone blocks (0.8 x 0.4 m) for bases, lintels and cornice bands."""
    yy, xx = grid(256)
    bw, bh = 51, 26  # 256 = 5 blocks across, about 10 high
    row = yy // bh
    offset = (row % 2) * 25
    joint = (yy % bh < 2) | ((xx + offset) % bw < 2)
    rgb = np.tile(np.array([182, 172, 150], float), (256, 256, 1))
    bid = row * 101 + (xx + offset) // bw
    rgb += (((np.sin(bid * 12.9898) * 43758.5453) % 1.0 - 0.5) * 16)[..., None]
    rgb *= (1.0 - 0.18 * _wrap_noise(rng, 256, 8))[..., None]
    rgb += jitter(rng, (256, 256, 1), 5)
    rgb[joint] = (118, 110, 96)
    return rgb


def stucco(rng: np.random.Generator):
    """Rough cement stucco, troweled, with hairline cracks and patches a shade off."""
    rgb = np.tile(np.array([176, 166, 146], float), (256, 256, 1))
    rgb += ((_wrap_noise(rng, 256, 32) - 0.5) * 26)[..., None]
    rgb += jitter(rng, (256, 256, 1), 9)
    rgb *= (1.0 - 0.12 * (_wrap_noise(rng, 256, 4) > 0.65))[..., None]
    for _ in range(5):
        pts = jagged_crack(rng, int(rng.integers(0, 256)), int(rng.integers(0, 256)), int(rng.integers(20, 60)), 256)
        ink_points(rgb, pts, (96, 90, 80))
    return rgb


def corrugated(rng: np.random.Generator):
    """Corrugated steel cladding, ribs every 7.6 cm, galvanized grey with rust bleeding down."""
    yy, xx = grid(256)
    rib = np.cos(xx / 256 * 2 * np.pi * 52)  # 52 ribs across 4 m
    rgb = np.tile(np.array([148, 152, 150], float), (256, 256, 1))
    rgb += (rib * 28)[..., None]
    rust = np.clip(_wrap_noise(rng, 256, 6) * 1.6 - 0.75, 0, 1) * (0.6 + 0.4 * _wrap_noise(rng, 256, 24))
    rgb = rgb * (1 - rust[..., None]) + np.array([128, 74, 44], float) * rust[..., None]
    rgb[(yy % 128) < 2] = (70, 72, 70)  # sheet lap every 2 m
    return rgb + jitter(rng, (256, 256, 1), 4)


def roof_gravel(rng: np.random.Generator):
    """Tar-and-gravel roof: grey stones on dark tar."""
    size = 128
    rgb = np.tile(np.array([96, 94, 90], float), (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 26)
    tar = rng.random((size, size)) < 0.18
    rgb[tar] = (40, 39, 38)
    return rgb


def roof_patched(rng: np.random.Generator):
    """Tar roof patched over the years: newer blacker squares on the old sun-greyed sheet."""
    rgb = roof_tar(rng) + 26
    yy, xx = grid(128)
    patch = _wrap_noise(rng, 128, 4) > 0.6
    rgb[patch] = rgb[patch] - 40
    rgb[(xx % 64 < 2) & patch] = 20
    return rgb


def main():
    os.makedirs(OUT, exist_ok=True)

    save('brick_red.png', brick(np.random.default_rng(1), (150, 70, 58), (90, 48, 42), (196, 182, 160)))
    save('brick_brown.png', brick(np.random.default_rng(2), (108, 72, 54), (70, 48, 38), (184, 170, 150)))
    save('clapboard_painted.png', clapboard(np.random.default_rng(3)))
    save('concrete_block.png', block(np.random.default_rng(4), (150, 148, 140), (55, 53, 48)))
    save('sidewalk_slab.png', sidewalk(np.random.default_rng(5)))
    save('asphalt_road.png', asphalt(np.random.default_rng(6), with_lane=False))
    save('asphalt_lane.png', asphalt(np.random.default_rng(6), with_lane=True))  # same base seed as asphalt_road
    save('curb_concrete.png', curb(np.random.default_rng(7)))
    save('curb_side_concrete.png', curb_face(np.random.default_rng(13)))
    save('roof_tar.png', roof_tar(np.random.default_rng(8)))
    save('window_frame.png', window_frame(np.random.default_rng(9)))
    save('door_wood.png', door_wood(np.random.default_rng(10)))
    save('motel_block_painted.png', block(np.random.default_rng(11), (214, 164, 148), (104, 74, 64)))

    # ground surface variety (developer, 2026-12-08): sidewalk, curb, gutter and yard variants,
    # picked per street piece / lot by a stable hash in world_surface.gdshader.
    save('sidewalk_slab_1m.png', sidewalk(np.random.default_rng(14), variant=1))
    save('sidewalk_slab_patched.png', sidewalk(np.random.default_rng(15), variant=2))
    save('curb_granite.png', curb(np.random.default_rng(17), variant=1))
    save('curb_side_painted.png', curb_face(np.random.default_rng(18), variant=1))
    save('gutter_dark.png', gutter_dark(np.random.default_rng(19)))
    save('gutter_cobble.png', gutter_cobble(np.random.default_rng(20)))
    save('yard_dirt.png', yard_dirt(np.random.default_rng(21)))
    save('yard_dead_grass.png', dead_grass(np.random.default_rng(22)))
    save('yard_concrete_pad.png', concrete_pad_cracked(np.random.default_rng(23)))
    save('rusted_steel.png', rusted_steel(np.random.default_rng(24))) # fire escapes, ladders
    # wall variety (2026-12-10): one block, many builders
    save('brick_clinker.png', brick(np.random.default_rng(30), (82, 50, 46), (50, 34, 34), (150, 142, 130)))
    save('brick_buff.png', brick(np.random.default_rng(31), (186, 156, 106), (142, 112, 74), (208, 198, 176)))
    save('brick_sooty.png', brick_sooty(np.random.default_rng(32)))
    save('brick_painted.png', brick_painted(np.random.default_rng(33)))
    save('brick_patched.png', brick_patched(np.random.default_rng(34)))
    save('siding_weathered.png', siding_weathered(np.random.default_rng(35)))
    save('plywood_boarded.png', plywood(np.random.default_rng(36)))
    save('cast_stone.png', cast_stone(np.random.default_rng(37)))
    save('stucco_rough.png', stucco(np.random.default_rng(38)))
    save('block_painted.png', block(np.random.default_rng(39), (120, 138, 118), (70, 80, 68)))
    save('corrugated_metal.png', corrugated(np.random.default_rng(40)))
    save('roof_gravel.png', roof_gravel(np.random.default_rng(41)))
    save('roof_patched.png', roof_patched(np.random.default_rng(42)))

    print(f'wrote {len(os.listdir(OUT))} textures to {OUT}')


if __name__ == '__main__':
    main()
