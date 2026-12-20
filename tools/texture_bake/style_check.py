"""Does a texture match the look (10_art_direction.md, The look: textures)? print_bake.py runs this on
every texture it bakes and records the verdict in baked.json, where game/tests/unit/test_textures.gd
fails any texture that doesn't pass. Measures the source (clean shapes, PS2 size, tiling) and the bake
(ink on real edges, value range, muted colour).

Self-check: python style_check.py
"""
import numpy as np
from PIL import Image

SIZE_PX = (128, 256)          # PS2 textures, before the 2x bake
INK_COVER = (0.01, 0.60)      # share of texels solidly inked: below, edges too soft to ink; above, it's all ink
VALUE_RANGE = (0.03, 0.95)    # 1st and 99th luminance percentiles: no pure black or white
MAX_SATURATION = 0.55         # mean saturation of the bake: muted, like the concepts
SEAM_RATIO = 1.25             # step across the wrap vs the sharpest step inside: above, it shows a seam
ONE_OFF = ('window', 'door', 'sign', 'poster', 'paper', 'decal')  # single pieces, not tiled
STRIPS = ('curb_side',)  # tile along only: the curb face spans the texture's height once
# Flat paint (R4, style fix 6b): prop and furniture sources are painted in flat fills with clustered
# wear, not ramps and noise. Share of neighbouring texel pairs that are identical, and colours per
# 128 x 128 px. The furniture made after the lock measures 0.63 to 0.97 and 6 to 35 colours; the
# street props painted with sine ramps measured 0.00 to 0.02 and 480 to 3,000.
FLAT_PREFIXES = ('prop_', 'furn_')
# Wall textures repainted flat in style fix 6d (author_walls.py); the gate keeps them that way.
FLAT_NAMES = ('brick_sooty.png', 'cast_stone.png', 'siding_weathered.png', 'plywood_boarded.png',
              'corrugated_metal.png')
MIN_FLAT = 0.50
MAX_COLOURS_PER_128 = 64


def _lum(a):
    return (0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]) / 255.0


def flat_share(src):
    """Share of horizontally and vertically neighbouring texel pairs (wrapping) that are identical."""
    a = np.asarray(src.convert('RGB')).astype(np.int16)
    same_x = (a == np.roll(a, -1, 1)).all(-1).mean()
    same_y = (a == np.roll(a, -1, 0)).all(-1).mean()
    return float((same_x + same_y) / 2)


def flat_problems(name, src):
    """The flat-paint gate, for prop and furniture sources only."""
    if not (name.lower().startswith(FLAT_PREFIXES) or name.lower() in FLAT_NAMES):
        return []
    problems = []
    flat = flat_share(src)
    if flat < MIN_FLAT:
        problems.append(f'{flat:.0%} flat texels: paint flat fills with clustered wear, no ramps or noise '
                        f'(at least {MIN_FLAT:.0%})')
    a = np.asarray(src.convert('RGB')).reshape(-1, 3)
    colours = len(np.unique(a, axis=0))
    cap = MAX_COLOURS_PER_128 * max(1.0, src.width * src.height / (128 * 128))
    if colours > cap:
        problems.append(f'{colours} colours: flat paint keeps under {cap:.0f} for this size')
    return problems


def ink_cover(src, p, edge_map, seen=None):
    """Share of texels the bake inks at over 60% of the preset's line strength, from its own edge map.
    seen: for decals, the texels with any alpha; the clear background doesn't count."""
    if p['line'] <= 0:
        return None
    inked = np.clip((edge_map - p['edge']) * 3, 0, 1) > 0.6
    return float(inked[seen].mean()) if seen is not None and seen.any() else float(inked.mean())


def check(name, src, baked, p, edge_map):
    """Problems with one texture, as readable strings; empty when it matches the look."""
    problems = []
    w, h = src.size
    if 'atlas' in name.lower():  # an atlas of 128 px cells, any grid shape: the PS2 rule holds per cell
        w, h = 128, 128
    if not (SIZE_PX[0] <= w <= SIZE_PX[1] and SIZE_PX[0] <= h <= SIZE_PX[1]):
        problems.append(f'{w}x{h} px: PS2 textures are {SIZE_PX[0]} to {SIZE_PX[1]} px')
    seen = np.asarray(baked)[..., 3] > 0 if baked.mode == 'RGBA' else None
    cover = ink_cover(src, p, edge_map, seen)
    if cover is not None and not INK_COVER[0] <= cover <= INK_COVER[1]:
        problems.append(f'{cover:.1%} inked: give mortar, joints, cracks and seams a clear value step '
                        f'so the bake inks them ({INK_COVER[0]:.0%} to {INK_COVER[1]:.0%})')
    b = np.asarray(baked.convert('RGB')).astype(float)
    lo, hi = np.percentile(_lum(b), [1, 99])
    if lo < VALUE_RANGE[0] or hi > VALUE_RANGE[1]:
        problems.append(f'values {lo:.2f} to {hi:.2f}: keep inside {VALUE_RANGE[0]} to {VALUE_RANGE[1]}')
    mx, mn = b.max(-1), b.min(-1)
    sat = float(np.where(mx > 0, (mx - mn) / np.maximum(mx, 1), 0).mean())
    if sat > MAX_SATURATION:
        problems.append(f'saturation {sat:.2f}: muted colours stay under {MAX_SATURATION}')
    if not any(k in name.lower() for k in ONE_OFF):
        s = _lum(np.asarray(src.convert('RGB')).astype(float))
        worst = 0.0
        for axis in ((1,) if any(k in name.lower() for k in STRIPS) else (0, 1)):
            steps = np.abs(np.diff(s, axis=axis)).mean(axis=1 - axis)  # one value per row (or column) pair
            wrap = np.abs(np.take(s, 0, axis) - np.take(s, -1, axis)).mean()
            worst = max(worst, wrap / (steps.max() + 1e-3))
        if worst > SEAM_RATIO:
            problems.append(f'seam at the wrap ({worst:.1f}x the sharpest step inside): make it tile')
    return problems + flat_problems(name, src)


if __name__ == '__main__':
    import print_bake as pb
    # Clean bricks pass; an untiled gradient fails. (Clean PS2: the bake no longer inks, so soft edges pass.)
    a = np.full((128, 128, 3), 150.0); a[..., 1:] = 70
    a[4::16] = 200; a[:, 7::32] = 200
    good = Image.fromarray(a.astype(np.uint8))
    soft = Image.fromarray((150 + (a - 150) * 0.1).astype(np.uint8))
    ramp = Image.fromarray(np.tile(np.linspace(40, 220, 128)[None, :, None], (128, 1, 3)).astype(np.uint8))
    for img, want in ((good, True), (soft, True), (ramp, False)):
        baked, e = pb.bake(img, pb.PRESETS['brick'], 2, with_edges=True)
        probs = check('brick_test.png', img, baked, pb.PRESETS['brick'], e)
        assert (not probs) == want, probs
    # The flat-paint gate: a flat prop fill passes, the same fill under per-texel noise fails.
    rng = np.random.default_rng(1)
    flat = np.full((128, 128, 3), 120, np.uint8)
    noisy = np.clip(flat + rng.integers(-6, 7, flat.shape), 0, 255).astype(np.uint8)
    assert not flat_problems('prop_test.png', Image.fromarray(flat))
    assert len(flat_problems('prop_test.png', Image.fromarray(noisy))) == 2
    assert not flat_problems('brick_test.png', Image.fromarray(noisy))
    print('ok')
