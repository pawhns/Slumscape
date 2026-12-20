"""The walk-up radiator, round 1: furn_radiator_a_s08, _s11, _s14 (8, 11 and 14 sections).

Reference, listed before the block-out (L-008, L-010, first_pass line 1). A Port Carver walk-up in 2003
still heats on the one-pipe steam plant the builder put in around 1925: under each window a cast-iron
three-column radiator (American Radiator Co. pattern), 26 in tall, sections on a 2 1/2 in pitch, painted
over by every tenant (aluminium paint, cream, landlord white, green). Its parts:
- the sections: each a column standing between two hubs; the hubs of neighbouring sections are joined
  (nipples inside), so from the front the radiator is a top and a bottom header with a row of upright
  columns between, and slots you can see the wall through. The top header rounds over; the seams
  between the sections show as lines on the headers. Three columns a section: on the end faces the two
  gaps between them show as dark slots.
- cast feet under the two end sections, front and back.
- one-pipe steam: an angle valve low on one end (the supply riser up from the floor through a floor
  plate, the valve body, a union nut and a nipple into the bottom header, a bonnet, and the black
  bakelite handle wheel on top); on the other end, high up, the air vent (a short nipple and a turned
  chrome vent, the part that hisses and spits).

Detail class (bible 11 "Detail marks importance"): ordinary walk-up flats and halls, so it stays lean:
60 to 90% of the Medium prop budget (200-800 tris) across the three lengths, and repeats across
thousands of units.

Run with Blender 5.1 or the bpy 5.1 wheel (paths relative to this file); run furn_radiator_a_tex.py first:
    python assets/blender/furniture/furn_radiator_a.py [-- --export] [--no-save]
--export writes game/assets/models/furniture/<piece>.glb (no images: the scene's materials carry the
textures) with LOD0 and the hand-built <piece>_lod1 / _lod2, and game/scenes/furniture/<piece>.tscn
with its colliders. Prints tris and QC counts as JSON and writes furn_radiator_a_report.json.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y) faces
the wall (the placement keeps the gap), lowest point at z = 0, centred on x. Valve at -x, vent at +x.
Material slots: 0 'paint', 1 'metal'; every LOD carries both. Every surface is UV'd at 128 px/m or less
(measured below). Joints (L-035, first_pass line 4): measured in joints_mm. Each LOD goes through
assets/blender/topology.py clean() (L-033) and is triangulated with beauty.
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402
import furn_radiator_a_layout as L  # noqa: E402

TEX = json.load(open(os.path.join(HERE, 'furn_radiator_a_tex.json')))
PX_M = TEX['px_per_m']
SLOTS = ['paint', 'metal']
CONTACT = 0.0025
MATS = []
HX, HY = L.RIB_W / 2, L.DEPTH / 2


def piece_name(n):
    return 'furn_radiator_a_s%02d' % n


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, image):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (1, 1, 1, 1)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = 1.0
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(image)
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


def sheet_m(slot):
    w, h = TEX[slot]['size_px']
    return w / PX_M, h / PX_M


# ---------------------------------------------------------------- mesh helpers
def recalc(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()


def smooth_group(faces):
    group = set(faces)
    for f in group:
        f.smooth = True
        for e in f.edges:
            if any(g not in group for g in e.link_faces):
                e.smooth = False


def obj_from(bm, name, shade):
    """shade: face -> vertex grey (sRGB bytes, L-032)."""
    col = bm.loops.layers.color.new('Col')
    for f in bm.faces:
        s = shade(f)
        for l in f.loops:
            l[col] = (s, s, s, 1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    for m in MATS:
        o.data.materials.append(m)
    return o


def down_dark(k=0.7, under=-0.5):
    """Faces looking down are darker: the lower bevel reads as shadow (L-027, L-041)."""
    return lambda f: k if f.normal.z < under else 1.0


def uv_rect(bm, faces, slot, rect, axis):
    """Planar along axis (0 x, 1 y, 2 z) into rect (u0, v0, u1, v1, sheet metres), squeezed to fit, never
    denser than 1 m per m."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    u0, v0, u1, v1 = rect
    pick = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[axis]
    pts = [(l.vert.co[pick[0]], l.vert.co[pick[1]]) for f in faces for l in f.loops]
    a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
    b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
    ku = min(1.0, (u1 - u0) / max(a1 - a0, 1e-6))
    kv = min(1.0, (v1 - v0) / max(b1 - b0, 1e-6))
    for f in faces:
        for l in f.loops:
            a, b = l.vert.co[pick[0]], l.vert.co[pick[1]]
            l[uv].uv = ((u0 + (a - a0) * ku) / tw, (v0 + (b - b0) * kv) / th)


