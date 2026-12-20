"""The walk-up nightstands, round 1: furn_nightstand_a (1950s maple) and furn_nightstand_b (1970s colonial pine).

Reference, listed before the block-out (L-008, L-010, first_pass line 1). A Port Carver walk-up bedroom in
2003 has whatever nightstand came with the bed or off the curb, so two real types, as different in outline
as they can be (first_pass line 6: neighbours differ in silhouette, not only paint):
- furn_nightstand_a, a 1950s maple nightstand (Heywood-Wakefield / Kroehler pattern), 0.46 x 0.36 m case:
  four square tapered legs splayed outward, each in a brass sabot (shoe); a case of 18 mm panels (two
  sides, bottom, back, a divider) holding one drawer over an open cubby; the drawer front sits 20 mm back
  in the case (a shadow line round it) with a turned brass knob; a 25 mm top overhanging front and sides
  with a chamfered front edge, a low gallery lip along its back and sides that stops a clock sliding off.
  The cubby's inside is dark (a dark back board, shaded sides and floor).
- furn_nightstand_b, a 1970s colonial two-drawer nightstand (Ethan Allen / Sears pattern), 0.48 x 0.38 m:
  a bracket-foot apron with a scalloped cut between the feet (front and sides), a moulding over it, a
  plain case, two lipped drawer fronts standing 20 mm proud with bevelled edges, a turned wooden knob on
  each, and a top with a moulded (stepped ogee) edge overhanging front and sides.
Both: top at 0.625 / 0.64 m, about level with a mattress top (the bed's is 0.55 to 0.6 m).

Detail class (bible 11 "Detail marks importance"): ordinary walk-up flats, so lean: 60 to 90% of the
Medium prop budget (200-800 tris). Hero flats (Carver Arms) get the same model.

Run with Blender 5.1 or the bpy 5.1 wheel (paths relative to this file); run furn_nightstand_a_tex.py first:
    python assets/blender/furniture/furn_nightstand_a.py [-- --export] [--no-save]
--export writes game/assets/models/furniture/<piece>.glb (no images: the scene's materials carry the
texture) with LOD0 and the hand-built <piece>_lod1 / _lod2, and game/scenes/furniture/<piece>.tscn with
its colliders. Prints tris and QC counts as JSON and writes furn_nightstand_a_report.json.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y) goes to
the wall, lowest point at z = 0, centred on x and y. Material slots: 0 'wood' (tinted per flat), 1
'hardware' (brass, never tinted); both on one sheet. UVs at 128 px/m exactly, grain along each part's
grain axis (measured below). Joints (L-035, first_pass line 4): measured in joints_mm. Each LOD goes
through assets/blender/topology.py clean() (L-033) and is triangulated with beauty.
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
import furn_nightstand_a_layout as L  # noqa: E402

TEX = json.load(open(os.path.join(HERE, 'furn_nightstand_a_tex.json')))
SLOTS = ['wood', 'hardware']
CONTACT = 0.0025
MATS = []
AX = {'x': 0, 'y': 1, 'z': 2}
PIECES = ['furn_nightstand_a', 'furn_nightstand_b']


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


# ---------------------------------------------------------------- mesh helpers
def recalc(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()


def obj_from(bm, name, shade):
    """shade: face -> vertex grey (L-032)."""
    col = bm.loops.layers.color.new('Col')
    for f in bm.faces:
        s = shade(f)
        for lp in f.loops:
            lp[col] = (s, s, s, 1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    for m in MATS:
        o.data.materials.append(m)
    return o


def uv_grain(bm, grain, origin, lo):
    """Planar 1 m : 1 m. The sheet's u runs along the grain axis; faces cut across the grain go to the
    end-grain island. origin: (u0, v0) of the part's island, lo: the part's min corner."""
    uv = bm.loops.layers.uv.verify()
    tw, th = L.SHEET_M
    g = AX[grain]
    for f in bm.faces:
        n = [abs(c) for c in f.normal]
        na = n.index(max(n))
        if na == g:   # end grain: the two axes across it
            a, b = [i for i in range(3) if i != g]
            u0, v0 = L.END_GRAIN
            ua, va = a, b
        else:
            ua = g
            va = [i for i in range(3) if i not in (g, na)][0]
            u0, v0 = origin
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = ((u0 + co[ua] - lo[ua]) / tw, (v0 + co[va] - lo[va]) / th)


def uv_planar(bm, faces, origin, axis, lo):
    uv = bm.loops.layers.uv.verify()
    tw, th = L.SHEET_M
    a, b = [i for i in range(3) if i != axis]
    for f in faces:
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = ((origin[0] + co[a] - lo[a]) / tw, (origin[1] + co[b] - lo[b]) / th)


def set_slot(faces, slot):
    for f in faces:
        f.material_index = SLOTS.index(slot)


def shade_default(dark=None):
    """Down-facing faces darker (the lower bevel reads as shadow, L-027, L-041); dark(f) -> value for
    faces that only show inside a gap or the cubby (L-038)."""
    def s(f):
        if dark is not None:
            d = dark(f)
            if d is not None:
                return d
        if f.normal.z < -0.5:
            return 0.62
        if f.normal.z < -0.05:   # a bevel looking down
            return 0.8
        return 1.0
    return s


def loft(name, rings, axis='z', slot='wood', grain='x', origin=(0.0, 0.0), shade=None, sides=None):
    """A closed solid lofted through rectangles. rings: [(a0, b0, a1, b1, t)] with (a, b) the two axes
    across `axis` (z: (x, y); y: (x, z); x: (y, z)) and t along it, in order. sides: optional per-ring
    corner chamfer c (8 corners), as [(..., t, c)] by giving a 6th value. Caps on both ends."""
    bm = bmesh.new()

    def at(a, b, t):
        if axis == 'z':
            return Vector((a, b, t))
        if axis == 'y':
            return Vector((a, t, b))
        return Vector((t, a, b))
    vrings = []
    for r in rings:
        a0, b0, a1, b1, t = r[:5]
        c = r[5] if len(r) > 5 else 0.0
        if c > 0:
            pts = [(a0 + c, b0), (a1 - c, b0), (a1, b0 + c), (a1, b1 - c), (a1 - c, b1), (a0 + c, b1), (a0, b1 - c), (a0, b0 + c)]
        else:
            pts = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
        vrings.append([bm.verts.new(at(a, b, t)) for a, b in pts])
    n = len(vrings[0])
    for ra, rb in zip(vrings, vrings[1:]):
        for j in range(n):
            bm.faces.new((ra[j], ra[(j + 1) % n], rb[(j + 1) % n], rb[j]))
    bm.faces.new(vrings[0])
    bm.faces.new(list(reversed(vrings[-1])))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)   # rings that share an edge (a straight step)
    recalc(bm)
    set_slot(bm.faces, slot)
    lo = [min(v.co[i] for v in bm.verts) for i in range(3)]
    uv_grain(bm, grain, origin, lo)
    return obj_from(bm, name, shade or shade_default())


def box(name, x0, y0, z0, x1, y1, z1, **kw):
    return loft(name, [(x0, y0, x1, y1, z0), (x0, y0, x1, y1, z1)], 'z', **kw)


def outline_prism(name, pts, axis, t0, t1, grain, origin, shade=None, slot='wood'):
    """A concave outline (a, b) extruded along axis from t0 to t1 (y: (x, z) outline; x: (y, z))."""
    bm = bmesh.new()

    def at(p, t):
        return Vector((p[0], t, p[1])) if axis == 'y' else Vector((t, p[0], p[1]))
    r0 = [bm.verts.new(at(p, t0)) for p in pts]
    r1 = [bm.verts.new(at(p, t1)) for p in pts]
    n = len(pts)
    for j in range(n):
        bm.faces.new((r0[j], r0[(j + 1) % n], r1[(j + 1) % n], r1[j]))
    bm.faces.new(r0)
    bm.faces.new(list(reversed(r1)))
    recalc(bm)
    set_slot(bm.faces, slot)
    lo = [min(v.co[i] for v in bm.verts) for i in range(3)]
    uv_grain(bm, grain, origin, lo)
    return obj_from(bm, name, shade or shade_default())


def turned(name, profile, seg, slot, origin, centre, shade=None):
    """A turned part along -y (out of a drawer front): profile [(r, t)], t from the face outward; r = 0
    closes to a point. Round hardware is turned, never a box (first_pass line 2)."""
    bm = bmesh.new()
    cx, cy, cz = centre
    rings = []
    for r, t in profile:
        ring = []
        for i in range(seg if r > 0 else 1):
            ang = 2 * math.pi * (i + 0.5) / seg
            ring.append(bm.verts.new((cx + r * math.cos(ang), cy - t, cz + r * math.sin(ang))))
        rings.append(ring)
    for ra, rb in zip(rings, rings[1:]):
        if len(ra) == 1:
            for i in range(seg):
                bm.faces.new((ra[0], rb[(i + 1) % seg], rb[i]))
        elif len(rb) == 1:
            for i in range(seg):
                bm.faces.new((ra[i], ra[(i + 1) % seg], rb[0]))
        else:
            for i in range(seg):
                bm.faces.new((ra[i], ra[(i + 1) % seg], rb[(i + 1) % seg], rb[i]))
    if len(rings[0]) > 1:
        bm.faces.new(rings[0])
    if len(rings[-1]) > 1:
        bm.faces.new(list(reversed(rings[-1])))
    recalc(bm)
    set_slot(bm.faces, slot)
    for f in bm.faces:
        f.smooth = True
    lo = [min(v.co[i] for v in bm.verts) for i in range(3)]
    uv_planar(bm, list(bm.faces), origin, 1, lo)
    return obj_from(bm, name, shade or shade_default())


# ---------------------------------------------------------------- furn_nightstand_a (1950s maple)
def build_a(lod):
    W, D, T = L.A_W, L.A_D, L.A_T
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    zb, zt = L.A_LEG_H, L.A_CASE_TOP
    band = L.BAND['a']
    U = lambda u: (band[0] + u, band[1])   # an island in band A at u  # noqa: E731
    parts = []
    # what only shows inside the cubby: faces looking into it (L-038)
    zc0, zc1 = zb + T, L.A_SHELF_Z

    def cubby_dark(f):
        c = f.calc_center_median()
        if zc0 - 1e-4 <= c.z <= zc1 + 1e-4 and y0 + 0.001 < c.y < y1 - T + 0.001 and x0 + T - 0.001 <= c.x <= x1 - T + 0.001:
            return 0.5
        if abs(c.x) < W / 2 - T + 1e-4 and zc0 - 1e-4 <= c.z <= zc1 + 1e-4 and c.y > y0:   # inner faces of sides, back's front
            n = f.normal
            if n.y < -0.9 and c.y >= y1 - T - 1e-4:   # the hardboard back, darker than the sides
                return 0.36
            if abs(n.x) > 0.9 and abs(c.x) >= W / 2 - T - 1e-4:
                return 0.5
        return None
    inner = shade_default(cubby_dark)
    parts.append(box('side_l', x0, y0, zb, x0 + T, y1, zt, grain='z', origin=U(0.55), shade=inner))
    parts.append(box('side_r', x1 - T, y0, zb, x1, y1, zt, grain='z', origin=U(0.55), shade=inner))
    parts.append(box('bottom', x0 + T, y0, zb, x1 - T, y1 - T, zb + T, grain='x', origin=U(0.0), shade=inner))
    # the back board: hardboard, dark, between the sides from the bottom to the top
    parts.append(box('back', x0 + T, y1 - T, zb, x1 - T, y1, zt, grain='x', origin=U(1.0),
                     shade=inner))
    parts.append(box('divider', x0 + T, y0, L.A_SHELF_Z, x1 - T, y1 - T, L.A_SHELF_Z + T, grain='x', origin=U(0.0),
                     shade=inner))
    # drawer front: fills the opening between the sides, the divider and the top, 20 mm back
    df_y0 = y0 + L.A_DRAWER_SET
    dz0, dz1 = L.A_SHELF_Z + T, zt
    if lod == 0:   # a bevelled face: the front face stands on a 5 mm chamfer all round
        c = 0.005
        parts.append(loft('drawer', [(x0 + T, dz0, x1 - T, dz1, df_y0 + T), (x0 + T, dz0, x1 - T, dz1, df_y0 + c),
                                     (x0 + T + c, dz0 + c, x1 - T - c, dz1 - c, df_y0)], 'y', grain='x', origin=U(0.55)))
    else:
        parts.append(box('drawer', x0 + T, df_y0, dz0, x1 - T, df_y0 + T, dz1, grain='x', origin=U(0.55)))
    # top: chamfered front and side edges underneath, flush at the back
    to = L.A_TOP_OVER
    tx0, tx1, ty0, ty1 = x0 - to, x1 + to, y0 - to, y1
    z0, z1 = zt, zt + L.A_TOP_T
    if lod <= 1:
        ch = 0.008
        parts.append(loft('top', [(tx0 + ch, ty0 + ch, tx1 - ch, ty1, z0), (tx0, ty0, tx1, ty1, z0 + ch),
                                  (tx0, ty0, tx1, ty1, z1)], 'z', grain='x', origin=U(L.TOP_U)))
    else:
        parts.append(box('top', tx0, ty0, zt, tx1, ty1, z1, grain='x', origin=U(L.TOP_U)))
    if lod == 0:   # the gallery: a lip along the back and down both sides, its front ends rounded off by a chamfer
        gh, gt = L.A_GALLERY_H, L.A_GALLERY_T
        parts.append(box('gallery_back', tx0, ty1 - gt, z1, tx1, ty1, z1 + gh, grain='x', origin=U(0.0)))
        for nm, gx0, gx1 in (('gallery_l', tx0, tx0 + gt), ('gallery_r', tx1 - gt, tx1)):
            parts.append(loft(nm, [(gx0, ty1 - gt, gx1, ty0 + 0.09, z1), (gx0, ty1 - gt, gx1, ty0 + 0.09, z1 + gh * 0.45),
                                   (gx0, ty1 - gt, gx1, ty0 + 0.09 + gh * 0.55, z1 + gh)], 'z', grain='y', origin=U(1.25)))
    # knob: turned brass, centred on the drawer
    kz = (dz0 + dz1) / 2
    if lod == 0:
        prof = [(0.016, 0.0), (0.016, 0.003), (0.006, 0.005), (0.006, 0.013), (0.012, 0.017), (0.015, 0.023),
                (0.012, 0.029), (0.0, 0.031)]
        parts.append(turned('knob', prof, 12, 'hardware', L.BRASS, (0.0, df_y0, kz)))
    elif lod == 1:
        parts.append(turned('knob', [(0.015, 0.0), (0.015, 0.023), (0.0, 0.031)], 6, 'hardware', L.BRASS, (0.0, df_y0, kz)))
    # legs: square, tapered, splayed; brass sabots on LOD0 and 1
    sh = L.A_SABOT_H if lod <= 1 else 0.0
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        lt, lb = L.A_LEG_TOP / 2, L.A_LEG_BOT / 2
        ctx = sx * (W / 2 - L.A_LEG_IN - lt)
        cty = sy * (D / 2 - L.A_LEG_IN - lt)
        cbx, cby = ctx + sx * L.A_LEG_SPLAY, cty + sy * L.A_LEG_SPLAY

        def ring(z, half, c=0.0):
            k = (zb - z) / zb   # 0 at the top, 1 at the floor
            cx, cy = ctx + (cbx - ctx) * k, cty + (cby - cty) * k
            return (cx - half, cy - half, cx + half, cy + half, z, c)

        def half(z):
            return lt + (lb - lt) * (zb - z) / zb
        cham = 0.004 if lod == 0 else 0.0
        parts.append(loft(f'leg_{i}', [ring(sh, half(sh), cham * 0.75), ring(zb, lt, cham)], 'z', grain='z',
                          origin=U(L.A_LEG_ISL)))
        if sh > 0:
            parts.append(loft(f'sabot_{i}', [ring(0.0, half(0.0), cham * 0.7), ring(sh, half(sh), cham * 0.75)], 'z',
                              slot='hardware', grain='z', origin=L.BRASS))
    return parts


JOINTS_A = [   # (key, part, pick, onto): onto 'floor' or part names
    ('legs_under_case_bottom', 'leg_{i}', 'high', ['bottom']),
    ('legs_on_sabots', 'leg_{i}', 'low', ['sabot_{i}']),
    ('sabots_on_floor', 'sabot_{i}', 'low', 'floor'),
    ('sides_on_legs_level', 'side_l', 'low', 'floor_z'),
    ('top_on_sides', 'top', 'low', ['side_l', 'side_r', 'back']),
    ('drawer_between_sides_l', 'drawer', 'xmin', ['side_l']),
    ('drawer_between_sides_r', 'drawer', 'xmax', ['side_r']),
    ('drawer_on_divider', 'drawer', 'low', ['divider']),
    ('drawer_under_top', 'drawer', 'high', ['top']),
    ('knob_on_drawer', 'knob', 'ymax', ['drawer']),
    ('divider_on_sides', 'divider', 'xmin', ['side_l']),
    ('gallery_on_top', 'gallery_back', 'low', ['top']),
    ('gallery_sides_on_top', 'gallery_l', 'low', ['top']),
]


# ---------------------------------------------------------------- furn_nightstand_b (1970s colonial)
def apron_outline(span, foot, arch, h, seg):
    """Bracket feet at both ends, a scalloped cut between them: (a, z) points round the outline."""
    a0, a1 = -span / 2, span / 2
    pts = [(a0, 0.0), (a0 + foot, 0.0)]
    # the foot's inner edge rises in a short ogee, then the arch spans to the other foot
    pts.append((a0 + foot, 0.012))
    inner = span / 2 - foot - 0.01
    for k in range(seg + 1):
        t = k / seg
        a = a0 + foot + 0.01 + t * inner * 2
        z = 0.012 + (arch - 0.012) * math.sin(math.pi * t) ** 0.6
        pts.append((a, z))
    pts.append((a1 - foot, 0.012))
    pts += [(a1 - foot, 0.0), (a1, 0.0), (a1, h), (a0, h)]
    # the arch's first and last points sit on the feet's inner ogee tops
    return pts


def build_b(lod):
    W, D = L.B_W, L.B_D
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    band = L.BAND['b']
    U = lambda u: (band[0] + u, band[1])  # noqa: E731
    parts = []
    t = L.B_APRON_T
    h = L.B_BASE_H
    seg = 6 if lod == 0 else 2
    if lod <= 1:
        front = apron_outline(W, L.B_FOOT_W, L.B_ARCH_H, h, seg)
        parts.append(outline_prism('apron_front', front, 'y', y0, y0 + t, 'x', U(0.55)))
        side = apron_outline(D - t, L.B_FOOT_W - t, L.B_ARCH_H, h, seg)
        sy = (y0 + t + y1) / 2   # sides run from behind the front apron to the back
        for nm, xa, xb in (('apron_l', x0, x0 + t), ('apron_r', x1 - t, x1)):
            pts = [(p[0] + sy, p[1]) for p in side]
            parts.append(outline_prism(nm, pts, 'x', xa, xb, 'y', U(0.55)))
        parts.append(box('apron_back', x0 + t, y1 - t, 0.0, x1 - t, y1, h, grain='x', origin=U(1.05)))
    else:
        parts.append(box('apron_front', x0, y0, 0.0, x1, y1, h, grain='x', origin=U(0.55)))
    # plinth moulding: a board over the apron, standing proud front and sides with a chamfer
    po = L.B_PLINTH_OVER
    p0, p1 = L.B_PLINTH
    if lod <= 1:
        c = 0.006
        parts.append(loft('plinth', [(x0, y0, x1, y1, p0), (x0 - po, y0 - po, x1 + po, y1, p0 + 0.006),
                                     (x0 - po, y0 - po, x1 + po, y1, p1 - c), (x0 - po + c, y0 - po + c, x1 + po - c, y1, p1)],
                          'z', grain='x', origin=U(0.55)))
    else:
        parts.append(box('plinth', x0 - po, y0 - po, p0, x1 + po, y1, p1, grain='x', origin=U(0.55)))
    c0, c1 = L.B_CASE
    parts.append(box('case', x0, y0, c0, x1, y1, c1, grain='z', origin=U(0.55)))
    # top: stepped ogee edge, overhanging front and sides, flush at the back
    to = L.B_TOP_OVER
    tz0, tz1 = c1, c1 + L.B_TOP_T
    tx0, tx1, ty0 = x0 - to, x1 + to, y0 - to
    if lod <= 1:
        parts.append(loft('top', [(x0, y0, x1, y1, tz0),
                                  (tx0 + 0.006, ty0 + 0.006, tx1 - 0.006, y1, tz0 + 0.006),
                                  (tx0, ty0, tx1, y1, tz0 + 0.012), (tx0, ty0, tx1, y1, tz1 - 0.005),
                                  (tx0 + 0.005, ty0 + 0.005, tx1 - 0.005, y1, tz1)], 'z', grain='x', origin=U(L.TOP_U)))
    else:
        parts.append(box('top', tx0, ty0, tz0, tx1, y1, tz1, grain='x', origin=U(L.TOP_U)))
    # two lipped drawers, proud of the case front, bevelled
    m, g = L.B_DRAWER_MARGIN, L.B_DRAWER_GAP
    dz = [(c0 + m, (c0 + c1) / 2 - g / 2), ((c0 + c1) / 2 + g / 2, c1 - m)]
    knob_prof = [(0.011, 0.0), (0.011, 0.002), (0.006, 0.006), (0.009, 0.014), (0.017, 0.022), (0.018, 0.027),
                 (0.014, 0.032), (0.0, 0.034)]
    for k, (za, zb) in enumerate(dz):
        dx0, dx1 = x0 + m, x1 - m
        pr = L.B_DRAWER_PROUD
        if lod <= 1:
            bv = 0.008
            parts.append(loft(f'drawer_{k}', [(dx0, za, dx1, zb, y0), (dx0, za, dx1, zb, y0 - pr * 0.4),
                                              (dx0 + bv, za + bv, dx1 - bv, zb - bv, y0 - pr)], 'y', grain='x',
                              origin=U(0.0 if k == 0 else 0.55)))
        else:
            parts.append(box(f'drawer_{k}', dx0, y0 - pr, za, dx1, y0, zb, grain='x', origin=U(0.0)))
        kc = (0.0, y0 - pr, (za + zb) / 2)
        if lod == 0:
            parts.append(turned(f'knob_{k}', knob_prof, 12, 'wood', (1.52, 0.30), kc))
        elif lod == 1:
            parts.append(turned(f'knob_{k}', [(0.011, 0.0), (0.018, 0.024), (0.0, 0.034)], 6, 'wood', (1.52, 0.30), kc))
    return parts


JOINTS_B = [
    ('apron_front_on_floor', 'apron_front', 'low', 'floor'),
    ('apron_sides_on_floor', 'apron_l', 'low', 'floor'),
    ('apron_sides_to_front', 'apron_l', 'ymin', ['apron_front']),
    ('plinth_on_apron', 'plinth', 'low', ['apron_front', 'apron_l', 'apron_r', 'apron_back']),
    ('case_on_plinth', 'case', 'low', ['plinth']),
    ('top_on_case', 'top', 'low', ['case']),
    ('drawers_on_case_front', 'drawer_{k}', 'ymax', ['case']),
    ('knobs_on_drawers', 'knob_{k}', 'ymax', ['drawer_{k}']),
]


# ---------------------------------------------------------------- checks (as furn_radiator_a.py)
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


def joint_report(parts, spec):
    """Each resting part's worst distance to what holds it (L-035), in mm: 0 means seated. Picks the
    part's extreme vertices on one side (low, high, xmin, xmax, ymin, ymax)."""
    by = {o.name.split('.')[0]: o for o in parts}
    trees = {k: bvh(o) for k, o in by.items()}
    picks = {'low': (2, False), 'high': (2, True), 'xmin': (0, False), 'xmax': (0, True), 'ymin': (1, False),
             'ymax': (1, True)}
    out = {}
    for key, part, pick, onto in spec:
        worst = 0.0
        for i in range(4):
            pn = part.format(i=i, k=i)
            if pn not in by or (i > 0 and pn == part):
                continue
            vs = [by[pn].matrix_world @ v.co for v in by[pn].data.vertices]
            axis, hi = picks[pick]
            e = max(v[axis] for v in vs) if hi else min(v[axis] for v in vs)
            sel = [v for v in vs if abs(v[axis] - e) < 1e-5]
            if onto == 'floor':
                w = max(abs(v.z) for v in sel)
            elif onto == 'floor_z':   # a level cut: every vertex at the same height
                w = max(v.z for v in sel) - min(v.z for v in sel)
            else:
                names = [o.format(i=i, k=i) for o in onto if o.format(i=i, k=i) in by]
                w = 0.0
                for v in sel:
                    if any(inside(trees[k][1], v) for k in names):
                        continue
                    w = max(w, min(trees[k][1].find_nearest(v)[3] for k in names))
            worst = max(worst, w)
        out[key] = round(worst * 1000, 2)
    return out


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
    w, h = TEX['wood']['size_px']
    vals = []
    for f in bm.faces:
        a = f.calc_area()
        if a < 1e-5:
            continue
        pts = [Vector((lp[uvl].uv.x * w, lp[uvl].uv.y * h)) for lp in f.loops]
        ua = sum(abs((pts[i] - pts[0]).cross(pts[i + 1] - pts[0])) / 2 for i in range(1, len(pts) - 1))
        vals.append(math.sqrt(ua / a))
    bm.free()
    return {'min': round(min(vals), 1), 'max': round(max(vals), 1)}


