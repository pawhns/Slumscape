"""Texel density for the Clean PS2 look (10_art_direction.md): the world is projected at 64 px per
metre, so nothing on it may be sharper than MAX_PX_PER_M, or it reads high-res beside the walls.

A small object keeps its 128 px texture (the style gate's size rule) but is painted in coarser
blocks: chunky() pixelates it to a target density with flat colours, and effective_px() measures
the result by counting how often neighbouring columns and rows differ, which also sees the uneven
blocks a non-integer scale leaves.

Run as a script, it checks every paper cell (metres from paper_index.json) and every prop texture
(native px/m measured from its UVs, in props_src/texel.json) and exits non-zero on any failure.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

MAX_PX_PER_M = 128.0  # twice the world's 64 px/m: room for a bold headline, no fine print

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, '..', '..', 'game', 'assets', 'textures')


def chunky(img, px_w, px_h, colors=8):
    """img pixelated to px_w x px_h blocks of flat paint, scaled back to its own size (nearest)."""
    px_w, px_h = max(2, int(px_w)), max(2, int(px_h))
    small = img.convert('RGBA').resize((px_w, px_h), Image.BOX)
    a = np.array(small)
    alpha = np.where(a[:, :, 3] >= 128, 255, 0).astype(np.uint8)
    rgb = Image.fromarray(a[:, :, :3], 'RGB').quantize(colors, method=Image.Quantize.MEDIANCUT).convert('RGB')
    # Flat paint picks the extremes of what it averages: keep them inside the style gate's value range.
    out = np.dstack([(9 + np.array(rgb).astype(np.float32) * (231 - 9) / 255).astype(np.uint8), alpha])
    return Image.fromarray(out, 'RGBA').resize(img.size, Image.NEAREST)


def effective_px(arr):
    """(columns, rows) of distinct texels: 1 + the count of neighbours that differ, per axis."""
    a = arr.astype(np.int16)
    cols = 1 + int(np.any(a[:, 1:] != a[:, :-1], axis=tuple(i for i in range(a.ndim) if i != 1)).sum())
    rows = 1 + int(np.any(a[1:] != a[:-1], axis=tuple(range(1, a.ndim))).sum())
    return cols, rows


def check_paper():
    bad = []
    index = json.load(open(os.path.join(TEX, 'paper_index.json')))
    for name, entry in index.items():
        sheet = np.array(Image.open(os.path.join(TEX, 'src', name)).convert('RGBA'))
        n = sheet.shape[0] // 4
        for c in entry['cells']:
            cell = sheet[c['row'] * n:(c['row'] + 1) * n, c['col'] * n:(c['col'] + 1) * n]
            cw, ch = effective_px(cell)
            d = max(cw / c['width_m'], ch / c['height_m'])
            if d > MAX_PX_PER_M + 1:
                bad.append(f"{name} {c['kind']} r{c['row']}c{c['col']}: {d:.0f} px/m")
    return bad


def check_props():
    bad = []
    path = os.path.join(TEX, 'props_src', 'texel.json')
    if not os.path.exists(path):
        return ['props_src/texel.json missing: measure each prop texture\'s native px/m from its UVs']
    for name, native in json.load(open(path)).items():
        img = np.array(Image.open(os.path.join(TEX, 'props_src', name)).convert('RGBA'))
        cw, ch = effective_px(img)
        d = native * max(cw / img.shape[1], ch / img.shape[0])
        if d > MAX_PX_PER_M + 1:
            bad.append(f'{name}: {d:.0f} px/m')
    return bad


def _self_check():
    img = Image.fromarray((np.random.default_rng(1).random((128, 128, 4)) * 255).astype(np.uint8), 'RGBA')
    assert effective_px(np.array(img)) == (128, 128)
    cw, ch = effective_px(np.array(chunky(img, 26, 37)))
    assert cw <= 26 and ch <= 37, (cw, ch)


if __name__ == '__main__':
    _self_check()
    problems = check_paper() + check_props()
    for p in problems:
        print('TOO SHARP', p)
    print(f'texel check: {len(problems)} over {MAX_PX_PER_M:.0f} px/m')
    sys.exit(1 if problems else 0)
