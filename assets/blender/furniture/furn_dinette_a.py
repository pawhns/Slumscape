"""The walk-up kitchen dinette, round 1: furn_table_a and furn_chair_a.

References, listed before the block-out (L-008, L-018, first_pass line 1). The chrome dinette set a
Port Carver walk-up kitchen kept from the 1950s or bought used since:
- furn_table_a: a 36 x 30 in table, 30 in high. A laminate top on a board, its edge wrapped in a
  ribbed aluminium band that stands a little proud and lips over the laminate; a recessed apron
  under the top; four straight 1 1/4 in chrome tube legs at the corners, inside the apron, each on a
  rubber glide cup. The laminate carries the boomerang print, a mug ring and a cigarette burn.
- furn_chair_a: the matching chair, 17 in wide, seat 18 in, 33 in high. 7/8 in chrome tube: the back
  frame one tube from the rear feet up the raked posts and over the top; each side a second tube from
  the front foot up and back along the seat to the post (welded on); a footrest stretcher across the
  front legs; a plywood seat pan on the rails, a boxed vinyl cushion on it with piping round its top;
  a vinyl back pad curved to the sitter, channel-stitched, piped top and bottom, fixed on the posts'
  fronts; rubber glides.

Detail class (bible 11 "Detail marks importance"): ordinary walk-up flats, lean, 60 to 90% of the
Medium prop budget (200-800 tris). Two to four chairs stand at each table, so the chair stays low in
that range.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_dinette_a_tex.py
first:
    python assets/blender/furniture/furn_dinette_a.py [-- --export] [--no-save] [--piece <name>]
--export writes game/assets/models/furniture/<piece>.glb (no images) with LOD0 and the hand-built
<piece>_lod1 / _lod2, and game/scenes/furniture/<piece>.tscn (the table a FurniturePiece with a
StaticBody3D; the chair a RigidBody3D root, movable, saved per flat when moved: bible 13). Prints tris
and QC counts as JSON and writes furn_dinette_a_report.json.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), lowest point at
z = 0, centred on x and y. Slots: 0 'dinette' (laminate and vinyl, tinted per flat), 1 'chrome'. Every
surface UV'd at 128 px/m or less (measured below). Joints in joints_mm (L-035). Slots set after every
bevel; each LOD through topology.clean() (L-033) and triangulated with beauty.
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402
import furn_dinette_a_layout as L  # noqa: E402
import furn_bath_a_layout as BL  # noqa: E402  (the shared metal sheet's bands)

TEX = json.load(open(os.path.join(HERE, 'furn_dinette_a_tex.json')))
PX_M = TEX['px_per_m']
SLOTS = ['dinette', 'chrome']
CONTACT = 0.0025
MATS = []
PIECES = ['furn_table_a', 'furn_chair_a']
WELT = 0.62   # piping faces, vertex grey (sRGB byte, L-032)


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


# ---------------------------------------------------------------- UV and mesh helpers
def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_box(bm, faces, slot, rect):
    """Box-project by dominant axis into rect (u0, v0, u1, v1, sheet metres), squeezed to fit, never
    denser than 1 m per m."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    u0, v0, u1, v1 = rect
    groups = {}
    for f in faces:
        ax = dominant(f.normal)
        groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
    for fs in groups.values():
        ax = dominant(fs[0].normal)
        pts = [planar(l.vert.co, ax) for f in fs for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        ku = min(1.0, (u1 - u0 - 0.02) / max(a1 - a0, 1e-6))
        kv = min(1.0, (v1 - v0 - 0.02) / max(b1 - b0, 1e-6))
        for f in fs:
            for l in f.loops:
                a, b = planar(l.vert.co, ax)
                l[uv].uv = ((u0 + 0.01 + (a - a0) * ku) / tw, (v0 + 0.01 + (b - b0) * kv) / th)


def uv_top(bm, faces, slot, origin, uv0):
    """Planar from above: (x, y) - origin lands at uv0 (sheet metres)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    for f in faces:
        for l in f.loops:
            l[uv].uv = ((uv0[0] + l.vert.co.x - origin[0]) / tw, (uv0[1] + l.vert.co.y - origin[1]) / th)


def uv_band(bm, faces, band):
    """A whole band of the metal sheet (v range in metres), box-projected and squeezed into it."""
    uv_box(bm, faces, 'chrome', (0.0, band[0], sheet_m('chrome')[0], band[1]))


def set_slot(faces, slot):
    for f in faces:
        f.material_index = SLOTS.index(slot)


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


def obj_from(bm, name, shade=None):
    """Material index per face already set. shade: face -> vertex grey (sRGB bytes, L-032)."""
    col = bm.loops.layers.color.new('Col')
    for f in bm.faces:
        s = shade(f) if shade else 1.0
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


def box(name, x0, y0, z0, x1, y1, z1, slot, rect=None, band=None, shade=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    recalc(bm)
    set_slot(bm.faces, slot)
    if band:
        uv_band(bm, list(bm.faces), band)
    else:
        uv_box(bm, list(bm.faces), slot, rect)
    return obj_from(bm, name, shade or down_dark())


def cyl(name, x, y, z0, z1, r, seg, slot, band, r1=None, shade=None):
    """Upright turned part (round hardware is turned, never a box: first_pass line 2)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r1 is None else r1,
                          depth=z1 - z0, matrix=Matrix.Translation((x, y, (z0 + z1) / 2)))
    recalc(bm)
    set_slot(bm.faces, slot)
    sides_f = [f for f in bm.faces if abs(f.normal.z) < 0.9]
    smooth_group(sides_f)
    uv_streak(bm, sides_f, band, lambda l: (l.vert.co.z, (math.atan2(l.vert.co.y - y, l.vert.co.x - x) / (2 * math.pi)) % 1.0), r)
    uv_band(bm, [f for f in bm.faces if f not in sides_f], band)
    return obj_from(bm, name, shade or down_dark())