def prism(pts, axis, a0, a1, offset=(0.0, 0.0, 0.0)):
    """A closed outline extruded along axis ('z': pts are (x, y); 'x': pts are (y, z)) from a0 to a1.
    Returns bm, the side faces (side j starts at point j) and the two caps."""
    bm = bmesh.new()
    ox, oy, oz = offset

    def at(p, a):
        return Vector((ox + p[0], oy + p[1], a)) if axis == 'z' else Vector((a, oy + p[0], oz + p[1]))
    r0 = [bm.verts.new(at(p, a0)) for p in pts]
    r1 = [bm.verts.new(at(p, a1)) for p in pts]
    n = len(pts)
    sides = [bm.faces.new((r0[j], r0[(j + 1) % n], r1[(j + 1) % n], r1[j])) for j in range(n)]
    caps = [bm.faces.new(r0), bm.faces.new(list(reversed(r1)))]
    recalc(bm)
    return bm, sides, caps, r0, r1


def uv_round(bm, sides, slot, pts, along, isl_u, isl_v, ku=1.0, kv=1.0, along0=0.0, swap=False):
    """Sides of a prism: one sheet axis round the outline (cumulative length), the other along the
    extrusion. swap=False: u round, v along (columns); swap=True: u along, v round (headers)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    cum, total = L.perim(pts)
    n = len(pts)
    for j, f in enumerate(sides):
        for l in f.loops:
            k = None
            for kk in (j, (j + 1) % n):
                p = pts[kk]
                co = l.vert.co
                q = (co.x, co.y) if along == 'z' else (co.y, co.z)
                if abs(q[0] - p[0]) < 1e-6 and abs(q[1] - p[1]) < 1e-6:
                    k = kk
            s = cum[k] if not (k == 0 and j == n - 1) else total
            a = (l.vert.co.z if along == 'z' else l.vert.co.x) - along0
            if swap:
                l[uv].uv = ((isl_u + a * ku) / tw, (isl_v + s * kv) / th)
            else:
                l[uv].uv = ((isl_u + s * ku) / tw, (isl_v + a * kv) / th)


def set_slot(faces, slot):
    for f in faces:
        f.material_index = SLOTS.index(slot)


def turned(name, profile, seg, slot, band, axis='z', centre=(0.0, 0.0, 0.0), shade=None):
    """A turned part (round hardware is turned, never a box: first_pass line 2). profile: [(r, t)] with t
    along the axis from centre; r = 0 at either end closes it to a point, else it is capped. Flats face
    the axes (vertices at half steps), so a part butting onto it meets a flat at its apothem."""
    bm = bmesh.new()
    cx, cy, cz = centre
    rings = []
    for r, t in profile:
        ring = []
        for i in range(seg if r > 0 else 1):
            ang = 2 * math.pi * (i + 0.5) / seg
            a, b = r * math.cos(ang), r * math.sin(ang)
            if axis == 'z':
                ring.append(bm.verts.new((cx + a, cy + b, cz + t)))
            else:   # along x, the ring in (y, z)
                ring.append(bm.verts.new((cx + t, cy + a, cz + b)))
        rings.append(ring)
    walls = []
    for ra, rb in zip(rings, rings[1:]):
        if len(ra) == 1:
            walls += [bm.faces.new((ra[0], rb[(i + 1) % seg], rb[i])) for i in range(seg)]
        elif len(rb) == 1:
            walls += [bm.faces.new((ra[i], ra[(i + 1) % seg], rb[0])) for i in range(seg)]
        else:
            walls += [bm.faces.new((ra[i], ra[(i + 1) % seg], rb[(i + 1) % seg], rb[i])) for i in range(seg)]
    if len(rings[0]) > 1:
        bm.faces.new(rings[0])
    if len(rings[-1]) > 1:
        bm.faces.new(list(reversed(rings[-1])))
    recalc(bm)
    set_slot(bm.faces, slot)
    smooth_group(walls)
    uv_rect(bm, list(bm.faces), slot, band, 0 if axis == 'z' else 1)
    return obj_from(bm, name, shade or down_dark())


def apothem(r, seg):
    return r * math.cos(math.pi / seg)


# ---------------------------------------------------------------- the radiator
def extents(n):
    """x of the headers' ends: flush with the end sections' outer faces."""
    xa = -n * L.PITCH / 2 + (L.PITCH - L.RIB_W) / 2
    return xa, -xa


def rib_x(n, k):
    return -n * L.PITCH / 2 + L.PITCH * (k + 0.5)


def rib_island(n, k):
    """The vent end's section has its own island (the rust run); the rest pick from three, seeded per
    length, never the same as the neighbour (so chips do not march down the row)."""
    if k == n - 1:
        return L.RIB_VENT
    rng = __import__('random').Random(n * 7919 + k)
    prev = None if k == 0 else rib_island_cache.get((n, k - 1))
    choice = rng.choice([i for i in range(3) if i != prev])
    rib_island_cache[(n, k)] = choice
    return choice


rib_island_cache = {}


def rib(n, k, lod):
    pts = L.rib_pts(lod)
    x = rib_x(n, k)
    z0, z1 = L.BOT_Z[1], L.TOP_Z[0]
    bm, sides, caps, _, _ = prism(pts, 'z', z0, z1, offset=(x, 0.0, 0.0))
    set_slot(bm.faces, 'paint')
    if lod == 0:
        smooth_group([sides[0], sides[1], sides[5]])   # the rounded front of the column
    iu, iv = L.RIB_ISL[rib_island(n, k)]
    uv_round(bm, sides, 'paint', [(p[0] + x, p[1]) for p in pts], 'z', iu, iv, along0=z0)
    uv_rect(bm, caps, 'paint', L.CAP_ISL, 2)
    end_out = {0: -1, n - 1: 1}

    def shade(f):
        nx = f.normal.x
        if abs(nx) > 0.9:   # side faces: dark in the slot (L-038), lit on the end sections' outer faces
            return 1.0 if end_out.get(k) == (1 if nx > 0 else -1) else 0.55
        if f.normal.y > 0.9:
            return 0.72   # the back, toward the wall
        return 1.0
    return obj_from(bm, f'rib_{k}', shade)


def header(n, top, lod):
    pts = L.bar_profile(top, lod)
    xa, xb = extents(n)
    bm, sides, caps, _, _ = prism(pts, 'x', xa, xb)
    set_slot(bm.faces, 'paint')
    rounding = [1, 2, 4, 5] if lod == 0 else [1, 3]
    smooth_group([sides[j] for j in rounding])
    _, total = L.perim(pts)
    iu, iv = L.BAR_TOP_ISL if top else L.BAR_BOT_ISL
    # one section = SEAM_PX texels along u, so the painted seams sit on the section boundaries
    ku = L.SEAM_PX / PX_M / L.PITCH
    uv_round(bm, sides, 'paint', pts, 'x', iu, iv, ku=ku, kv=min(1.0, L.BAR_V / total), along0=-n * L.PITCH / 2,
             swap=True)
    uv_rect(bm, caps, 'paint', L.CAP_ISL, 0)

    def shade(f):
        if f.normal.z < -0.5:
            return 0.6 if not top else 0.7
        if f.normal.y > 0.9:
            return 0.72
        return 1.0
    return obj_from(bm, 'bar_top' if top else 'bar_bot', shade)


def leg(n, i, lod):
    xa, xb = extents(n)
    x = rib_x(n, 0 if i < 2 else n - 1)
    y = -L.LEG_Y if i % 2 == 0 else L.LEG_Y
    seg = 6 if lod == 0 else 4
    o = turned(f'leg_{i}', [(L.LEG_R[1], 0.0), (L.LEG_R[0], L.LEG_H)], seg, 'paint',
               L.LEG_ISL, centre=(x, y, 0.0))
    return o


def valve(n, lod):
    """Angle valve at the -x end: floor plate, riser, body, union, nipple into the bottom header, bonnet,
    stem, handle wheel. Each part ends on the one that holds it (0 mm)."""
    xa, _ = extents(n)
    seg = 8 if lod == 0 else 6
    s6 = 6
    cx = xa - L.VALVE_X
    r_b, zb0, zb1 = L.VALVE_BODY
    chrome = (0.0, L.CHROME_V[0], 1.0, L.CHROME_V[1])
    rubber = (0.0, L.RUBBER_V[0], 1.0, L.RUBBER_V[1])
    parts = []
    er, et = L.ESCUTCHEON
    parts.append(turned('escutcheon', [(er, 0.0), (er * 0.8, et)], seg, 'metal', chrome, centre=(cx, 0.0, 0.0)))
    parts.append(turned('riser', [(L.RISER_R, et), (L.RISER_R, zb0)], seg, 'paint', L.RISER_ISL,
                        centre=(cx, 0.0, 0.0)))
    # the body with its cast outlet boss toward the radiator, one part: the union screws onto the boss's
    # flat end (a round nut cannot sit flush on a round body)
    body = turned('valve_body', [(r_b * 0.85, zb0), (r_b, zb0 + 0.012), (r_b, zb1)], seg, 'metal', chrome,
                  centre=(cx, 0.0, 0.0))
    bo_r, bo_l = L.BOSS
    face_x = cx + apothem(r_b, seg) + bo_l
    boss = turned('valve_boss', [(bo_r, 0.0), (bo_r, face_x - cx)], 6, 'metal', chrome, axis='x',
                  centre=(cx, 0.0, L.VALVE_Z))
    parts.append(join([body, boss], 'valve_body'))
    ur, ul = L.UNION
    nip_x1 = face_x + ul
    if lod == 0:
        parts.append(turned('union', [(ur, 0.0), (ur, ul)], s6, 'metal', chrome, axis='x',
                            centre=(face_x, 0.0, L.VALVE_Z)))
        parts.append(turned('nipple', [(L.NIPPLE_R, 0.0), (L.NIPPLE_R, xa - nip_x1)], s6, 'metal', chrome, axis='x',
                            centre=(nip_x1, 0.0, L.VALVE_Z)))
    else:
        parts.append(turned('nipple', [(L.NIPPLE_R, 0.0), (L.NIPPLE_R, xa - face_x)], s6, 'metal', chrome, axis='x',
                            centre=(face_x, 0.0, L.VALVE_Z)))
    br, bz0, bz1 = L.BONNET
    parts.append(turned('bonnet', [(br, bz0), (br * 0.85, bz1)], s6, 'metal', chrome, centre=(cx, 0.0, 0.0)))
    sr, sz0, sz1 = L.STEM
    parts.append(turned('stem', [(sr, sz0), (sr, sz1)], 4, 'metal', chrome, centre=(cx, 0.0, 0.0)))
    wr, wz0, wz1 = L.WHEEL
    parts.append(turned('wheel', [(wr * 0.9, wz0), (wr, wz0 + 0.005), (wr * 0.75, wz1)]
                        if lod == 0 else [(wr, wz0), (wr, wz1)], seg, 'metal', rubber, centre=(cx, 0.0, 0.0)))
    return parts


def vent(n, lod):
    """The air vent high on the +x end: a nipple out of the end section and the turned chrome body."""
    _, xb = extents(n)
    seg = 6
    chrome = (0.0, L.CHROME_V[0], 1.0, L.CHROME_V[1])
    nr, nl = L.VENT_NIP
    prof = L.VENT_PROFILE if lod == 0 else [L.VENT_PROFILE[1], L.VENT_PROFILE[2], L.VENT_PROFILE[-1]]
    # six sides, so a flat faces the nipple; the axis set by the body's radius at the nipple's lower edge
    # (the body widens a little upward, so the upper edge seats a fraction of a millimetre in)
    (r1, t1), (r2, t2) = L.VENT_PROFILE[1], L.VENT_PROFILE[2]
    r_at = r1 + (r2 - r1) * (-nr - t1) / (t2 - t1)
    cx = xb + nl + apothem(r_at, seg)
    return [turned('vent_nipple', [(nr, 0.0), (nr, nl)], seg, 'metal', chrome, axis='x',
                   centre=(xb, 0.0, L.VENT_Z)),
            turned('vent', prof, seg, 'metal', chrome, centre=(cx, 0.0, L.VENT_Z))]


def build(n, lod):
    if lod == 2:   # past 20 m: headers, one block for the columns, the valve as a post
        xa, xb = extents(n)
        parts = [header(n, True, 1), header(n, False, 1)]
        bm, sides, caps, _, _ = prism([(xa + 0.004, -HY + 0.03), (xb - 0.004, -HY + 0.03), (xb - 0.004, HY - 0.03),
                                       (xa + 0.004, HY - 0.03)], 'z', L.BOT_Z[1], L.TOP_Z[0])
        set_slot(bm.faces, 'paint')
        uv_rect(bm, list(bm.faces), 'paint', (L.RIB_ISL[0][0], L.RIB_ISL[0][1], L.RIB_ISL[0][0] + 0.02,
                                               L.RIB_ISL[0][1] + 0.46), 2)
        parts.append(obj_from(bm, 'rib_block', lambda f: 0.72 if abs(f.normal.z) < 0.5 else 1.0))
        for i in range(4):
            parts.append(leg(n, i, 1))
        cx = xa - L.VALVE_X
        parts.append(turned('riser', [(L.RISER_R, 0.0), (L.RISER_R, L.VALVE_Z)], 4, 'paint', L.RISER_ISL,
                            centre=(cx, 0.0, 0.0)))
        x0 = cx + apothem(L.RISER_R, 4)   # on the riser's flat
        parts.append(turned('nipple', [(L.NIPPLE_R * 0.9, 0.0), (L.NIPPLE_R * 0.9, xa - x0)], 4, 'metal',
                            (0.0, L.CHROME_V[0], 1.0, L.CHROME_V[1]), axis='x', centre=(x0, 0.0, L.VALVE_Z)))
        return parts
    parts = [header(n, True, lod), header(n, False, lod)]
    parts += [rib(n, k, lod) for k in range(n)]
    parts += [leg(n, i, lod) for i in range(4)]
    parts += valve(n, lod)
    parts += vent(n, lod)
    return parts


# ---------------------------------------------------------------- checks (as furn_bath_a.py)
def bvh(o):
    me = o.data
    vs = [o.matrix_world @ v.co for v in me.vertices]
    return vs, BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), me


def floating(parts, gap=CONTACT):
    t = [bvh(o) for o in parts]

    def touch(a, b):
        return bool(t[a][1].overlap(t[b][1])) or any(
            t[y][1].find_nearest(v, gap)[0] is not None for x, y in ((a, b), (b, a)) for v in t[x][0])
    seen, todo = set(), []
    for i, o in enumerate(parts):   # parts standing on the floor count as held
        if min(v[2] for v in t[i][0]) < 1e-4:
            seen.add(i)
            todo.append(i)
    while todo:
        a = todo.pop()
        for b in range(len(parts)):
            if b not in seen and touch(a, b):
                seen.add(b)
                todo.append(b)
    return [i for i in range(len(parts)) if i not in seen]


def _bm_of(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    return bm


def closed(o):
    bm = _bm_of(o)
    ok = all(len(e.link_faces) == 2 for e in bm.edges)
    bm.free()
    return ok


def inside(tree, p):
    n, d = 0, Vector((0.3127, 0.4219, 0.8507))
    o = p.copy()
    for _ in range(64):
        hit = tree.ray_cast(o, d)
        if hit[0] is None:
            break
        n += 1
        o = hit[0] + d * 1e-5
    return n % 2 == 1


def intersections(parts, depth=0.001):
    t = [bvh(o) for o in parts]
    shut = [closed(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b or not shut[b]:
                continue
            worst = 0.0
            for v in t[a][0]:
                if inside(t[b][1], v):
                    worst = max(worst, t[b][1].find_nearest(v)[3])
            if worst > depth:
                bad.append((parts[a].name, parts[b].name, round(worst * 1000, 1)))
    return bad


def joint_report(n, parts):
    """Each resting part's worst distance to what holds it (L-035), in mm: 0 means seated."""
    by = {o.name.split('.')[0]: o for o in parts}
    trees = {k: bvh(o) for k, o in by.items()}

    def verts(part):
        o = by[part]
        return [o.matrix_world @ v.co for v in o.data.vertices]

    def worst(part, pick, onto):
        w = 0.0
        for v in pick(verts(part)):
            if onto == 'floor':
                d = abs(v.z)
            elif any(inside(trees[k][1], v) for k in onto):
                d = 0.0
            else:
                d = min(trees[k][1].find_nearest(v)[3] for k in onto)
            w = max(w, d)
        return round(w * 1000, 2)

    def ext(axis, hi):
        def pick(vs):
            e = max(v[axis] for v in vs) if hi else min(v[axis] for v in vs)
            return [v for v in vs if abs(v[axis] - e) < 1e-5]
        return pick
    low, high = ext(2, False), ext(2, True)
    r = {
        'columns_on_bottom_header': max(worst(f'rib_{k}', low, ['bar_bot']) for k in range(n)),
        'columns_under_top_header': max(worst(f'rib_{k}', high, ['bar_top']) for k in range(n)),
        'feet_on_floor': max(worst(f'leg_{i}', low, 'floor') for i in range(4)),
        'feet_under_header': max(worst(f'leg_{i}', high, ['bar_bot']) for i in range(4)),
        'floor_plate_on_floor': worst('escutcheon', low, 'floor'),
        'riser_on_floor_plate': worst('riser', low, ['escutcheon']),
        'riser_into_valve_body': worst('riser', high, ['valve_body']),
        'union_on_valve_body': worst('union', ext(0, False), ['valve_body']),
        'nipple_on_union': worst('nipple', ext(0, False), ['union']),
        'nipple_on_header_end': worst('nipple', ext(0, True), ['bar_bot']),
        'bonnet_on_valve_body': worst('bonnet', low, ['valve_body']),
        'stem_on_bonnet': worst('stem', low, ['bonnet']),
        'stem_into_wheel': worst('stem', high, ['wheel']),
        'vent_nipple_on_end_section': worst('vent_nipple', ext(0, False), [f'rib_{n - 1}']),
        'vent_on_nipple': worst('vent_nipple', ext(0, True), ['vent']),
    }
    return r


