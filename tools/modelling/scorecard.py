"""Scorecard for models: one row per review round in docs/modelling/scorecard.csv, so we can see
whether the modeller is getting better (fewer rounds to approval, fewer assets over budget, fewer
texture failures). The modeller agent (.claude/agents/modeller.md) adds a row after every round.

  python tools/modelling/scorecard.py add --asset prop_hydrant_a --class "Medium prop" --tris 640 \
      --round 2 --verdict revise --textures prop_hydrant_a.png --notes "nozzles too thin"
  python tools/modelling/scorecard.py report
  python tools/modelling/scorecard.py selftest

Budgets come from the "Asset budgets" table in docs/bible/10_art_direction.md, so the bible stays
the only place they live. Texel density and style_check results are read from the prop texture
records (props_src/texel.json, props/baked.json) when the textures are listed there; otherwise
pass --texel and leave style blank.
"""
import argparse
import csv
import datetime
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
BIBLE = os.path.join(ROOT, 'docs', 'bible', '10_art_direction.md')
CARD = os.path.join(ROOT, 'docs', 'modelling', 'scorecard.csv')
TEX = os.path.join(ROOT, 'game', 'assets', 'textures')
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))

FIELDS = ['date', 'asset', 'class', 'round', 'verdict', 'tris', 'budget', 'tris_ok',
          'texel_max', 'texel_ok', 'style_ok', 'notes']
VERDICTS = ('approved', 'revise', 'rejected')
MAX_PX_PER_M = 128.0  # texel.py's cap; read from there when it imports


def budgets(text=None):
    """{asset class: (low, high) triangles} from the bible's Asset budgets table."""
    text = text if text is not None else open(BIBLE, encoding='utf-8').read()
    section = text.split('### Asset budgets', 1)[1].split('\n#', 1)[0]
    out = {}
    for line in section.splitlines():
        cells = [c.strip() for c in line.strip().strip('|').split('|')]
        if len(cells) < 2 or cells[0] in ('Asset class', '') or set(cells[0]) <= set('- '):
            continue
        nums = [int(n.replace(',', '')) for n in re.findall(r'\d[\d,]*', cells[1])]
        if nums:
            out[cells[0]] = (nums[0], nums[-1])
    return out


def texture_stats(names):
    """(worst px/m, style passed) for prop textures, None where a texture has no record."""
    cap = MAX_PX_PER_M
    try:
        import numpy as np
        from PIL import Image
        import texel
        cap = texel.MAX_PX_PER_M
    except ImportError:
        texel = None
    native_path = os.path.join(TEX, 'props_src', 'texel.json')
    baked_path = os.path.join(TEX, 'props', 'baked.json')
    native = json.load(open(native_path)) if os.path.exists(native_path) else {}
    baked = json.load(open(baked_path)) if os.path.exists(baked_path) else {}
    worst, style = None, None
    for n in names:
        if n in native:
            d = native[n]
            src = os.path.join(TEX, 'props_src', n)
            if texel and os.path.exists(src):  # same measure as texel.check_props()
                try:
                    img = np.array(Image.open(src).convert('RGBA'))
                except OSError:  # an LFS pointer, not pulled: fall back to the native density
                    img = None
                if img is not None:
                    cw, ch = texel.effective_px(img)
                    d = native[n] * max(cw / img.shape[1], ch / img.shape[0])
            worst = d if worst is None else max(worst, d)
        if n in baked:
            ok = not baked[n].get('style')
            style = ok if style is None else (style and ok)
    return worst, style, cap


def row_for(a, table):
    if a.asset_class not in table:
        sys.exit(f'unknown class "{a.asset_class}": one of {", ".join(table)}')
    lo, hi = table[a.asset_class]
    worst, style, cap = texture_stats(a.textures or [])
    if a.texel is not None:
        worst = a.texel
    return {
        'date': a.date or datetime.date.today().isoformat(),
        'asset': a.asset, 'class': a.asset_class, 'round': a.round, 'verdict': a.verdict,
        'tris': a.tris, 'budget': f'{lo}-{hi}', 'tris_ok': 'yes' if a.tris <= hi else 'no',
        'texel_max': '' if worst is None else f'{worst:.0f}',
        'texel_ok': '' if worst is None else ('yes' if worst <= cap + 1 else 'no'),
        'style_ok': '' if style is None else ('yes' if style else 'no'),
        'notes': a.notes or '',
    }