def arc(c, r, a0, a1, n, axis_u, axis_v):
    """n + 1 points on a circle of radius r round c, from angle a0 to a1, in the plane of axis_u, axis_v."""
    c, u, v = Vector(c), Vector(axis_u), Vector(axis_v)
    return [c + u * (r * math.cos(a0 + (a1 - a0) * i / n)) + v * (r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def uv_streak(bm, faces, band, coord, r):
    """Chrome on a tube or a turned leg: the metal sheet's rows run along the part's length, so its
    bright and dark rows read as reflections streaking down the tube (box projection drew them as
    rings round it, a barber pole). coord(loop) -> (s along the part in metres, k round it in 0..1)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m('chrome')
    circ = 2 * math.pi * r
    kv = min(1.0, (band[1] - band[0] - 0.02) / circ) * 0.9   # the faceted tube is a little narrower than 2 pi r
    lens = [coord(l)[0] for f in faces for l in f.loops]
    ku = min(1.0, (tw - 0.02) / max(max(lens) - min(lens), 1e-6)) * 0.95
    s0 = min(lens)
    for f in faces:
        ks = [coord(l)[1] for l in f.loops]
        wrap = max(ks) - min(ks) > 0.5
        for l, (sv, k) in zip(f.loops, [coord(l) for l in f.loops]):
            if wrap and k < 0.5:
                k += 1.0
            l[uv].uv = ((0.01 + (sv - s0) * ku) / tw, (band[0] + 0.01 + k * circ * kv) / th)


def tube(name, pts, r, sides, slot='chrome', band=BL.CHROME_V):
    """A tube along a path, mitred at the bends (each ring square to the bisector, widened so the wall
    keeps its radius), capped. The ring's frame is carried along by rotating it with each bend (L-029)."""
    bm = bmesh.new()
    pts = [Vector(p) for p in pts]
    d0 = (pts[1] - pts[0]).normalized()
    ref = Vector((0, 0, 1)) if abs(d0.z) < 0.9 else Vector((1, 0, 0))
    side = d0.cross(ref).normalized()
    rings = []
    for i, p in enumerate(pts):
        d_in = (pts[i] - pts[i - 1]).normalized() if i > 0 else None
        d_out = (pts[i + 1] - pts[i]).normalized() if i < len(pts) - 1 else None
        if d_in and d_out:
            side = d_in.rotation_difference(d_out) @ side if i == 1 or True else side
        t = (d_in + d_out).normalized() if d_in and d_out else (d_in or d_out)
        # project the carried side onto the ring's plane
        s = (side - t * side.dot(t)).normalized()
        up = t.cross(s).normalized()
        k = 1.0
        if d_in and d_out:
            k = 1.0 / max(0.35, d_in.dot(t))
        ring = []
        for j in range(sides):
            a = 2 * math.pi * (j + 0.5) / sides
            off = s * math.cos(a) + up * math.sin(a)
            # stretch only along the bend's plane, so the mitre ellipse meets both straight runs
            if d_in and d_out:
                bend_dir = (d_out - d_in)
                if bend_dir.length > 1e-6:
                    bd = (bend_dir - t * bend_dir.dot(t)).normalized()
                    along = off.dot(bd)
                    off = off + bd * along * (k - 1.0)
            q = p + off * r
            # an end standing on the floor or a glide is cut level: slide each point along the tube to
            # the end's height, so a raked leg sits flat (a square cut left 0.8 mm of air on one side)
            if (i == 0 or i == len(pts) - 1) and p.z < 0.05 and abs(t.z) > 0.3:
                q = q + t * ((p.z - q.z) / t.z)
            ring.append(bm.verts.new(q))
        rings.append(ring)
    walls = []
    for a, b in zip(rings, rings[1:]):
        walls += [bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j])) for j in range(sides)]
    caps = [bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[-1])))]
    recalc(bm)
    set_slot(bm.faces, slot)
    smooth_group(walls)
    acc = [0.0]
    for a, b in zip(pts, pts[1:]):
        acc.append(acc[-1] + (b - a).length)
    where = {v: (acc[i], j / sides) for i, ring in enumerate(rings) for j, v in enumerate(ring)}
    uv_streak(bm, walls, band, lambda l: where[l.vert], r)
    uv_band(bm, caps, band)
    return obj_from(bm, name, down_dark(0.72, -0.4))


