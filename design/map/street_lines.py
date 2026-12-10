"""Straight streets from the drawn map: the street mask thinned to centre lines, traced between
junctions, straightened (Douglas-Peucker) and given one width each, the median of what was drawn.
streets_v2.py builds the street field from these segments, so curbs run straight and meet at clean
corners instead of following every pixel of the drawing. Plazas and other wide open ground keep
their drawn shape. numpy only.

Self-check: python street_lines.py
"""
from collections import deque

import numpy as np

SIMPLIFY_PX = 2.0  # a hand-drawn edge wobbles about a pixel; real bends are bigger than this
SPUR_PX = 6  # a dead end this much longer than the street is wide is a real street
HOLE_PX = 60  # marks drawn inside a street read as holes; filled so the centre line doesn't loop round them
WIDE_PX = 9  # half-width past which ground is a plaza or apron, not a street (about 27 m across)
N8 = [(-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1), (1, 0), (1, -1), (0, -1)]  # clockwise from top-left


def _shift(a: np.ndarray, dy: int, dx: int) -> np.ndarray:
    out = np.zeros_like(a)
    h, w = a.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def _erode(m: np.ndarray) -> np.ndarray:
    return m & _shift(m, 1, 0) & _shift(m, -1, 0) & _shift(m, 0, 1) & _shift(m, 0, -1)


def _dilate(m: np.ndarray) -> np.ndarray:
    return m | _shift(m, 1, 0) | _shift(m, -1, 0) | _shift(m, 0, 1) | _shift(m, 0, -1)


def depth(mask: np.ndarray) -> np.ndarray:
    """Erosions each street pixel survives: about its distance from the street's edge, in px."""
    d = np.zeros(mask.shape, np.int32)
    e = mask.copy()
    while e.any():
        d += e
        e = _erode(e)
    return d


def wide(mask: np.ndarray) -> np.ndarray:
    """Ground too wide to be a street (opening by WIDE_PX)."""
    m = mask.copy()
    for _ in range(WIDE_PX):
        m = _erode(m)
    for _ in range(WIDE_PX):
        m = _dilate(m)
    return m & mask


def skeleton(mask: np.ndarray) -> np.ndarray:
    """Zhang-Suen thinning."""
    s = mask.copy()
    while True:
        changed = False
        for step in (0, 1):
            n = [_shift(s, -dy, -dx) for dy, dx in N8]  # n[k] = neighbour k of each pixel
            p2, p3, p4, p5, p6, p7, p8, p9 = n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[0]
            ring = [p2, p3, p4, p5, p6, p7, p8, p9, p2]
            b = sum(x.astype(np.int8) for x in ring[:8])
            a = sum((~ring[k] & ring[k + 1]).astype(np.int8) for k in range(8))
            if step == 0:
                c = ~(p2 & p4 & p6) & ~(p4 & p6 & p8)
            else:
                c = ~(p2 & p4 & p8) & ~(p2 & p6 & p8)
            kill = s & (b >= 2) & (b <= 6) & (a == 1) & c
            if kill.any():
                s &= ~kill
                changed = True
        if not changed:
            return s


def prune(sk: np.ndarray, dep: np.ndarray) -> np.ndarray:
    """Cuts the side branches thinning grows off noisy edges: a dead end shorter than about the
    street's width where it joins. Real dead-end streets are longer and stay."""
    sk = sk.copy()
    h, w = sk.shape
    for _ in range(4):
        nb = sum(_shift(sk, -dy, -dx).astype(np.int8) for dy, dx in N8)
        cut = False
        for y, x in zip(*np.nonzero(sk & (nb == 1))):
            path, prev, cur = [(y, x)], None, (y, x)
            while True:
                nxt = [(cur[0] + dy, cur[1] + dx) for dy, dx in N8
                       if 0 <= cur[0] + dy < h and 0 <= cur[1] + dx < w and sk[cur[0] + dy, cur[1] + dx]
                       and (cur[0] + dy, cur[1] + dx) != prev and (cur[0] + dy, cur[1] + dx) not in path]
                if len(nxt) != 1 or nb[nxt[0]] > 2:
                    end = nxt[0] if len(nxt) == 1 else None
                    break
                prev, cur = cur, nxt[0]
                path.append(cur)
            if end is not None and len(path) < 2 * dep[end] + SPUR_PX:
                for q in path:
                    sk[q] = False
                cut = True
        if not cut:
            break
    return sk


