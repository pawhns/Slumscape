"""Slumscape texture bake: paints the look into albedo textures at import time.

PS2 textures keep their detail; ink lines go on real edges (mortar, cracks, seams, folds); low-frequency
grime and fine grain are baked in. Skin gets no ink. Port of printBake(noTone) in prototype/index.html.

Usage:
  python print_bake.py                                 # the game: game/assets/textures/src -> game/assets/textures
  python print_bake.py SRC_DIR OUT_DIR                 # preset picked from the file name (see PRESETS)
  python print_bake.py SRC_DIR OUT_DIR --preset brick  # force one preset
Name hints: *_skin*, *_face*, *_head* -> skin; *asphalt*, *road* -> asphalt; *sidewalk*, *concrete* -> sidewalk;
*cloth*, *shirt*, *jeans*, *jacket* -> clothing; the five flat-painted walls (FLAT_WALLS) -> wall; everything else -> default.
"""
import sys, os, argparse, hashlib, json
import numpy as np
from PIL import Image

import style_check
import texel

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
GAME_SRC = os.path.join(ROOT, 'game', 'assets', 'textures', 'src')
GAME_OUT = os.path.join(ROOT, 'game', 'assets', 'textures')
MANIFEST = 'baked.json'  # every baked file with its preset and md5; tests/unit/test_textures.gd checks it