def rrect(a, b, r, seg):
    """A rounded rectangle's outline (half sizes a, b, corner radius r, seg steps a corner), CCW from above."""
    pts = []
    for cx, cy, a0 in ((a - r, b - r, 0.0), (-a + r, b - r, 90.0), (-a + r, -b + r, 180.0), (a - r, -b + r, 270.0)):
        for i in range(seg + 1):
            t = math.radians(a0 + 90.0 * i / seg)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return pts


def loft(bm, rings, cap0=True, cap1=True):
    """Rings of equal length joined band by band (closed round each ring); returns (bands, caps)."""
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    bands = []
    for a, b in zip(vs, vs[1:]):
        bands.append([bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j])) for j in range(n)])
    caps = []
    if cap0:
        caps.append(bm.faces.new(list(reversed(vs[0]))))
    if cap1:
        caps.append(bm.faces.new(vs[-1]))
    return bands, caps


def ring_of(outline, z, grow=0.0, a=None, b=None):
    """The outline at height z, pushed out by `grow` along x and y in proportion (rounded rect stays
    rounded); a, b: the outline's half sizes."""
    if a is None:
        a = max(abs(p[0]) for p in outline)
        b = max(abs(p[1]) for p in outline)
    return [Vector((x * (a + grow) / a, y * (b + grow) / b, z)) for x, y in outline]


# ---------------------------------------------------------------- furn_table_a
Z_LAM = L.TAB_H - 0.002          # laminate surface: the band lips 2 mm over it
Z_BOARD = Z_LAM - L.TAB_TOP_T    # board underside
Z_APRON = Z_BOARD - L.TAB_APRON_H
A_TOP, B_TOP = L.TAB_W / 2, L.TAB_D / 2


def table_top(lod):
    seg = 3 if lod == 0 else 2
    band_t = 0.0045                     # band from the board's edge to its outer face
    a, b = A_TOP - band_t, B_TOP - band_t
    board = rrect(a, b, L.TAB_R - band_t, seg)
    bm = bmesh.new()
    bands, caps = loft(bm, [[Vector((x, y, Z_BOARD)) for x, y in board], [Vector((x, y, Z_LAM)) for x, y in board]])
    recalc(bm)
    set_slot(bm.faces, 'dinette')
    top = [f for f in bm.faces if f.normal.z > 0.9]
    uv_top(bm, top, 'dinette', (-A_TOP, -B_TOP), (L.LAM_TOP[0], L.LAM_TOP[1]))
    uv_box(bm, [f for f in bm.faces if f not in top], 'dinette', L.LAM_EDGE)
    parts = [obj_from(bm, 'top', down_dark(0.6))]
    # the ribbed band: a closed ring section swept round the board (inner face on the board's edge)
    outer = rrect(A_TOP, B_TOP, L.TAB_R, seg)
    inner = rrect(a, b, L.TAB_R - band_t, seg)   # on the board's edge: the lip and the board meet at 0 mm
    zt, zb = L.TAB_H, L.TAB_H - L.TAB_BAND_H
    zm = (zt + zb) / 2
    lip = rrect(a - 0.0025, b - 0.0025, L.TAB_R - band_t - 0.0025, seg)   # lips 2.5 mm over the laminate
    if lod == 0:
        groove = rrect(A_TOP - 0.0025, B_TOP - 0.0025, L.TAB_R - 0.0025, seg)
        sec = [(lip, zt - 0.0005), (outer, zt - 0.0015), (outer, zm + 0.004), (groove, zm + 0.0015),
               (groove, zm - 0.0015), (outer, zm - 0.004), (outer, zb), (inner, zb), (inner, Z_LAM), (lip, Z_LAM)]
    else:
        sec = [(lip, zt - 0.0005), (outer, zt - 0.0015), (outer, zb), (inner, zb), (inner, Z_LAM), (lip, Z_LAM)]
    bm = bmesh.new()
    vs = [[bm.verts.new((x, y, z)) for x, y in ol] for ol, z in sec]
    n = len(outer)
    faces = []
    for i in range(len(vs)):
        ra, rb = vs[i], vs[(i + 1) % len(vs)]
        faces += [bm.faces.new((ra[j], ra[(j + 1) % n], rb[(j + 1) % n], rb[j])) for j in range(n)]
    recalc(bm)
    set_slot(bm.faces, 'chrome')
    smooth_group([f for f in bm.faces if abs(f.normal.z) < 0.5])
    uv_band(bm, list(bm.faces), BL.CHROME_V)
    parts.append(obj_from(bm, 'band', down_dark(0.66, -0.4)))
    return parts


