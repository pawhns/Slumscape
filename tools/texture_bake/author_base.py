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
    # shadow line under each board (bottom couple of rows)
    shadow = local_y >= board_h - 2
    rgb[shadow] *= 0.78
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
    mortar = (local_y < 1) | (local_x < 1)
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
    joint_rgb = np.array([140, 136, 128], float)
    for c in range(3):
        rgb[..., c] = np.where(joint, joint_rgb[c], rgb[..., c])
    # cracks: a few thin wandering lines, drawn with wrap so they tile
    for i in range(4):
        y0 = int(rng.integers(0, size))
        x = np.arange(size)
        wander = (8 * np.sin(x / size * 4 * np.pi + i * 2.1)).astype(int)
        ys = (y0 + wander) % size
        rgb[ys, x] *= 0.75
        rgb[(ys + 1) % size, x] *= 0.88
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
    base = np.array([58, 57, 60], float)
    rgb = np.tile(base, (size, size, 1))
    speck = jitter(rng, (size, size, 1), 14)
    rgb += speck
    # a couple of darker patch rectangles (repair patches), tiled safely by using wrap indices
    yy, xx = grid(size)
    for i in range(2):
        py, px = rng.integers(0, size), rng.integers(0, size)
        ph, pw = rng.integers(40, 70), rng.integers(50, 90)
        dy = (yy - py) % size
        dx = (xx - px) % size
        inside = (dy < ph) & (dx < pw)
        rgb[inside] *= 0.85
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
    for i in range(5):
        cy, cx = rng.integers(0, size), rng.integers(0, size)
        dy = np.minimum(np.abs(yy - cy), size - np.abs(yy - cy))
        dx = np.minimum(np.abs(xx - cx), size - np.abs(xx - cx))
        chip = (np.hypot(dy, dx) < rng.uniform(3, 7))
        rgb[chip] *= 0.8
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
    seam = (yy % 64 < 1)
    rgb[seam] *= 1.3  # seam reads slightly lighter (tar strip overlap)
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
    base = np.array([96, 48, 40], float)  # painted wood, muted red-brown
    rgb = np.tile(base, (h, w, 1))
    rgb += jitter(rng, (h, w, 1), 6)
    # two raised panels with inset shadow border
    for py0, py1 in ((30, 110), (140, 220)):
        panel = (yy >= py0) & (yy < py1) & (xx >= 16) & (xx < w - 16)
        border = panel & ((yy < py0 + 6) | (yy >= py1 - 6) | (xx < 22) | (xx >= w - 22))
        for c in range(3):
            rgb[..., c] = np.where(panel, rgb[..., c] * 1.05, rgb[..., c])
            rgb[..., c] = np.where(border, rgb[..., c] * 0.8, rgb[..., c])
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
    save('concrete_block.png', block(np.random.default_rng(4), (150, 148, 140), (120, 118, 112)))
    save('sidewalk_slab.png', sidewalk(np.random.default_rng(5)))
    save('asphalt_road.png', asphalt(np.random.default_rng(6), with_lane=False))
    save('asphalt_lane.png', asphalt(np.random.default_rng(6), with_lane=True))  # same base seed as asphalt_road
    save('curb_concrete.png', curb(np.random.default_rng(7)))
    save('roof_tar.png', roof_tar(np.random.default_rng(8)))
    save('window_frame.png', window_frame(np.random.default_rng(9)))
    save('door_wood.png', door_wood(np.random.default_rng(10)))
    save('motel_block_painted.png', block(np.random.default_rng(11), (214, 164, 148), (196, 148, 134)))

    print(f'wrote {len(os.listdir(OUT))} textures to {OUT}')


if __name__ == '__main__':
    main()