def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def join(parts, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name + '_mesh'
    return o


def density(o):
    bm = _bm_of(o)
    uvl = bm.loops.layers.uv.active
    out = {}
    for f in bm.faces:
        a = f.calc_area()
        if a < 1e-5:
            continue
        w, h = TEX[SLOTS[f.material_index]]['size_px']
        pts = [Vector((l[uvl].uv.x * w, l[uvl].uv.y * h)) for l in f.loops]
        ua = sum(abs((pts[i] - pts[0]).cross(pts[i + 1] - pts[0])) / 2 for i in range(1, len(pts) - 1))
        out.setdefault(SLOTS[f.material_index], []).append((math.sqrt(ua / a), a, tuple(round(c, 3) for c in f.calc_center_median())))
    bm.free()
    res = {}
    for k, v in out.items():
        tot = sum(x[1] for x in v)
        worst = max(v)
        res[k] = {'min': round(min(x[0] for x in v), 1), 'max': round(worst[0], 1), 'worst_at': worst[2],
                  'area_over_130': round(sum(x[1] for x in v if x[0] > 130) / tot, 4)}
    return res


def finish_lod(n, parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    joints = joint_report(n, parts) if with_joints else None
    shut = {o.name: closed(o) for o in parts}
    o = join(parts, name)
    bm = _bm_of(o)
    clean = topology.clean(bm)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    bm.to_mesh(o.data)
    bm.free()
    o.data.color_attributes.active_color = o.data.color_attributes[0]
    o.data.color_attributes.render_color_index = 0   # L-032
    vs = [v.co for v in o.data.vertices]
    lo = [round(min(v[i] for v in vs), 4) for i in range(3)]
    hi = [round(max(v[i] for v in vs), 4) for i in range(3)]
    r = {'tris': tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
         'sunk_into_mm': hits, 'open_parts': [k for k, v in shut.items() if not v],
         'topology_clean': clean, 'aabb_min': lo, 'aabb_max': hi,
         'size_m': [round(hi[i] - lo[i], 4) for i in range(3)], 'px_per_m': density(o),
         'tris_by_slot': {m.name: sum(len(p.vertices) - 2 for p in o.data.polygons if p.material_index == i)
                          for i, m in enumerate(o.data.materials)}}
    if joints is not None:
        r['joints_mm'] = joints
    return o, r


def aabb(parts):
    vs = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
    return (Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))),
            Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs))))