def table_apron():
    """A rectangular rail frame under the board, inset from the edge (square corners: it is hidden
    from standing height, seen from a chair)."""
    t = 0.018
    a, b = A_TOP - L.TAB_APRON_IN, B_TOP - L.TAB_APRON_IN
    out_r = [(a, b), (-a, b), (-a, -b), (a, -b)]
    in_r = [(a - t, b - t), (-a + t, b - t), (-a + t, -b + t), (a - t, -b + t)]
    bm = bmesh.new()
    rings = [[(x, y, Z_APRON) for x, y in out_r], [(x, y, Z_BOARD) for x, y in out_r],
             [(x, y, Z_BOARD) for x, y in in_r], [(x, y, Z_APRON) for x, y in in_r]]
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    for i in range(4):
        ra, rb = vs[i], vs[(i + 1) % 4]
        for j in range(4):
            bm.faces.new((ra[j], ra[(j + 1) % 4], rb[(j + 1) % 4], rb[j]))
    recalc(bm)
    set_slot(bm.faces, 'dinette')
    uv_box(bm, list(bm.faces), 'dinette', L.LAM_EDGE)
    return obj_from(bm, 'apron', lambda f: 0.62 if f.normal.z < -0.5 else (0.8 if (f.calc_center_median().x ** 2 / a ** 2 + f.calc_center_median().y ** 2 / b ** 2) < 0.8 else 1.0))


def leg_xy():
    t = 0.018
    a, b = A_TOP - L.TAB_APRON_IN - t - L.TAB_LEG_R - 0.0003, B_TOP - L.TAB_APRON_IN - t - L.TAB_LEG_R - 0.0003
    return [(sx * a, sy * b) for sx in (-1, 1) for sy in (-1, 1)]


def build_table(lod):
    parts = table_top(lod)
    if lod <= 1:
        parts.append(table_apron())
    if lod == 2:
        parts = [box('top', -A_TOP, -B_TOP, L.TAB_H - L.TAB_BAND_H, A_TOP, B_TOP, L.TAB_H, 'dinette', rect=L.LAM_TOP)]
    for i, (x, y) in enumerate(leg_xy()):
        if lod == 0:
            parts.append(cyl(f'glide_{i}', x, y, 0.0, L.TAB_FOOT_H, L.TAB_LEG_R + 0.004, 8, 'chrome', BL.RUBBER_V,
                             r1=L.TAB_LEG_R + 0.0015))
            parts.append(cyl(f'leg_{i}', x, y, L.TAB_FOOT_H, Z_BOARD, L.TAB_LEG_R, 8, 'chrome', BL.CHROME_V))
        elif lod == 1:
            parts.append(cyl(f'leg_{i}', x, y, 0.0, Z_BOARD, L.TAB_LEG_R, 6, 'chrome', BL.CHROME_V))
        else:
            r = L.TAB_LEG_R
            parts.append(box(f'leg_{i}', x - r, y - r, 0.0, x + r, y + r, L.TAB_H - L.TAB_BAND_H, 'chrome', band=BL.CHROME_V))
    return parts


# ---------------------------------------------------------------- furn_chair_a
CX = L.CH_W / 2 - L.CH_TUBE_R          # frame tube centre line, x
R = L.CH_TUBE_R
GZ = 0.012                               # glide height: the tubes start on it
RAIL_C = L.CH_RAIL_Z                     # rail tube centre height
PAN_Z0 = RAIL_C + R                      # the pan sits on the rails
PAN_T = 0.012
CUSH_Z0 = PAN_Z0 + PAN_T


def post_y(z):
    """The back post's centre line y at height z (raked back above the seat)."""
    if z <= 0.40:
        return L.CH_REAR_Y + (0.19 - L.CH_REAR_Y) * z / 0.40
    return 0.19 + (L.CH_POST_TOP_Y - 0.19) * (z - 0.40) / 0.42


TOP_Z = 0.862                            # the back frame's top bar centre