def load(path=CARD):
    if not os.path.exists(path):
        return []
    return list(csv.DictReader(open(path, newline='', encoding='utf-8')))


def append(row, path=CARD):
    new = not os.path.exists(path)
    with open(path, 'a', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, FIELDS)
        if new:
            w.writeheader()
        w.writerow(row)


def summary(rows):
    """Per asset: rounds to approval and its last state; overall and by month, the trend."""
    assets = {}
    for r in rows:
        assets.setdefault(r['asset'], []).append(r)
    lines, by_month = [], {}
    for name, rs in assets.items():
        last = rs[-1]
        done = next((r for r in rs if r['verdict'] == 'approved'), None)
        rounds = int(done['round']) if done else None
        state = f'approved in {rounds}' if done else f'{last["verdict"]} after round {last["round"]}'
        flags = [k for k in ('tris_ok', 'texel_ok', 'style_ok') if last[k] == 'no']
        lines.append(f'  {name:28} {last["class"]:14} {last["tris"]:>5} tris ({last["budget"]})  '
                     f'{state}{"  FAIL " + ", ".join(flags) if flags else ""}')
        if done:
            by_month.setdefault(done['date'][:7], []).append(rounds)
    approved = [n for ms in by_month.values() for n in ms]
    out = [f'{len(assets)} assets, {len(approved)} approved, {len(rows)} review rounds logged'] + lines
    if approved:
        first = sum(1 for n in approved if n == 1)
        out.append(f'rounds to approval: mean {sum(approved) / len(approved):.1f}, '
                   f'first-round approvals {first}/{len(approved)}')
        for m in sorted(by_month):
            ms = by_month[m]
            out.append(f'  {m}: {len(ms)} approved, mean {sum(ms) / len(ms):.1f} rounds')
    over = sum(1 for r in rows if r['tris_ok'] == 'no')
    out.append(f'rounds over the triangle budget: {over}/{len(rows)}')
    return '\n'.join(out)


def selftest():
    table = budgets('### Asset budgets\n\n| Asset class | Triangles | Texture | Notes |\n| --- | --- | --- | --- |\n'
                    '| Small prop | 50 to 300 | 64 px | |\n| First-person arms | 3,000 | 256 px | |\n\n### Next\n')
    assert table == {'Small prop': (50, 300), 'First-person arms': (3000, 3000)}, table
    assert 'Medium prop' in budgets(), 'bible table not found'
    rows = [{'date': '2026-12-09', 'asset': 'a', 'class': 'Small prop', 'round': '1', 'verdict': 'revise',
             'tris': '400', 'budget': '50-300', 'tris_ok': 'no', 'texel_max': '', 'texel_ok': '',
             'style_ok': '', 'notes': ''}]
    rows.append(dict(rows[0], round='2', verdict='approved', tris='280', tris_ok='yes'))
    s = summary(rows)
    assert 'approved in 2' in s and 'over the triangle budget: 1/2' in s, s
    print('ok')


def main():
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = p.add_subparsers(dest='cmd', required=True)
    a = sub.add_parser('add')
    a.add_argument('--asset', required=True)
    a.add_argument('--class', dest='asset_class', required=True, help='a row of the bible budgets table')
    a.add_argument('--tris', type=int, required=True)
    a.add_argument('--round', type=int, required=True)
    a.add_argument('--verdict', choices=VERDICTS, required=True, help="the developer's word, never a guess")
    a.add_argument('--textures', nargs='*', help='texture file names, as in props_src/')
    a.add_argument('--texel', type=float, help='worst px/m, when the textures have no texel.json record')
    a.add_argument('--notes')
    a.add_argument('--date', help='YYYY-MM-DD, default today')
    sub.add_parser('report')
    sub.add_parser('selftest')
    args = p.parse_args()
    if args.cmd == 'selftest':
        selftest()
    elif args.cmd == 'report':
        print(summary(load()) if load() else 'no rounds logged yet')
    else:
        row = row_for(args, budgets())
        append(row)
        print(', '.join(f'{k}={v}' for k, v in row.items() if v != ''))


if __name__ == '__main__':
    main()
