"""Topology cleanup shared by the kit builders (rowhouse_kit.py, doors.py, front_dressing.py).

The kits are assembled from boxes and prisms, which leaves three kinds of fault that read as strange
gaps in game (developer, 2026-12-11: no strange gaps or topology), all found by
tools/modelling/mesh_audit.py:
- T-junctions: a piece's corner sitting on another piece's open edge without splitting it. At a
  distance the edge and the corner round differently and a hairline of sky shows. Fixed by splitting
  the edge at the corner and welding.
- Hidden duplicates: a face lying inside a coplanar, same-facing face of another piece (two boxes
  sharing an end cap). It flickers. Fixed by deleting the smaller face.
- Slivers: zero-area faces and edges left by welding. Dissolved.
Call clean(bm) on a module's bmesh before export.
"""
import bmesh
from mathutils import Vector

WELD = 0.0005
ON_EDGE = 0.0006


def _cells(p, size):
    return (int(p.x // size), int(p.y // size), int(p.z // size))


def split_t_junctions(bm, tol=ON_EDGE, passes=10):
    """Splits every open edge that has another open edge's corner on it, then welds. Returns the
    number of splits."""
    total = 0
    for _ in range(passes):
        bm.edges.ensure_lookup_table()
        open_edges = [e for e in bm.edges if len(e.link_faces) == 1 and not (e.verts[0].tag or e.verts[1].tag)]
        corners = {v for e in open_edges for v in e.verts}
        size = 0.25
        grid = {}
        for e in open_edges:
            a, b = e.verts[0].co, e.verts[1].co
            lo = Vector((min(a.x, b.x), min(a.y, b.y), min(a.z, b.z)))
            hi = Vector((max(a.x, b.x), max(a.y, b.y), max(a.z, b.z)))
            c0, c1 = _cells(lo, size), _cells(hi, size)
            if max(c1[i] - c0[i] for i in range(3)) > 60:
                continue
            for x in range(c0[0], c1[0] + 1):
                for y in range(c0[1], c1[1] + 1):
                    for z in range(c0[2], c1[2] + 1):
                        grid.setdefault((x, y, z), []).append(e)
        todo = {}
        for v in corners:
            for e in grid.get(_cells(v.co, size), []):
                if v in e.verts or e in todo:
                    continue
                a, b = e.verts[0].co, e.verts[1].co
                d = b - a
                L = d.length_squared
                if L < 1e-10:
                    continue
                s = (v.co - a).dot(d) / L
                if 0.0005 < s < 0.9995 and (a + d * s - v.co).length < tol \
                        and (v.co - a).length > WELD * 2 and (v.co - b).length > WELD * 2:
                    todo[e] = (v, s)
                    break
        if not todo:
            break
        new = []
        for e, (v, s) in todo.items():
            if not e.is_valid:
                continue
            _, nv = bmesh.utils.edge_split(e, e.verts[0], s)
            nv.co = v.co.copy()
            new.append(nv)
            total += 1
        bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if not v.tag], dist=WELD)
    return total


def _inside(p, face, n):
    vs = [l.vert.co for l in face.loops]
    for k in range(len(vs)):
        e = vs[(k + 1) % len(vs)] - vs[k]
        if e.cross(p - vs[k]).dot(n) < -1e-7:
            return False
    return True


def _uv_at(p, face, uv):
    """The UV the face has at point p (on its plane), from its fan triangles; None if outside."""
    ls = face.loops
    for k in range(1, len(ls) - 1):
        a, b, c = ls[0], ls[k], ls[k + 1]
        v0, v1, v2 = b.vert.co - a.vert.co, c.vert.co - a.vert.co, p - a.vert.co
        d00, d01, d11 = v0.dot(v0), v0.dot(v1), v1.dot(v1)
        d20, d21 = v2.dot(v0), v2.dot(v1)
        den = d00 * d11 - d01 * d01
        if abs(den) < 1e-14:
            continue
        s = (d11 * d20 - d01 * d21) / den
        t = (d00 * d21 - d01 * d20) / den
        if s >= -1e-4 and t >= -1e-4 and s + t <= 1 + 1e-4:
            return a[uv].uv + (b[uv].uv - a[uv].uv) * s + (c[uv].uv - a[uv].uv) * t
    return None