def back_frame_path(lod):
    """Rear foot left, up the raked post, round the top corner, across, down the right post."""
    n = 3 if lod == 0 else 1
    rc = 0.045
    pts = [(-CX, post_y(GZ), GZ), (-CX, post_y(0.40), 0.40)]
    zc = TOP_Z - rc
    yc = post_y(zc)
    left = arc((-CX + rc, yc, zc), rc, math.pi, math.pi / 2, n + 1, (1, 0, 0), (0, 0, 1))
    right = arc((CX - rc, yc, zc), rc, math.pi / 2, 0.0, n + 1, (1, 0, 0), (0, 0, 1))
    pts += [tuple(p) for p in left] + [tuple(p) for p in right]
    pts += [(CX, post_y(0.40), 0.40), (CX, post_y(GZ), GZ)]
    # the corner arcs were drawn on a vertical plane at yc: lean them with the posts
    return [(x, y + (post_y(z) - yc if z > zc else 0.0), z) for x, y, z in pts]


def side_rail_path(sx, lod):
    """Front foot up, round into the seat rail, back to the post's centre line (welded there)."""
    rb = 0.03
    pts = [(sx * CX, L.CH_FRONT_Y, GZ), (sx * CX, L.CH_FRONT_Y, RAIL_C - rb)]
    if lod == 0:
        pts += [tuple(p) for p in arc((sx * CX, L.CH_FRONT_Y + rb, RAIL_C - rb), rb, math.pi, math.pi / 2, 2, (0, 1, 0), (0, 0, 1))[1:-1]]
    pts += [(sx * CX, L.CH_FRONT_Y + rb, RAIL_C), (sx * CX, post_y(RAIL_C), RAIL_C)]
    return pts


def seat_cushion(lod):
    x0, y0, x1, y1 = L.CH_SEAT
    a, b = (x1 - x0) / 2, (y1 - y0) / 2
    cy = (y0 + y1) / 2
    ol = rrect(a, b, 0.04, 3 if lod == 0 else 1)
    z0 = CUSH_Z0
    zt = z0 + L.CH_SEAT_T
    if lod == 0:
        spec = [(-0.006, z0), (0.003, z0 + 0.022), (0.0, zt - 0.010), (0.0, zt - 0.004), (-0.012, zt), (-0.07, zt + 0.008)]
    else:
        spec = [(-0.006, z0), (0.002, zt - 0.006), (-0.07, zt + 0.006)]
    rings = [[Vector((p.x, p.y + cy, p.z)) for p in ring_of(ol, z, g, a, b)] for g, z in spec]
    bm = bmesh.new()
    bands, caps = loft(bm, rings)
    recalc(bm)
    set_slot(bm.faces, 'dinette')
    welt = set(bands[2]) if lod == 0 else set()
    top = [f for f in bm.faces if f.normal.z > 0.55]
    uv_top(bm, top, 'dinette', L.SEAT_ORIGIN, (L.SEAT_TOP[0], L.SEAT_TOP[1]))
    uv_box(bm, [f for f in bm.faces if f not in top], 'dinette', L.VINYL)
    return obj_from(bm, 'seat', lambda f: WELT if f in welt else (0.7 if f.normal.z < -0.5 else 1.0))


def back_pad(lod):
    """The pad, curved in plan toward the sitter's back (centre 2 cm behind the ends), raked with the
    posts, its back on the posts' front faces. A section (y, z) swept across x."""
    zb, zt = L.CH_BACK_Z
    t = L.CH_BACK_T
    half = CX + R * 0.2                    # ends just past the posts' centre lines
    stations = [-1.0, -0.75, -0.5, -0.25, 0.0, 0.25, 0.5, 0.75, 1.0] if lod == 0 else [-1.0, 0.0, 1.0]
    sag = 0.02
    rr = 0.008
    if lod == 0:   # (dy from the back face toward the front, z): back bottom, front with piped edges
        sec = [(0.0, zb), (-t + rr, zb), (-t, zb + rr), (-t, zt - rr), (-t + rr, zt), (0.0, zt)]
        welt_cols = {1, 3}     # faces from point 1 to 2 and 3 to 4: the piped edges
    else:
        sec = [(0.0, zb), (-t, zb), (-t, zt), (0.0, zt)]
        welt_cols = set()
    rings = []
    for s in stations:
        x = s * half
        y_off = sag * (1 - s * s)
        # the post is a prism of `sides` faces: its front is a flat face R cos(pi / sides) from the axis
        face = R * math.cos(math.pi / (6 if lod == 0 else 4))
        rings.append([Vector((x, post_y(z) - face + y_off + dy, z)) for dy, z in sec])
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(sec)
    faces, welt = [], set()
    for a, b in zip(vs, vs[1:]):
        for j in range(n):
            f = bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
            faces.append(f)
            if j in welt_cols:
                welt.add(f)
    bm.faces.new(list(reversed(vs[0])))
    bm.faces.new(vs[-1])
    recalc(bm)
    set_slot(bm.faces, 'dinette')
    # front: u along the pad (arc length), v up from the bottom into BACK_FRONT; the rest plain vinyl
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m('dinette')
    front = [f for f in faces if f.normal.y < -0.6]
    for f in front:
        for l in f.loops:
            u = L.BACK_FRONT[0] + 0.01 + (l.vert.co.x + half) * min(1.0, (L.BACK_FRONT[2] - L.BACK_FRONT[0] - 0.02) / (2 * half))
            v = L.BACK_FRONT[1] + 0.005 + (l.vert.co.z - zb) * min(1.0, (L.BACK_FRONT[3] - L.BACK_FRONT[1] - 0.01) / (zt - zb))
            l[uv].uv = (u / tw, v / th)
    uv_box(bm, [f for f in bm.faces if f not in front], 'dinette', L.VINYL)
    return obj_from(bm, 'back_pad', lambda f: WELT if f in welt else (0.72 if f.normal.y > 0.6 or f.normal.z < -0.5 else 1.0))


