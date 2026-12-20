"""Repaints the pistol's four 64 px textures in flat Clean PS2 paint (style fix 6c, 2026-12-20).

The 2026-12-09 pistol was painted with Gaussian noise and 8 x 8 blotch clouds (74 to 110 colours,
3 to 5% flat texels), the R4 failure the style audit found. Each part now gets one flat base hue
and its own wear cue, in the flat_paint helpers used for the street props:
  slide: black nitrided steel, holster wear as small groups of bare-steel chips and a few scuffs
  frame: black polymer, a few hard scuffs a shade lighter
  grip:  polymer stipple, a regular 2-texel dot lattice in one lighter shade (the cue at 1 m)
  steel: bare parts (barrel hood, trigger blade, slide stop), flat steel with dark pits and bright chips
The glb's UVs are unchanged (box projected at 8 cm per tile, 5 cm on the grip panels), so only the
paint changes. The item scene prop_pistol_a.tscn overrides every surface with the PNGs, and the same
PNGs are written back into the glb's embedded images: Godot extracts those on a reimport
(embedded_image_handling=1), so an old copy left in the glb could come back over the new files.

Usage: python author_items.py   (writes game/assets/models/items/prop_pistol_a_gun_*.png, embeds
them in prop_pistol_a.glb and runs style_check's flat-paint gate on each)
"""
import io
import json
import os
import struct

import numpy as np
from PIL import Image

import style_check
from flat_paint import clusters, fill, wear_groups

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'assets', 'models', 'items')
N = 64


def slide(rng):
    rgb = fill(N, (52, 54, 58))
    wear_groups(rgb, rng, (78, 80, 84), groups=4, per_group=(2, 4), spread=3, cells=(1, 3))
    clusters(rgb, rng, (64, 66, 70), 10, cells=(2, 4))
    return rgb


def frame(rng):
    rgb = fill(N, (36, 36, 37))
    clusters(rgb, rng, (46, 46, 47), 12, cells=(2, 5))
    return rgb


def grip(rng):
    rgb = fill(N, (30, 30, 30))
    # stipple: 2 x 1 raised dots on a 4-texel lattice, every other row offset half a step
    for y in range(0, N, 3):
        off = 2 if (y // 3) % 2 else 0
        for x in range(off, N, 4):
            rgb[y, x % N] = (42, 42, 42)
            rgb[y, (x + 1) % N] = (42, 42, 42)
    clusters(rgb, rng, (24, 24, 24), 6, cells=(2, 4))  # palm grease, darker
    return rgb


def steel(rng):
    rgb = fill(N, (112, 110, 104))
    clusters(rgb, rng, (88, 86, 82), 14, cells=(1, 3))
    clusters(rgb, rng, (138, 136, 130), 8, cells=(1, 2))
    return rgb


def embed(glb_path, pngs):
    """Swap the glb's embedded images (by glTF image name) for new PNG bytes, re-packing the binary
    chunk so every buffer view keeps its 4-byte alignment. Geometry bytes are copied untouched."""
    data = open(glb_path, 'rb').read()
    jlen = struct.unpack('<I', data[12:16])[0]
    doc = json.loads(data[20:20 + jlen])
    bin_start = 20 + jlen + 8
    old = data[bin_start:bin_start + struct.unpack('<I', data[20 + jlen:24 + jlen])[0]]
    swap = {img['bufferView']: pngs[img['name']] for img in doc['images'] if img['name'] in pngs}
    out = bytearray()
    for i, view in sorted(enumerate(doc['bufferViews']), key=lambda iv: iv[1].get('byteOffset', 0)):
        chunk = swap.get(i)
        if chunk is None:
            off = view.get('byteOffset', 0)
            chunk = old[off:off + view['byteLength']]
        out += b'\0' * (-len(out) % 4)
        view['byteOffset'] = len(out)
        view['byteLength'] = len(chunk)
        out += chunk
    out += b'\0' * (-len(out) % 4)
    doc['buffers'][0]['byteLength'] = len(out)
    js = json.dumps(doc, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(glb_path, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, total))
        f.write(struct.pack('<I4s', len(js), b'JSON') + js)
        f.write(struct.pack('<I4s', len(out), b'BIN\0') + out)


def main():
    rng = np.random.default_rng(1203)
    failed = False
    pngs = {}
    for name, fn in (('slide', slide), ('frame', frame), ('grip', grip), ('steel', steel)):
        rgb = fn(rng)
        rgba = np.concatenate([rgb, np.full((N, N, 1), 255.0)], -1)
        img = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), 'RGBA')
        file = f'prop_pistol_a_gun_{name}.png'
        img.save(os.path.join(OUT, file))
        buf = io.BytesIO()
        img.save(buf, 'PNG')
        pngs[f'gun_{name}'] = buf.getvalue()
        problems = style_check.flat_problems(file, img)
        colours = len(np.unique(np.asarray(img.convert('RGB')).reshape(-1, 3), axis=0))
        print(f'{file}: {style_check.flat_share(img):.0%} flat, {colours} colours',
              'OK' if not problems else problems)
        failed = failed or bool(problems)
    embed(os.path.join(OUT, 'prop_pistol_a.glb'), pngs)
    raise SystemExit(1 if failed else 0)


if __name__ == '__main__':
    main()