def uniform_filter(a, size, mode='wrap'):
    """3x3 box blur with wrap-around (what scipy.ndimage.uniform_filter did here)."""
    return sum(np.roll(np.roll(a, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9.0


def sobel(a, axis, mode='wrap'):
    """Sobel derivative along axis, smoothed across the other, with wrap-around."""
    d = np.roll(a, -1, axis) - np.roll(a, 1, axis)
    other = 1 - axis
    return np.roll(d, 1, other) + 2.0 * d + np.roll(d, -1, other)

# Clean PS2 (style lock, developer 2026-12-08): no ink on textures, light dirt, faint grain, true colour.
# Lines and grime are no longer the look; readable PS2 texture work is. Grime lives in decals.
PRESETS = {   # line strength, edge threshold, grime, grain, saturation, softening passes
    'default':  dict(line=0.0, edge=0.32, grime=0.10, grain=0.04, sat=1.0, soft=1),
    'brick':    dict(line=0.0, edge=0.32, grime=0.10, grain=0.04, sat=1.0, soft=1),
    'sidewalk': dict(line=0.0, edge=0.36, grime=0.10, grain=0.04, sat=1.0, soft=2),
    'asphalt':  dict(line=0.0, edge=0.25, grime=0.12, grain=0.04, sat=1.0, soft=1),
    'clothing': dict(line=0.0, edge=0.30, grime=0.06, grain=0.03, sat=1.0, soft=1),
    'skin':     dict(line=0.0, edge=0.60, grime=0.03, grain=0.02, sat=1.0, soft=1),
    # Fitted fixtures indoors (enamel, laminate, steel): the soft grime cloud reads as mottled paint on a
    # flat painted door, so it is nearly off; the source paints its dirt as flat blotches where hands and
    # water go. Picked explicitly by the asset's texture script, never by name.
    'interior': dict(line=0.0, edge=0.32, grime=0.01, grain=0.01, sat=1.0, soft=1),
    # Street props (style fix 6b): flat paint baked as painted. Their ground grime and occlusion are
    # vertex colour from the Blender build, so a grime cloud or grain here would only break the flat
    # fills back into noise. Picked explicitly by author_props.py, never by name.
    'prop':     dict(line=0.0, edge=0.32, grime=0.0, grain=0.0, sat=1.0, soft=1),
    # Wall textures repainted in flat paint (style fix 6d, author_walls.py): their soot, stains and rust
    # are painted as flat steps, and the street adds base grime, eave grime and drips in the shader.
    'wall':     dict(line=0.0, edge=0.32, grime=0.0, grain=0.0, sat=1.0, soft=1),
}
FLAT_WALLS = ('brick_sooty', 'cast_stone', 'siding_weathered', 'plywood_boarded', 'corrugated_metal')
INK = np.array([24, 23, 28], float)  # key ink #18171c
HINTS = [(('brick',), 'brick'),  # first: brick_brown would read as an eyebrow
         (('skin', 'face', 'head', 'eye', 'brow', 'lash'), 'skin'), (('asphalt', 'road'), 'asphalt'),
         (('sidewalk', 'gutter', 'curb', 'concrete', 'pavement', 'yard'), 'sidewalk'),
         (('cloth', 'shirt', 'jean', 'jacket', 'hoodie', 'pants', 'tee'), 'clothing')]

def pick(name):
    n = name.lower()
    if os.path.splitext(n)[0] in FLAT_WALLS: return 'wall'
    for keys, p in HINTS:
        if any(k in n for k in keys): return p
    return 'default'

def bake(img, p, scale=2, with_edges=False):
    if scale > 1: img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)   # bake at 2x, like the prototype, so 1-texel mortar survives softening
    a = np.asarray(img.convert('RGBA')).astype(float); rgb, alpha = a[..., :3], a[..., 3:]
    h, w = rgb.shape[:2]
    L = (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255
    B = L.copy()
    for _ in range(p['soft']): B = uniform_filter(B, 3, mode='wrap')            # tile-safe softening for edge decisions
    gx = sobel(B, 1, mode='wrap'); gy = sobel(B, 0, mode='wrap'); e = np.hypot(gx, gy)
    m = rgb.mean(-1, keepdims=True); rgb = m + (rgb - m) * p['sat']
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    gn = 0.5 + 0.5 * np.sin(xx * 19.1 + np.sin(yy * 7.3) * 2.0) * np.sin(yy * 13.7 + np.sin(xx * 5.1) * 2.3)   # tileable grime
    rgb = rgb * (1 - p['grime'] * gn)[..., None] * np.array([1.0, 0.98, 0.95])
    ink = np.clip((e - p['edge']) * 3, 0, 1)[..., None] * p['line']
    rgb = rgb * (1 - ink) + INK * ink
    rng = np.random.default_rng(7); rgb *= (1 - p['grain'] * rng.random((h, w)))[..., None]
    out = Image.fromarray(np.clip(np.concatenate([rgb, alpha], -1), 0, 255).astype(np.uint8), 'RGBA' if img.mode == 'RGBA' else None).convert(img.mode if img.mode in ('RGB', 'RGBA') else 'RGB')
    return (out, e) if with_edges else out

if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('src', nargs='?', default=GAME_SRC); ap.add_argument('out', nargs='?', default=GAME_OUT)
    ap.add_argument('--preset', choices=list(PRESETS)); ap.add_argument('--scale', type=int, default=2)
    a = ap.parse_args(); os.makedirs(a.out, exist_ok=True)
    manifest = {}
    for f in sorted(os.listdir(a.src)):
        if not f.lower().endswith(('.png', '.jpg', '.jpeg', '.tga')): continue
        pr = a.preset or pick(f); im = Image.open(os.path.join(a.src, f))
        name = os.path.splitext(f)[0] + '.png'
        baked, edges = bake(im, PRESETS[pr], a.scale, with_edges=True)
        # Ink is worked out at 2x so thin mortar survives, then the result goes back to the source size
        # with hard pixels: chunky PS2 texels (developer call, 2026-12-08).
        baked = baked.resize(im.size, Image.NEAREST)
        edges = edges[::a.scale, ::a.scale]
        baked.save(os.path.join(a.out, name))
        problems = style_check.check(f, im, baked, PRESETS[pr], edges)
        manifest[name] = {'preset': pr, 'md5': hashlib.md5(open(os.path.join(a.out, name), 'rb').read()).hexdigest(),
                          'style': problems}
        print(f'{f}: {pr}')
        for q in problems:
            print('  OFF STYLE: ' + q)
    json.dump(manifest, open(os.path.join(a.out, MANIFEST), 'w'), indent=1, sort_keys=True)
    if any(m['style'] for m in manifest.values()):
        sys.exit('Some textures are off style; fix their sources (see above).')
    sharp = texel.check_paper() + texel.check_props()
    for q in sharp:
        print('  TOO SHARP: ' + q)
    if sharp:
        sys.exit(f'Some textures are sharper than {texel.MAX_PX_PER_M:.0f} px/m; paint them down with texel.chunky.')