def build_chair(lod):
    if lod == 2:   # past 20 m: seat block, back slab, four legs
        x0, y0, x1, y1 = L.CH_SEAT
        parts = [box('seat', x0, y0, PAN_Z0 - 0.02, x1, y1, CUSH_Z0 + L.CH_SEAT_T, 'dinette', rect=L.VINYL)]
        zb, zt = L.CH_BACK_Z
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            z = zb if v.co.z < 0 else TOP_Z + R
            y = post_y(z) + (R if v.co.y > 0 else -R - L.CH_BACK_T)
            v.co = Vector((CX + R if v.co.x > 0 else -CX - R, y, z))
        recalc(bm)
        set_slot(bm.faces, 'dinette')
        uv_box(bm, list(bm.faces), 'dinette', L.VINYL)
        parts.append(obj_from(bm, 'back_pad', down_dark()))
        for sx in (-1, 1):
            for y in (L.CH_FRONT_Y, None):
                yy = y if y is not None else post_y(0.2)
                parts.append(box('leg', sx * CX - R, yy - R, 0.0, sx * CX + R, yy + R, PAN_Z0 - 0.02, 'chrome', band=BL.CHROME_V))
        return parts
    sides = 6 if lod == 0 else 4
    parts = [tube('back_frame', back_frame_path(lod), R, sides)]
    for k, sx in enumerate((-1, 1)):
        parts.append(tube(f'rail_{k}', side_rail_path(sx, lod), R, sides))
    if lod == 0:
        parts.append(tube('stretcher', [(-CX, L.CH_FRONT_Y, 0.15), (CX, L.CH_FRONT_Y, 0.15)], R * 0.8, 6))
        for i, (x, y) in enumerate([(-CX, L.CH_FRONT_Y), (CX, L.CH_FRONT_Y), (-CX, post_y(0.0)), (CX, post_y(0.0))]):
            parts.append(cyl(f'glide_{i}', x, y, 0.0, GZ, R / math.cos(math.pi / 6) + 0.004, 6, 'chrome', BL.RUBBER_V,
                             r1=R / math.cos(math.pi / 6) + 0.0015))   # its flat sides clear the tube's corners
    else:   # the tubes reach the floor
        for p in parts:
            for v in p.data.vertices:
                if abs(v.co.z - GZ) < R * 1.5 and v.co.z < 0.05:
                    v.co.z -= GZ
    x0, y0, x1, y1 = L.CH_SEAT
    parts.append(box('pan', -CX - R + 0.004, y0 + 0.012, PAN_Z0, CX + R - 0.004, post_y(0.42) - R - 0.004, CUSH_Z0,
                     'dinette', rect=L.VINYL, shade=lambda f: 0.45))
    parts.append(seat_cushion(lod))
    parts.append(back_pad(lod))
    return parts


BUILDERS = {'furn_table_a': build_table, 'furn_chair_a': build_chair}
# tube ends welded into another tube: sunk on purpose, not counted as a fault (the weld is the joint)
WELDS = {('rail_0', 'back_frame'), ('rail_1', 'back_frame'), ('stretcher', 'rail_0'), ('stretcher', 'rail_1')}
WELDS |= {(b, a) for a, b in WELDS}


# ---------------------------------------------------------------- QC (as furn_bath_a.py)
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
    for i, o in enumerate(parts):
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