def uv_in_sheet(o):
    bm = _bm_of(o)
    uvl = bm.loops.layers.uv.active
    bad = sum(1 for f in bm.faces for lp in f.loops if not (-1e-4 <= lp[uvl].uv.x <= 1 + 1e-4 and -1e-4 <= lp[uvl].uv.y <= 1 + 1e-4))
    bm.free()
    return bad


def finish_lod(parts, name, joints=None):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    jr = joint_report(parts, joints) if joints else None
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
         'uv_outside_sheet': uv_in_sheet(o),
         'tris_by_slot': {m.name: sum(len(p.vertices) - 2 for p in o.data.polygons if p.material_index == i)
                          for i, m in enumerate(o.data.materials)}}
    if jr is not None:
        r['joints_mm'] = jr
    return o, r


def aabb(parts):
    vs = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
    return (Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))),
            Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs))))


def godot_box(a, b, d):
    """Blender box to Godot (y up, -Y front becomes +Z), shifted by d (x, y) so the pivot is the mesh's
    centre."""
    return {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
            'centre': [round((a.x + b.x) / 2 - d[0], 4), round((a.z + b.z) / 2, 4), round(-((a.y + b.y) / 2 - d[1]), 4)]}


# colliders (R3: within 2 cm of the mesh, none bigger than what is seen): groups of parts by name prefix
COLLIDERS = {
    'furn_nightstand_a': {'case': ['side', 'bottom', 'back', 'divider', 'drawer', 'top', 'gallery', 'knob'],
                          'leg_0': ['leg_0', 'sabot_0'], 'leg_1': ['leg_1', 'sabot_1'],
                          'leg_2': ['leg_2', 'sabot_2'], 'leg_3': ['leg_3', 'sabot_3']},
    'furn_nightstand_b': {'body': ['apron', 'plinth', 'case', 'top', 'drawer', 'knob']},
}