def _simplify(pts: list, tol: float) -> list:
    if len(pts) < 3:
        return pts
    a, b = np.array(pts[0], float), np.array(pts[-1], float)
    ab = b - a
    l2 = float(ab @ ab)
    best, idx = -1.0, 0
    for i in range(1, len(pts) - 1):
        p = np.array(pts[i], float)
        t = 0.0 if l2 == 0 else max(0.0, min(1.0, float((p - a) @ ab) / l2))
        d = float(np.linalg.norm(p - (a + ab * t)))
        if d > best:
            best, idx = d, i
    if best <= tol:
        return [pts[0], pts[-1]]
    return _simplify(pts[:idx + 1], tol)[:-1] + _simplify(pts[idx:], tol)


def trace(mask: np.ndarray, simplify_px: float = SIMPLIFY_PX) -> list:
    """Centre-line segments [(x0, y0, x1, y1, half_px)], in map px (pixel centres at +0.5)."""
    from lots_v2 import label
    lab, n = label(~mask)
    sizes = np.bincount(lab.ravel(), minlength=n + 1)
    sizes[0] = HOLE_PX + 1
    mask = mask | (sizes[lab] <= HOLE_PX)
    # One-pixel opening: the map's + marks and edge flecks touching a street are thinner than any street.
    mask = _dilate(_erode(mask))
    dep = depth(mask)
    sk = prune(skeleton(mask), dep)
    h, w = sk.shape
    nb = sum(_shift(sk, -dy, -dx).astype(np.int8) for dy, dx in N8)
    node = sk & (nb != 2)
    # Each junction's pixels become one point, their centroid, so streets meet at one place.
    centre: dict = {}
    seen = np.zeros_like(node)
    for y, x in zip(*np.nonzero(node)):
        if seen[y, x] or nb[y, x] < 3:
            continue
        cl, q = [], deque([(y, x)])
        seen[y, x] = True
        while q:
            cy, cx = q.popleft()
            cl.append((cy, cx))
            for dy, dx in N8:
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and node[ny, nx] and not seen[ny, nx] and nb[ny, nx] >= 3:
                    seen[ny, nx] = True
                    q.append((ny, nx))
        c = (sum(p[1] for p in cl) / len(cl), sum(p[0] for p in cl) / len(cl))
        for p in cl:
            centre[p] = c
    used = set()
    chains = []
    starts = [tuple(p) for p in zip(*np.nonzero(node))]
    for s in starts:
        for dy, dx in N8:
            n = (s[0] + dy, s[1] + dx)
            if not (0 <= n[0] < h and 0 <= n[1] < w) or not sk[n] or frozenset((s, n)) in used:
                continue
            chain = [s]
            prev, cur = s, n
            used.add(frozenset((s, n)))
            while True:
                chain.append(cur)
                if node[cur]:
                    break
                nxt = None
                for ey, ex in N8:
                    c2 = (cur[0] + ey, cur[1] + ex)
                    if c2 != prev and 0 <= c2[0] < h and 0 <= c2[1] < w and sk[c2] and frozenset((cur, c2)) not in used:
                        nxt = c2
                        break
                if nxt is None:
                    break
                used.add(frozenset((cur, nxt)))
                prev, cur = cur, nxt
            chains.append(chain)
    # Width from each street's own run, not from inside the junctions at its ends; a link too short
    # to have a run takes the width of the streets meeting at its ends.
    halves: list = []
    at_node: dict = {}
    for chain in chains:
        run = [p for i, p in enumerate(chain) if i > dep[chain[0]] and len(chain) - 1 - i > dep[chain[-1]]]
        hv = float(np.median([dep[p] for p in run])) - 0.75 if run else None
        halves.append(hv)
        if hv is not None:
            for end in (chain[0], chain[-1]):
                at_node.setdefault(centre.get(end, end), []).append(hv)
    degree: dict = {}
    for chain in chains:
        if not all(p in centre for p in chain):
            for end in (centre.get(chain[0], chain[0]), centre.get(chain[-1], chain[-1])):
                degree[end] = degree.get(end, 0) + 1
    segs = []
    for chain, half in zip(chains, halves):
        if all(p in centre for p in chain):
            continue  # inside one junction
        if half is None:
            near = at_node.get(centre.get(chain[0], chain[0]), []) + at_node.get(centre.get(chain[-1], chain[-1]), [])
            half = float(np.median(near)) if near else float(np.median([dep[p] for p in chain])) - 0.75
        ends = (centre.get(chain[0], chain[0]), centre.get(chain[-1], chain[-1]))
        short = len(chain) < 2 * half + SPUR_PX
        if short and (min(degree.get(e, 0) for e in ends) <= 1 or ends[0] == ends[1]):
            continue  # a stub, or a little loop round a fleck: not a street
        pts = [(c[0] + 0.5, c[1] + 0.5) for c in (centre.get(p, (p[1], p[0])) for p in chain)]
        pts = _simplify(pts, simplify_px)
        for a, b in zip(pts, pts[1:]):
            segs.append((a[0], a[1], b[0], b[1], max(half, 0.0)))
    return segs