def closed(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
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


def base(name):
    return name.split('.')[0]


def intersections(parts, depth=0.001):
    t = [bvh(o) for o in parts]
    shut = [closed(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b or not shut[b] or (base(parts[a].name), base(parts[b].name)) in WELDS:
                continue
            worst = 0.0
            for v in t[a][0]:
                if inside(t[b][1], v):
                    worst = max(worst, t[b][1].find_nearest(v)[3])
            if worst > depth:
                bad.append((parts[a].name, parts[b].name, round(worst * 1000, 1)))
    return bad


def joint_report(name, parts):
    """Each resting part's worst distance to what holds it (L-035), mm: 0 means seated."""
    by = {}
    for o in parts:
        by.setdefault(base(o.name), []).append(o)
    trees = {k: [bvh(o) for o in v] for k, v in by.items()}

    def worst(part, pick, onto):
        w = 0.0
        for o in by.get(part, []):
            for v in pick([o.matrix_world @ p.co for p in o.data.vertices]):
                if onto == 'floor':
                    d = abs(v.z)
                elif any(inside(t[1], v) for k in onto for t in trees.get(k, [])):
                    d = 0.0
                else:
                    d = min(t[1].find_nearest(v)[3] for k in onto for t in trees.get(k, []))
                w = max(w, d)
        return round(w * 1000, 2)

    def lowest(vs):
        z = min(v.z for v in vs)
        return [v for v in vs if v.z < z + 1e-5]

    def highest(vs):
        z = max(v.z for v in vs)
        return [v for v in vs if v.z > z - 1e-5]
    r = {}
    if name == 'furn_table_a':
        for i in range(4):
            r[f'glide_{i}_on_floor'] = worst(f'glide_{i}', lowest, 'floor')
            r[f'leg_{i}_on_glide'] = worst(f'leg_{i}', lowest, [f'glide_{i}'])
            r[f'leg_{i}_under_board'] = worst(f'leg_{i}', highest, ['top'])
        r['apron_under_board'] = worst('apron', highest, ['top'])
        r['band_round_board'] = worst('band', lambda vs: [v for v in vs if Z_BOARD < v.z < Z_LAM and
                                                          (v.x ** 2 / A_TOP ** 2 + v.y ** 2 / B_TOP ** 2) < 1.0
                                                          and max(abs(v.x) - A_TOP + 0.006, abs(v.y) - B_TOP + 0.006) > -0.01], ['top'])
        r['band_lip_on_laminate'] = worst('band', lambda vs: [v for v in vs if abs(v.z - Z_LAM) < 1e-4], ['top'])
    else:
        for i in range(4):
            r[f'glide_{i}_on_floor'] = worst(f'glide_{i}', lowest, 'floor')
        r['frame_on_glides'] = worst('back_frame', lowest, ['glide_2', 'glide_3'])
        r['rails_on_glides'] = max(worst(f'rail_{k}', lowest, [f'glide_{k}']) for k in range(2))
        r['rail_ends_in_posts'] = max(worst(f'rail_{k}', lambda vs: [v for v in vs if v.y > max(w.y for w in vs) - 1e-4], ['back_frame']) for k in range(2))
        r['stretcher_ends_in_legs'] = worst('stretcher', lambda vs: [v for v in vs if abs(abs(v.x) - max(abs(w.x) for w in vs)) < 1e-4], ['rail_0', 'rail_1'])
        r['pan_on_rails'] = worst('pan', lambda vs: [v for v in lowest(vs) if abs(abs(v.x) - CX) < R * 0.5], ['rail_0', 'rail_1'])
        r['seat_on_pan'] = worst('seat', lambda vs: [v for v in lowest(vs) if abs(v.x) < 0.15 and abs(v.y - (L.CH_SEAT[1] + L.CH_SEAT[3]) / 2) < 0.15], ['pan'])
        r['pad_back_on_posts'] = worst('back_pad', lambda vs: [v for v in vs if abs(v.x) > max(abs(w.x) for w in vs) - 1e-4 and
                                                               v.y > post_y(v.z) - R - 1e-4 and abs(v.x) > CX], ['back_frame'])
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
    bm = bmesh.new()
    bm.from_mesh(o.data)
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


def finish_lod(piece, parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    joints = joint_report(piece, parts) if with_joints else None
    shut = {o.name: closed(o) for o in parts}
    o = join(parts, name)
    bm = bmesh.new()
    bm.from_mesh(o.data)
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


def godot_box(a, b):
    return {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
            'centre': [round((a.x + b.x) / 2, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]}


def colliders(piece, parts):
    """R3: within 2 cm of the mesh, none bigger than what is seen. The chair is a RigidBody, so its
    lower box reaches the floor (it stands on its legs) and the back box sits on it."""
    lo, hi = aabb(parts)
    if piece == 'furn_table_a':
        top = aabb([o for o in parts if base(o.name) in ('top', 'band', 'apron')])
        out = {'top': godot_box(*top)}
        for i in range(4):
            out[f'leg_{i}'] = godot_box(*aabb([o for o in parts if base(o.name) in (f'leg_{i}', f'glide_{i}')]))
        return out
    seat_top = max((o.matrix_world @ v.co).z for o in parts if base(o.name) == 'seat' for v in o.data.vertices)
    low = (Vector((lo.x, lo.y, 0.0)), Vector((hi.x, post_y(seat_top) + R, seat_top)))
    back = aabb([o for o in parts if base(o.name) in ('back_pad', 'back_frame')])
    back = (Vector((back[0].x, post_y(seat_top) - R - L.CH_BACK_T, seat_top)), back[1])
    return {'low': godot_box(*low), 'back': godot_box(*back)}


def scene_text(piece, cols):
    """FurniturePiece root (the chair a RigidBody3D: movable, saved when moved), the glb with both
    materials on every LOD, LODs at 10 m and 20 m (margins 0: L-034), box colliders."""
    din, metal = TEX['dinette']['texture'], TEX['chrome']['texture']
    chair = piece == 'furn_chair_a'
    n = 5 + len(cols)
    s = [f'[gd_scene load_steps={n} format=3]', '',
         '[ext_resource type="Script" path="res://scripts/props/furniture_piece.gd" id="1"]',
         f'[ext_resource type="PackedScene" path="res://assets/models/furniture/{piece}.glb" id="2"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{din}" id="3"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{metal}" id="4"]', '']
    for mid, slot, tex in (('mat_dinette', 'dinette', '3'), ('mat_chrome', 'chrome', '4')):
        s += [f'[sub_resource type="StandardMaterial3D" id="{mid}"]', f'resource_name = "{slot}"',
              'vertex_color_use_as_albedo = true', f'albedo_texture = ExtResource("{tex}")', 'texture_filter = 2',
              'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '']
    for k, b in cols.items():
        s += [f'[sub_resource type="BoxShape3D" id="col_{k}"]', 'size = Vector3(%s, %s, %s)' % tuple(b['size']), '']
    if chair:
        s += [f'[node name="{piece}" type="RigidBody3D"]', 'mass = 6.0', 'can_sleep = true', 'sleeping = true']
    else:
        s += [f'[node name="{piece}" type="Node3D"]']
    s += ['script = ExtResource("1")', 'tint_surface = &"dinette"', '',
          '[node name="model" parent="." instance=ExtResource("2")]', '']
    for i, (suf, b, e) in enumerate((('', 0, 10.0), ('_lod1', 10.0, 20.0), ('_lod2', 20.0, 0))):
        s += [f'[node name="{piece}{suf}" parent="model" index="{i}"]',
              'surface_material_override/0 = SubResource("mat_dinette")',
              'surface_material_override/1 = SubResource("mat_chrome")']
        if b:
            s.append(f'visibility_range_begin = {b}')
        if e:
            s.append(f'visibility_range_end = {e}')
        s.append('')
    parent = '.'
    if not chair:
        s += ['[node name="StaticBody3D" type="StaticBody3D" parent="."]', '']
        parent = 'StaticBody3D'
    for k, b in cols.items():
        s += [f'[node name="{k}" type="CollisionShape3D" parent="{parent}"]',
              'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)' % tuple(b['centre']),
              f'shape = SubResource("col_{k}")', '']
    return '\n'.join(s)


def main(argv):
    global MATS
    clean_scene()
    MATS = [mat('dinette', os.path.join(ROOT, 'game', 'assets', 'textures', 'props', TEX['dinette']['texture'])),
            mat('chrome', os.path.join(ROOT, 'game', 'assets', 'textures', 'props', TEX['chrome']['texture']))]
    report = {}
    only = argv[argv.index('--piece') + 1] if '--piece' in argv else None
    for pi, piece in enumerate(PIECES):
        if only and piece != only:
            continue
        coll = bpy.data.collections.new(piece)
        bpy.context.scene.collection.children.link(coll)
        bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[piece]
        parts = BUILDERS[piece](0)
        lo, hi = aabb(parts)
        cols = colliders(piece, parts)
        o0, r = finish_lod(piece, parts, piece, with_joints=True)
        r = {'asset': piece, 'budget': '200-800 (Medium prop)', **r, 'colliders': cols,
             'mesh_aabb_godot': godot_box(lo, hi), 'lods': {}}
        objs = [o0]
        for lvl in (1, 2):
            o, rl = finish_lod(piece, BUILDERS[piece](lvl), f'{piece}_lod{lvl}')
            r['lods'][f'lod{lvl}'] = rl
            objs.append(o)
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
        for o in objs:
            o.location.x = pi * 2.0
        report[piece] = r
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'furn_dinette_a.blend'))
    with open(os.path.join(HERE, 'furn_dinette_a_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    summary = {p: {'tris': r['tris'], 'lod1': r['lods']['lod1']['tris'], 'lod2': r['lods']['lod2']['tris'],
                   'loose': r['loose_parts'], 'open': r['open_parts'], 'sunk': r['sunk_into_mm'],
                   'joints': r['joints_mm'], 'size': r['size_m'], 'px': r['px_per_m']} for p, r in report.items()}
    print(json.dumps(summary, indent=1))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