def godot_box(a, b, dx=0.0):
    """Blender box to Godot (y up, -Y front becomes +Z), shifted by dx so the pivot is the mesh's centre."""
    return {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
            'centre': [round((a.x + b.x) / 2 - dx, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]}


# colliders (R3: within 2 cm of the mesh, none bigger than what is seen): groups of parts by name prefix
COLLIDERS = {'body': ['rib', 'bar', 'leg'], 'valve': ['escutcheon', 'riser', 'valve_body', 'union', 'nipple',
                                                       'bonnet', 'stem', 'wheel'], 'vent': ['vent']}


def scene_text(piece, colliders):
    """The Godot scene: FurniturePiece root tinting 'paint', the glb with both materials on every LOD,
    LODs by distance (10 m, 20 m, margins 0: L-034), box colliders."""
    paint, metal = TEX['paint']['texture'], TEX['metal']['texture']
    n = 5 + len(colliders)
    s = [f'[gd_scene load_steps={n} format=3]', '',
         '[ext_resource type="Script" path="res://scripts/props/furniture_piece.gd" id="1"]',
         f'[ext_resource type="PackedScene" path="res://assets/models/furniture/{piece}.glb" id="2"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{paint}" id="3"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{metal}" id="4"]', '']
    for mid, slot, tex in (('mat_paint', 'paint', '3'), ('mat_metal', 'metal', '4')):
        s += [f'[sub_resource type="StandardMaterial3D" id="{mid}"]', f'resource_name = "{slot}"',
              'vertex_color_use_as_albedo = true', f'albedo_texture = ExtResource("{tex}")', 'texture_filter = 2',
              'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '']
    for k, b in colliders.items():
        s += [f'[sub_resource type="BoxShape3D" id="col_{k}"]', 'size = Vector3(%s, %s, %s)' % tuple(b['size']), '']
    s += [f'[node name="{piece}" type="Node3D"]', 'script = ExtResource("1")', 'tint_surface = &"paint"', '',
          '[node name="model" parent="." instance=ExtResource("2")]', '']
    ranges = [('', 0, 10.0), ('_lod1', 10.0, 20.0), ('_lod2', 20.0, 0)]
    for i, (suf, b, e) in enumerate(ranges):
        s += [f'[node name="{piece}{suf}" parent="model" index="{i}"]',
              'surface_material_override/0 = SubResource("mat_paint")',
              'surface_material_override/1 = SubResource("mat_metal")']
        if b:
            s.append(f'visibility_range_begin = {b}')
        if e:
            s.append(f'visibility_range_end = {e}')
        s.append('')
    s += ['[node name="StaticBody3D" type="StaticBody3D" parent="."]', '']
    for k, b in colliders.items():
        s += [f'[node name="{k}" type="CollisionShape3D" parent="StaticBody3D"]',
              'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)' % tuple(b['centre']),
              f'shape = SubResource("col_{k}")', '']
    return '\n'.join(s)


def centre_x(objs, dx):
    for o in objs:
        for v in o.data.vertices:
            v.co.x -= dx


def main(argv):
    global MATS
    clean_scene()
    MATS = [mat(s, os.path.join(ROOT, 'game', 'assets', 'textures', 'props', TEX[s]['texture'])) for s in SLOTS]
    report = {}
    for pi, n in enumerate(L.SECTIONS):
        piece = piece_name(n)
        coll = bpy.data.collections.new(piece)
        bpy.context.scene.collection.children.link(coll)
        layer = bpy.context.view_layer.layer_collection.children[piece]
        bpy.context.view_layer.active_layer_collection = layer
        parts = build(n, 0)
        lo, hi = aabb(parts)
        dx = (lo.x + hi.x) / 2   # valve and vent stick out unequally: the pivot is the mesh's centre (R2)
        cols = {}
        for k, prefixes in COLLIDERS.items():
            grp = [o for o in parts if any(o.name.startswith(p) for p in prefixes)]
            if grp:
                a, b = aabb(grp)
                cols[k] = godot_box(a, b, dx)
        o0, r = finish_lod(n, parts, piece, with_joints=True)
        r = {'asset': piece, 'sections': n, 'budget': '200-800 (Medium prop)', **r, 'colliders': cols,
             'mesh_aabb_godot': godot_box(lo, hi, dx), 'lods': {}}
        objs = [o0]
        for lvl in (1, 2):
            o, rl = finish_lod(n, build(n, lvl), f'{piece}_lod{lvl}')
            r['lods'][f'lod{lvl}'] = rl
            objs.append(o)
        centre_x(objs, dx)
        r['body_length_m'] = round(extents(n)[1] * 2, 4)
        r['pivot_shift_x_m'] = round(-dx, 4)
        if '--export' in argv:
            glb = os.path.join(ROOT, 'game', 'assets', 'models', 'furniture', piece + '.glb')
            bpy.ops.object.select_all(action='DESELECT')
            for o in objs:
                o.select_set(True)
            bpy.ops.export_scene.gltf(filepath=os.path.abspath(glb), export_format='GLB', use_selection=True,
                                      export_yup=True, export_apply=True, export_vertex_color='ACTIVE',
                                      export_image_format='NONE')
            r['glb'] = os.path.relpath(os.path.abspath(glb), os.path.abspath(ROOT))
            with open(os.path.join(ROOT, 'game', 'scenes', 'furniture', piece + '.tscn'), 'w') as f:
                f.write(scene_text(piece, cols) + '\n')
        for o in objs:   # side by side in the saved .blend; the export above is at the origin
            o.location.y = pi * 0.6
        report[piece] = r
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'furn_radiator_a.blend'))
    with open(os.path.join(HERE, 'furn_radiator_a_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    summary = {p: {'tris': r['tris'], 'lod1': r['lods']['lod1']['tris'], 'lod2': r['lods']['lod2']['tris'],
                   'loose': r['loose_parts'], 'open': r['open_parts'], 'sunk': r['sunk_into_mm'],
                   'lod_loose': [r['lods'][k]['loose_parts'] for k in r['lods']],
                   'lod_sunk': [r['lods'][k]['sunk_into_mm'] for k in r['lods']],
                   'joints': r['joints_mm'], 'size': r['size_m'], 'px': r['px_per_m']} for p, r in report.items()}
    print(json.dumps(summary, indent=1))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