def dead_end_caps(mask: np.ndarray, segs: list) -> list:
    """Short extra segments reaching a real dead-end tip that trace()'s noise pruning cut short of
    the drawn street: walks each true tip of the unpruned skeleton inward along its own branch to
    the point prune() actually cut, so a nearby unrelated street can never be mistaken for the
    missing stub. A cut of SPUR_PX or less is left alone: at that length it is the pixel noise
    prune() is meant to remove, not a real street end. For the curb only (street_field.png), never
    for lot placement, so no building moves."""
    from lots_v2 import label
    lab, n = label(~mask)
    sizes = np.bincount(lab.ravel(), minlength=n + 1)
    sizes[0] = HOLE_PX + 1
    m = mask | (sizes[lab] <= HOLE_PX)
    m = _dilate(_erode(m))
    dep = depth(m)
    sk_pre = skeleton(m)  # unpruned: every true tip of the drawn street network, noise included
    sk = prune(sk_pre, dep)
    h, w = sk_pre.shape
    nb_pre = sum(_shift(sk_pre, -dy, -dx).astype(np.int8) for dy, dx in N8)
    tips = list(zip(*np.nonzero(sk_pre & (nb_pre == 1))))
    if not segs:
        return []
    a = np.array([[s[0], s[1]] for s in segs])
    b = np.array([[s[2], s[3]] for s in segs])
    halves = np.array([s[4] for s in segs])
    ab = b - a
    l2 = (ab * ab).sum(axis=1)
    l2[l2 == 0.0] = 1e-9

    def nearest_seg(p: np.ndarray):
        t = np.clip(((p - a) * ab).sum(axis=1) / l2, 0.0, 1.0)
        q = a + ab * t[:, None]
        d = np.hypot(*(p - q).T)
        i = int(np.argmin(d))
        return float(d[i]), halves[i]

    caps = []
    for ty, tx in tips:
        if sk[ty, tx]:
            continue  # trace() itself reaches this tip; nothing to add
        path, prev, cur = [(ty, tx)], None, (ty, tx)
        while True:
            nxt = [(cur[0] + dy, cur[1] + dx) for dy, dx in N8
                   if 0 <= cur[0] + dy < h and 0 <= cur[1] + dx < w and sk_pre[cur[0] + dy, cur[1] + dx]
                   and (cur[0] + dy, cur[1] + dx) != prev]
            if len(nxt) != 1:
                break
            prev, cur = cur, nxt[0]
            path.append(cur)
            if sk[cur]:
                break
        if not sk[cur] or len(path) <= SPUR_PX:
            continue  # ran into another noise branch, or too short to be a real street end
        tip = np.array([tx + 0.5, ty + 0.5])
        anchor = np.array([cur[1] + 0.5, cur[0] + 0.5])
        gap_d, half = nearest_seg(anchor)
        if gap_d < SPUR_PX:  # anchor really is on a traced segment, as expected
            caps.append((anchor[0], anchor[1], tip[0], tip[1], half))
    return caps