def scene_text(piece, colliders):
    """The Godot scene: FurniturePiece root tinting 'wood', the glb with both materials on every LOD,
    LODs by distance (10 m, 20 m, margins 0: L-034), box colliders."""
    tex = TEX['wood']['texture']
    n = 4 + len(colliders)
    s = [f'[gd_scene load_steps={n} format=3]', '',
         '[ext_resource type="Script" path="res://scripts/props/furniture_piece.gd" id="1"]',
         f'[ext_resource type="PackedScene" path="res://assets/models/furniture/{piece}.glb" id="2"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{tex}" id="3"]', '']
    for mid, slot in (('mat_wood', 'wood'), ('mat_hardware', 'hardware')):
        s += [f'[sub_resource type="StandardMaterial3D" id="{mid}"]', f'resource_name = "{slot}"',
              'vertex_color_use_as_albedo = true', 'albedo_texture = ExtResource("3")', 'texture_filter = 2',
              'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '']
    for k, b in colliders.items():
        s += [f'[sub_resource type="BoxShape3D" id="col_{k}"]', 'size = Vector3(%s, %s, %s)' % tuple(b['size']), '']
    s += [f'[node name="{piece}" type="Node3D"]', 'script = ExtResource("1")', 'tint_surface = &"wood"', '',
          '[node name="model" parent="." instance=ExtResource("2")]', '']
    ranges = [('', 0, 10.0), ('_lod1', 10.0, 20.0), ('_lod2', 20.0, 0)]
    for i, (suf, b, e) in enumerate(ranges):
        s += [f'[node name="{piece}{suf}" parent="model" index="{i}"]',
              'surface_material_override/0 = SubResource("mat_wood")',
              'surface_material_override/1 = SubResource("mat_hardware")']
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


def centre(objs, d):
    for o in objs:
        for v in o.data.vertices:
            v.co.x -= d[0]
            v.co.y -= d[1]


def main(argv):
    global MATS
    clean_scene()
    img = os.path.join(ROOT, 'game', 'assets', 'textures', 'props', TEX['wood']['texture'])
    MATS = [mat(s, img) for s in SLOTS]
    report = {}
    builders = {'furn_nightstand_a': (build_a, JOINTS_A), 'furn_nightstand_b': (build_b, JOINTS_B)}
    for pi, piece in enumerate(PIECES):
        build, joints = builders[piece]
        coll = bpy.data.collections.new(piece)
        bpy.context.scene.collection.children.link(coll)
        bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[piece]
        parts = build(0)
        lo, hi = aabb(parts)
        d = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2)   # the overhangs and knobs stick out: pivot at the mesh's centre
        cols = {}
        for k, prefixes in COLLIDERS[piece].items():
            grp = [o for o in parts if any(o.name.startswith(p) for p in prefixes)]
            if grp:
                a, b = aabb(grp)
                cols[k] = godot_box(a, b, d)
        o0, r = finish_lod(parts, piece, joints)
        r = {'asset': piece, 'budget': '200-800 (Medium prop)', **r, 'colliders': cols,
             'mesh_aabb_godot': godot_box(lo, hi, d), 'lods': {}}
        objs = [o0]
        for lvl in (1, 2):
            o, rl = finish_lod(build(lvl), f'{piece}_lod{lvl}')
            r['lods'][f'lod{lvl}'] = rl
            objs.append(o)
        centre(objs, d)
        r['pivot_shift_m'] = [round(-d[0], 4), round(-d[1], 4)]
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
            o.location.x = pi * 0.7
        report[piece] = r
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'furn_nightstand_a.blend'))
    with open(os.path.join(HERE, 'furn_nightstand_a_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    summary = {p: {'tris': r['tris'], 'lod1': r['lods']['lod1']['tris'], 'lod2': r['lods']['lod2']['tris'],
                   'loose': r['loose_parts'], 'open': r['open_parts'], 'sunk': r['sunk_into_mm'],
                   'lod_loose': [r['lods'][k]['loose_parts'] for k in r['lods']],
                   'lod_sunk': [r['lods'][k]['sunk_into_mm'] for k in r['lods']],
                   'uv_out': r['uv_outside_sheet'], 'joints': r['joints_mm'], 'size': r['size_m'],
                   'px': r['px_per_m'], 'slots': r['tris_by_slot']} for p, r in report.items()}
    print(json.dumps(summary, indent=1))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