def drop_hidden_duplicates(bm, plane_tol=0.0005):
    """Deletes faces that lie wholly inside a coplanar, same-facing, larger face and draw the same
    texels (same material, same UVs where they lie). A face that draws something else there (a
    decal: lettering, a stripe) is kept and lifted 1 mm off instead, so it never flickers.
    Returns the count deleted."""
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    lift = []
    buckets = {}
    for f in bm.faces:
        if f.calc_area() < 1e-8:
            continue
        n = f.normal
        d = n.dot(f.verts[0].co)
        key = (round(n.x, 2), round(n.y, 2), round(n.z, 2), round(d / plane_tol))
        buckets.setdefault(key, []).append(f)
    dead = set()
    for key, fs in buckets.items():
        near = list(fs)
        for dk in (-1, 1):
            near += buckets.get(key[:3] + (key[3] + dk,), [])
        if len(near) < 2:
            continue
        near.sort(key=lambda f: f.calc_area())
        for i, f in enumerate(near):
            if f in dead:
                continue
            for g in near[i + 1:]:
                if g in dead or g is f or f.normal.dot(g.normal) < 0.999:
                    continue
                if abs(g.normal.dot(f.verts[0].co) - g.normal.dot(g.verts[0].co)) > plane_tol * 1.6:
                    continue
                if all(_inside(v.co, g, g.normal) for v in f.verts):
                    same = f.material_index == g.material_index
                    if same and uv is not None:
                        for l in f.loops:
                            w = _uv_at(l.vert.co, g, uv)
                            if w is None or (w - l[uv].uv).length > 2e-3:
                                same = False
                                break
                    if same:
                        dead.add(f)
                    else:
                        lift.append(f)
                    break
    for f in lift:
        if f in dead:
            continue
        # its own copies of its corners, so lifting it never drags a neighbour's face
        n = f.normal.copy()
        new = bmesh.ops.split(bm, geom=[f], use_only_faces=True)
        for e in new['geom']:
            if isinstance(e, bmesh.types.BMVert):
                e.co += n * 0.001
    if dead:
        bmesh.ops.delete(bm, geom=list(dead), context='FACES_ONLY')
    return len(dead)


def _separate_backs(bm, push):
    """Two-sided cards (a flag, an awning's canvas) are a face and its mirror on the same corners.
    Welding would merge them into one face and lose the back, so each back face gets its own
    corners."""
    seen = {}
    backs = []
    for f in bm.faces:
        key = tuple(sorted(tuple(round(c, 5) for c in v.co) for v in f.verts))
        if key in seen and seen[key].normal.dot(f.normal) < -0.99:
            backs.append(f)
        else:
            seen[key] = f
    if not backs:
        return 0
    # the backs get their own corners, tagged so the weld and the crack fix leave them be; they
    # stay exactly on the front's corners, so no gap opens between a card's two sides
    out = bmesh.ops.split(bm, geom=backs, use_only_faces=True)
    for e in out['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.tag = True
    return len(backs)


def clean(bm, weld=WELD):
    """Weld, drop hidden duplicates, split T-junctions, dissolve slivers. Returns a report dict."""
    global WELD
    WELD = weld
    for v in bm.verts:
        v.tag = False
    _separate_backs(bm, 0.0)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if not v.tag], dist=WELD)
    dup = drop_hidden_duplicates(bm)
    tj = split_t_junctions(bm, tol=min(ON_EDGE, WELD * 2.0))
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0001)
    # triangulate here rather than leave it to the exporter: its fan over an n-gon with a split
    # (collinear) corner on an edge makes zero-area triangles; beauty fills from the far corner
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='BEAUTY', ngon_method='BEAUTY')
    flat = [f for f in bm.faces if f.calc_area() < 1e-9]
    if flat:
        bmesh.ops.dissolve_degenerate(bm, edges=list({e for f in flat for e in f.edges}), dist=0.00001)
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bm.normal_update()
    return {"hidden_faces_dropped": dup, "t_junctions_split": tj}