def even_widths(segs: list, min_dot: float = 0.7) -> list:
    """One width per street: trace() measures each short piece's half-width from the drawing,
    which steps a whole pixel (1.5 m) between neighbours and makes the curb wobble. Pieces that
    continue each other (an endpoint shared by exactly two, turning less than acos(min_dot)) form
    one street and all take its length-weighted median half-width."""
    parent = list(range(len(segs)))

    def find(i: int) -> int:
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    ends: dict = {}
    for i, (x0, y0, x1, y1, _h) in enumerate(segs):
        ends.setdefault((round(x0, 1), round(y0, 1)), []).append(i)
        ends.setdefault((round(x1, 1), round(y1, 1)), []).append(i)
    for (px, py), ids in ends.items():
        if len(ids) != 2:
            continue
        dirs = []
        for i in ids:
            x0, y0, x1, y1, _h = segs[i]
            d = np.array([x1 - x0, y1 - y0]) if (round(x0, 1), round(y0, 1)) == (px, py) else np.array([x0 - x1, y0 - y1])
            dirs.append(d / (np.hypot(*d) or 1.0))
        if -float(dirs[0] @ dirs[1]) >= min_dot:  # pointing away from the node: straight on is -1
            parent[find(ids[0])] = find(ids[1])
    groups: dict = {}
    for i in range(len(segs)):
        groups.setdefault(find(i), []).append(i)
    out = [list(sg) for sg in segs]
    for ids in groups.values():
        hs = np.array([segs[i][4] for i in ids])
        ls = np.array([np.hypot(segs[i][2] - segs[i][0], segs[i][3] - segs[i][1]) for i in ids])
        order = np.argsort(hs)
        cum = np.cumsum(ls[order])
        med = float(hs[order][np.searchsorted(cum, cum[-1] * 0.5)])
        for i in ids:
            out[i][4] = med
    return [tuple(o) for o in out]


def field(segs: list, xs: np.ndarray, zs: np.ndarray, m_per_px: float, reach_m: float,
          road_m: float = 0.0, line_m: float = 0.0, max_half_m: float = 0.0) -> np.ndarray:
    """Distance (m) from each field cell to the nearest street's drawn edge pixel centres.

    With max_half_m set, a road drawn wider than that keeps its curb at max_half_m from the centre
    line and the field is stretched out to the original building line (line_m), so the extra width
    becomes sidewalk and buildings stay where the unstretched field put them."""
    d = np.full((zs.size, xs.size), 99.0)
    for x0, y0, x1, y1, half in segs:
        a = np.array([x0, y0]) * m_per_px
        b = np.array([x1, y1]) * m_per_px
        r = half * m_per_px + reach_m
        i0 = max(int(np.searchsorted(xs, min(a[0], b[0]) - r)), 0)
        i1 = int(np.searchsorted(xs, max(a[0], b[0]) + r))
        j0 = max(int(np.searchsorted(zs, min(a[1], b[1]) - r)), 0)
        j1 = int(np.searchsorted(zs, max(a[1], b[1]) + r))
        if i1 <= i0 or j1 <= j0:
            continue
        px = xs[i0:i1][None, :]
        pz = zs[j0:j1][:, None]
        ab = b - a
        l2 = float(ab @ ab) or 1e-9
        t = np.clip(((px - a[0]) * ab[0] + (pz - a[1]) * ab[1]) / l2, 0.0, 1.0)
        r_m = np.hypot(px - (a[0] + ab[0] * t), pz - (a[1] + ab[1] * t))
        h_m = half * m_per_px
        hc = min(h_m, max_half_m - road_m) if max_half_m > 0.0 else h_m
        dist = r_m - h_m
        if hc < h_m:
            span = (h_m + line_m) - (hc + road_m)
            mid = road_m + (r_m - hc - road_m) * (line_m - road_m) / span
            dist = np.where(r_m <= hc + road_m, r_m - hc, np.where(r_m >= h_m + line_m, dist, mid))
        d[j0:j1, i0:i1] = np.minimum(d[j0:j1, i0:i1], np.maximum(dist, 0.0))
    return d


if __name__ == "__main__":
    # A wobbly 7 px street (edges jitter by a pixel) crossing a straight one: two straight lines out.
    m = np.zeros((80, 80), bool)
    rng = np.random.default_rng(1)
    for x in range(80):
        j = rng.integers(-1, 2)
        m[37 + j:44 + j, x] = True
    m[:, 20:27] = True
    segs = trace(m)
    long = [s for s in segs if np.hypot(s[2] - s[0], s[3] - s[1]) > 10]
    for s in long:
        dx, dy = abs(s[2] - s[0]), abs(s[3] - s[1])
        assert min(dx, dy) <= 2.0, s  # straight: horizontal or vertical within the wobble
        assert 2.0 <= s[4] <= 3.5, s  # half-width of a 7 px street
    assert len(long) >= 3, segs
    # A street traced as pieces of different widths comes out one width.
    ev = even_widths([(0, 0, 10, 0, 1.25), (10, 0, 20, 0, 2.25), (20, 0, 30, 0.5, 1.25), (30, 0.5, 30, 10, 4.0)])
    assert ev[0][4] == ev[1][4] == ev[2][4] == 1.25, ev
    assert ev[3][4] == 4.0, ev  # a 90 degree turn is another street
    print("ok", len(segs), "segments")
