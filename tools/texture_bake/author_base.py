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
def clapboard(rng: np.random.Generator):
    size = 256
    board_h = 10
    yy, xx = grid(size)
    local_y = yy % board_h
    base = np.array([168, 178, 182], float)  # pale blue-grey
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
# Sidewalk: 256x256 = 4m, 1.5m square slabs with joints and a few cracks/stains.
# ---------------------------------------------------------------------------
def sidewalk(rng: np.random.Generator):
    size = 256
    slab = 96  # 1.5m at 64px/m
    yy, xx = grid(size)
    joint = (yy % slab < 2) | (xx % slab < 2)
    base = np.array([176, 172, 164], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 7)
    joint_rgb = base - 100  # flat, hard-edged: a clear value step for the bake to ink
    for c in range(3):
        rgb[..., c] = np.where(joint, joint_rgb[c], rgb[..., c])
    # cracks: most slabs are uncracked; a cracked slab gets one short jagged crack, roughly
    # joint to joint or dying out mid-slab, never a long line across the whole tile
    crack_rgb = base - 95
    n_cells = (size + slab - 1) // slab
    for row in range(n_cells):
        for col in range(n_cells):
            if rng.random() > 0.3:
                continue
            y_lo, y_hi = row * slab, min((row + 1) * slab, size)
            x_lo, x_hi = col * slab, min((col + 1) * slab, size)
            y0 = rng.integers(y_lo + 4, max(y_lo + 5, y_hi - 4))
            x0 = rng.integers(x_lo + 4, max(x_lo + 5, x_hi - 4))
            length = rng.uniform(20, min(y_hi - y_lo, x_hi - x_lo) - 6)
            pts = jagged_crack(rng, y0, x0, length, size, fork_chance=0.25)
            ink_points(rgb, pts, crack_rgb)
    # stains: soft dark blotches, tileable via wrap distance
    for i in range(3):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        dy = np.minimum(np.abs(yy - cy), size - np.abs(yy - cy))
        dx = np.minimum(np.abs(xx - cx), size - np.abs(xx - cx))
        d = np.hypot(dy, dx)
        r = rng.uniform(10, 20)
        fall = np.clip(1 - d / r, 0, 1) ** 2
        rgb -= (fall * 20)[..., None]
    return rgb


# ---------------------------------------------------------------------------
# Asphalt: 256x256 = 4m, dark grey with aggregate speckle; optional lane dashes.
# ---------------------------------------------------------------------------
def asphalt(rng: np.random.Generator, with_lane: bool):
    size = 256
    base = np.array([66, 65, 68], float)
    rgb = np.tile(base, (size, size, 1))
    speck = jitter(rng, (size, size, 1), 14)
    rgb += speck
    # a couple of darker patch rectangles (repair patches), tiled safely by using wrap indices.
    # flat fill + a 2px-hard rim right at the real edge (edge threshold needs a step; the
    # gentle multiply alone softens away under the bake's box blur)
    yy, xx = grid(size)
    patches = []
    for i in range(2):
        py, px = int(rng.integers(0, size)), int(rng.integers(0, size))
        ph, pw = int(rng.integers(40, 70)), int(rng.integers(50, 90))
        patches.append((py, px, ph, pw))
        dy = (yy - py) % size
        dx = (xx - px) % size
        inside = (dy < ph) & (dx < pw)
        # top/bottom seam only (not a full rectangle outline, so it reads as a repave seam
        # rather than a drawn box); a flat step, since the gentle multiply alone softens away
        # under the bake's box blur. Kept just over the detection threshold (measured directly
        # against print_bake.bake). Dark, like tar-filled seams in the concepts.
        rim = inside & ((dy < 2) | (dy >= ph - 2))
        rgb[inside] *= 0.85
        rgb[rim] = base * 0.15
    # 2-3 short jagged cracks (0.3-1.5m, random walk, not a long drawn line); plus a little
    # ravelling (scattered broken-edge speckle) right next to the patch seams
    for _ in range(int(rng.integers(3, 5))):
        y0, x0 = int(rng.integers(0, size)), int(rng.integers(0, size))
        length = rng.uniform(30, 96)  # 0.3 to 1.5m at 64px/m
        pts = jagged_crack(rng, y0, x0, length, size, fork_chance=0.25)
        ink_points(rgb, pts, base * 0.15)
    for py, px, ph, pw in patches:
        for _ in range(int(rng.integers(12, 20))):
            side = rng.integers(0, 2)
            y0 = (py + (0 if side == 0 else ph)) % size
            x0 = (px + int(rng.integers(0, pw))) % size
            yy0 = (y0 + int(rng.integers(-2, 3))) % size
            xx0 = (x0 + int(rng.integers(-2, 3))) % size
            ink_points(rgb, [(yy0, xx0)], base * 0.15)  # 2x2 blob: a lone pixel softens away under the blur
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
def curb(rng: np.random.Generator):
    size = 128
    base = np.array([188, 184, 172], float)
    rgb = np.tile(base, (size, size, 1))
    rgb += jitter(rng, (size, size, 1), 8)
    yy, xx = grid(size)
    # expansion joint: flat, hard-edged band (2px) so the bake's Sobel step catches it
    joint = (xx % 64 < 2)
    rgb[joint] = base - 100
    for i in range(5):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        dy = np.minimum(np.abs(yy - cy), size - np.abs(yy - cy))
        dx = np.minimum(np.abs(xx - cx), size - np.abs(xx - cx))
        r = rng.uniform(3, 7)
        chip = np.hypot(dy, dx) < r
        rim = (np.hypot(dy, dx) >= r) & (np.hypot(dy, dx) < r + 1.5)
        rgb[chip] *= 0.85
        rgb[rim] = base - 90  # flat rim shadow: clear step at the chip's real edge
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
        rgb[edge] = base - 85
    # knob
    ky, kx = h // 2, w - 22
    dy, dx = yy - ky, xx - kx
    knob = np.hypot(dy, dx) < 6
    rgb[knob] = np.array([30, 28, 26])
    return rgb


# ---------------------------------------------------------------------------
# write all textures
# ---------------------------------------------------------------------------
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
    save('roof_tar.png', roof_tar(np.random.default_rng(8)))
    save('window_frame.png', window_frame(np.random.default_rng(9)))
    save('door_wood.png', door_wood(np.random.default_rng(10)))
    save('motel_block_painted.png', block(np.random.default_rng(11), (214, 164, 148), (104, 74, 64)))

    print(f'wrote {len(os.listdir(OUT))} textures to {OUT}')


if __name__ == '__main__':
    main()
