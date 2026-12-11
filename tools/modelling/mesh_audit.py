"""Mesh audit for Slumscape models: finds what reads as a strange gap or bad topology in game.

Works on triangle soups (glTF .glb files, or .json dumps from game/tools/mesh_dump.gd) and reports
per mesh:
  sliver    triangles with near-zero area or an altitude under 0.5 mm (shade badly, crack at LOD)
  tjunc     a vertex sitting inside a coplanar neighbour's edge without splitting it (sparkling
            cracks along the seam at distance)
  zfight    same-facing triangles of different materials within 0.8 mm of one plane, overlapping
            by more than 1 cm2 (flicker). overlap_same: the same overlap in one material, which
            draws the same texel either way (reported, not a fault)
  gap       open edges running parallel less than 1 cm apart without meeting (a slit)
  flipped   a triangle whose winding disagrees with its stored normals (dark or invisible face)
  nan       non-finite positions

Usage: python tools/modelling/mesh_audit.py FILE [FILE ...] [--detail]
Exit 1 when any file has issues.
"""
import json
import math
import struct
import sys
from collections import defaultdict

import numpy as np

CELLS = {}   # mesh name -> per-triangle material (glb) or atlas cell (json dumps)


def load_glb(path):
    data = open(path, "rb").read()
    _, _, _ = struct.unpack_from("<III", data, 0)
    off = 12
    js = None
    binary = b""
    while off < len(data):
        ln, kind = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + ln]
        if kind == 0x4E4F534A:
            js = json.loads(chunk)
        elif kind == 0x004E4942:
            binary = chunk
        off += 8 + ln
    comp = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2), 5121: ("B", 1)}
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def acc(i):
        a = js["accessors"][i]
        bv = js["bufferViews"][a["bufferView"]]
        fmt, size = comp[a["componentType"]]
        n = ncomp[a["type"]]
        stride = bv.get("byteStride", size * n)
        start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        out = np.zeros((a["count"], n), dtype=np.float64)
        for k in range(a["count"]):
            out[k] = struct.unpack_from("<" + fmt * n, binary, start + k * stride)
        return out

    def node_mats():
        mats = {}
        def walk(ni, parent):
            nd = js["nodes"][ni]
            m = np.eye(4)
            if "matrix" in nd:
                m = np.array(nd["matrix"]).reshape(4, 4).T
            else:
                t = nd.get("translation", [0, 0, 0])
                r = nd.get("rotation", [0, 0, 0, 1])
                s = nd.get("scale", [1, 1, 1])
                x, y, z, w = r
                rm = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                               [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                               [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
                m[:3, :3] = rm @ np.diag(s)
                m[:3, 3] = t
            m = parent @ m
            if "mesh" in nd:
                mats.setdefault(nd["mesh"], []).append((nd.get("name", "?"), m))
            for c in nd.get("children", []):
                walk(c, m)
        for sc in js.get("scenes", []):
            for ni in sc["nodes"]:
                walk(ni, np.eye(4))
        return mats

    meshes = {}
    for mi, inst in node_mats().items():
        for name, m in inst:
            for prim in js["meshes"][mi]["primitives"]:
                p = acc(prim["attributes"]["POSITION"])
                nrm = acc(prim["attributes"]["NORMAL"]) if "NORMAL" in prim["attributes"] else None
                idx = acc(prim["indices"]).astype(int).ravel() if "indices" in prim else np.arange(len(p))
                pw = (np.c_[p, np.ones(len(p))] @ m.T)[:, :3]
                nw = None if nrm is None else nrm @ np.linalg.inv(m[:3, :3])
                tris = pw[idx].reshape(-1, 3, 3)
                ns = None if nw is None else nw[idx].reshape(-1, 3, 3)
                meshes.setdefault(name, []).append((tris, ns, prim.get("material", -1)))
    out = {}
    for k, v in meshes.items():
        out[k] = (np.concatenate([t for t, _, _ in v]), None if any(n is None for _, n, _ in v) else np.concatenate([n for _, n, _ in v]))
        CELLS[k] = np.concatenate([np.full(len(t), m) for t, _, m in v])
    return out


def load_json(path):
    d = json.load(open(path))
    out = {}
    for name, m in d.items():
        t = np.array(m["tris"], dtype=np.float64).reshape(-1, 3, 3)
        n = np.array(m["normals"], dtype=np.float64).reshape(-1, 3, 3) if m.get("normals") else None
        out[name] = (t, n)
        if m.get("cells"):
            CELLS[name] = np.array(m["cells"]).reshape(-1, 3)[:, 0]
    return out


def audit(tris, ns, cells=None):
    res = defaultdict(list)
    if not np.isfinite(tris).all():
        res["nan"].append(int((~np.isfinite(tris)).any(axis=(1, 2)).sum()))
        tris = np.nan_to_num(tris)
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    cr = np.cross(b - a, c - a)
    area2 = np.linalg.norm(cr, axis=1)
    longest = np.max(np.stack([np.linalg.norm(b - a, axis=1), np.linalg.norm(c - b, axis=1), np.linalg.norm(a - c, axis=1)]), axis=0)
    alt = np.where(longest > 0, area2 / np.maximum(longest, 1e-12), 0)
    bad = np.where((area2 < 1e-8) | (alt < 0.0005))[0]
    for i in bad:
        res["sliver"].append((i, float(alt[i]), tris[i].mean(axis=0).round(3).tolist()))
    good = np.where((area2 >= 1e-8) & (alt >= 0.0005))[0]
    fn = np.zeros_like(cr)
    fn[good] = cr[good] / area2[good, None]
    if ns is not None:
        avg = ns.mean(axis=1)
        dots = (fn * avg).sum(axis=1)
        # Godot winds front faces clockwise: its face normal from (b-a)x(c-a) points inward; glTF is
        # counter-clockwise. A mesh is consistent when nearly all triangles agree one way.
        pos = (dots > 0.2)[good].sum()
        neg = (dots < -0.2)[good].sum()
        minority = (dots < -0.2) if pos >= neg else (dots > 0.2)
        for i in good:
            if minority[i] and np.linalg.norm(avg[i]) > 0.5:
                res["flipped"].append((i, tris[i].mean(axis=0).round(3).tolist()))
    # planes for coplanarity
    d = (fn * a).sum(axis=1)
    buckets = defaultdict(list)
    for i in good:
        n = fn[i]
        # canonical sign for the bucket so opposite-facing coplanar faces share a key
        s = 1 if (n[0], n[1], n[2]) > (0, 0, 0) else -1
        key = tuple(np.round(n * s, 2)) + (round(d[i] * s / 0.001),)
        buckets[key].append(i)
    # z-fight: same-facing coplanar overlap, by sampled points inside each other
    def inside(p, t, n):
        for k in range(3):
            e = t[(k + 1) % 3] - t[k]
            if np.dot(np.cross(e, p - t[k]), n) < -1e-7:
                return False
        return True
    def samples(t):
        cen = t.mean(axis=0)
        return [cen] + [cen + (t[k] - cen) * 0.6 for k in range(3)]
    seen = set()
    for key, ids in buckets.items():
        merged = list(ids)
        for dk in (-1, 1):
            merged += buckets.get(key[:3] + (key[3] + dk,), [])
        if len(merged) < 2 or len(merged) > 4000:
            continue
        mn = {i: tris[i].min(axis=0) for i in merged}
        mx = {i: tris[i].max(axis=0) for i in merged}
        for x in range(len(merged)):
            i = merged[x]
            for y in range(x + 1, len(merged)):
                j = merged[y]
                if (i, j) in seen or np.dot(fn[i], fn[j]) < 0.99:
                    continue
                if (mn[i] > mx[j] + 1e-4).any() or (mn[j] > mx[i] + 1e-4).any():
                    continue
                if abs(d[i] - d[j] * np.sign(np.dot(fn[i], fn[j]))) > 0.0008:
                    continue
                hit = sum(inside(p, tris[j], fn[j] if np.dot(fn[j], fn[i]) > 0 else -fn[j]) for p in samples(tris[i]))
                hit += sum(inside(p, tris[i], fn[i]) for p in samples(tris[j]))
                if hit >= 2 and min(area2[i], area2[j]) * 0.5 > 1e-4:
                    seen.add((i, j))
                    same = cells is not None and cells[i] == cells[j]
                    # the same material on both, with UVs from world position as the kits use, draws
                    # the same texel either way: it cannot flicker. Different ones can.
                    res["overlap_same" if same else "zfight"].append((i, j, tris[i].mean(axis=0).round(3).tolist()))
    # Cracks: weld corners (0.1 mm), find open edges (used by one triangle), then flag an open edge
    # that has a corner of another open edge strictly inside it (a T-junction that leaves a slit) or
    # that runs parallel to another open edge less than 1 cm away without meeting it (a gap).
    key = lambda v: tuple(np.round(v / 1e-4).astype(np.int64))
    edges = defaultdict(int)
    for i in good:
        ks = [key(v) for v in tris[i]]
        for k in range(3):
            e = tuple(sorted((ks[k], ks[(k + 1) % 3])))
            edges[e] += 1
    open_e = [e for e, n in edges.items() if n == 1]
    res_open = len(open_e)
    P = lambda k: np.array(k, dtype=np.float64) * 1e-4
    cell = 0.25
    grid = defaultdict(list)
    seg = []
    for ei, (k0, k1) in enumerate(open_e):
        p0, p1 = P(k0), P(k1)
        seg.append((p0, p1))
        lo = np.floor(np.minimum(p0, p1) / cell).astype(int)
        hi = np.floor(np.maximum(p0, p1) / cell).astype(int)
        if (hi - lo).max() > 40:
            continue
        for gx in range(lo[0], hi[0] + 1):
            for gy in range(lo[1], hi[1] + 1):
                for gz in range(lo[2], hi[2] + 1):
                    grid[(gx, gy, gz)].append(ei)
    corners = set()
    for k0, k1 in open_e:
        corners.add(k0)
        corners.add(k1)
    tj, tj_where = 0, []
    for kv in corners:
        v = P(kv)
        for ei in grid.get(tuple(np.floor(v / cell).astype(int)), []):
            p0, p1 = seg[ei]
            e = p1 - p0
            L = np.dot(e, e)
            if L < 1e-10:
                continue
            s_ = np.dot(v - p0, e) / L
            if 0.001 < s_ < 0.999 and np.linalg.norm(v - (p0 + e * s_)) < 3e-4 \
                    and np.linalg.norm(v - p0) > 5e-4 and np.linalg.norm(v - p1) > 5e-4:
                tj += 1
                if len(tj_where) < 400:
                    tj_where.append(np.round(v, 3).tolist())
                break
    if tj:
        res["tjunc"] = [tj, tj_where]
    gap, gap_where = 0, []
    for ei, (p0, p1) in enumerate(seg):
        e = p1 - p0
        L = np.linalg.norm(e)
        if L < 0.02:
            continue
        u = e / L
        mid = (p0 + p1) * 0.5
        for ej in grid.get(tuple(np.floor(mid / cell).astype(int)), []):
            if ej <= ei:
                continue
            q0, q1 = seg[ej]
            f = q1 - q0
            M = np.linalg.norm(f)
            if M < 0.02 or abs(np.dot(u, f / M)) < 0.999:
                continue
            w = q0 - p0
            dist = np.linalg.norm(w - u * np.dot(w, u))
            if 0.0005 < dist < 0.01:
                a0, a1 = sorted((np.dot(q0 - p0, u), np.dot(q1 - p0, u)))
                if min(a1, L) - max(a0, 0) > 0.02:
                    gap += 1
                    if len(gap_where) < 6:
                        gap_where.append((np.round(mid, 3).tolist(), round(float(dist), 4)))
    if gap:
        res["gap"] = [gap, gap_where]
    return res


def main():
    files = [a for a in sys.argv[1:] if not a.startswith("--")]
    detail = "--detail" in sys.argv
    total = defaultdict(int)
    any_bad = False
    for f in files:
        meshes = load_glb(f) if f.endswith(".glb") else load_json(f)
        for name, (t, n) in meshes.items():
            r = audit(t, n, CELLS.get(name))
            if detail and name in CELLS and r.get("zfight"):
                c = CELLS[name]
                pairs = defaultdict(int)
                for i, j, _ in r["zfight"]:
                    pairs[tuple(sorted((int(c[i]), int(c[j]))))] += 1
                print("   zfight cells", dict(pairs))
            counts = {k: (v[0] if k in ("tjunc", "gap") else len(v)) for k, v in r.items() if v}
            for k, v in counts.items():
                total[k] += v
            if counts:
                any_bad = True
                print("%s :: %s  tris=%d  %s" % (f.split("/")[-1], name, len(t), counts))
                if detail:
                    for k, v in r.items():
                        print("   ", k, v[:6] if k not in ("tjunc", "gap") else v)
    print("TOTAL", dict(total))
    sys.exit(1 if any(total[k] for k in ("sliver", "tjunc", "zfight", "flipped", "nan", "gap")) else 0)


if __name__ == "__main__":
    main()
