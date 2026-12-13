"""furn_counter_a: the walk-up kitchen's base-cabinet run with a sink, round 2 (quality pass on round 1).

Reference: a builder-grade 1970s-80s kitchen run as a Port Carver landlord fitted it and left it: three
face-frame base cabinets (a 0.60 m drawer base, a 0.90 m sink base, a 0.68 m drawer base) on a recessed
toe kick (0.10 m high, 75 mm deep, painted black), lipped plywood doors and drawer fronts (the lip's back
seats on the face frame, the face stands 16 mm proud) with a recessed panel (a 50 / 34 mm stile round a
panel sunk 5 mm down a 7 mm slope), surface-mount semi-concealed hinges (painted on), polished brass wire
pulls on 102 mm centres standing 18 mm off the face on two posts, many coats of cream enamel, chipped where
hands and feet hit; the sink base has a false front over two doors. Worktop: a self-edged laminate top,
38 mm thick, with an aluminium band on its square nose (flush with the deck) and a square 100 mm
backsplash with an aluminium cap. A self-rimming single-bowl stainless sink (0.60 x 0.475 m rim, 165 mm
deep) with a 4 in two-handle centreset on its back deck: chamfered deck plate, 24 mm gooseneck, two
handle bodies with blade levers. Measurements shared with the texture painter live in
furn_counter_a_layout.py: the paint texture carries a painted elevation of the whole front (panel shadow
lines, hinges, pull contact shadows, chips), so geometry and paint have to agree.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_counter_a_tex.py
first:
    python assets/blender/furniture/furn_counter_a.py [-- --glb <path>] [--export] [--no-save] [--tint]
--export writes the game's glb (game/assets/models/furniture/furn_counter_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_counter_a_lod1 / _lod2 beside it.
--tint names the paint slot 'fabric', so FurniturePiece.set_tint tints carcass, doors and drawers.
Prints tris and QC counts as JSON, writes furn_counter_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 2.2 x 0.62 m footprint (worktop nose to
backsplash back; the pulls stand 19 mm past the nose), metres. Material slots: 0 'paint' (or 'fabric'),
1 'laminate', 2 'metal'. Every LOD carries all three slots in that order. Every surface is UV'd at
128 px/m or less (measured again below).
Joints (L-035): every part sits on or into what holds it; the gaps between fronts show the face frame,
never daylight; the worktop's underside lies on the carcass top; the backsplash and the aluminium band are
the worktop itself; the sink rim's underside lies on the deck and covers the cut-out; pull feet seat on
the face (doors) or the recessed panel (drawers); levers rest on the handle bodies; material slots set
after every bevel or inset.
Mesh quality: each LOD goes through assets/blender/topology.py clean() before export (L-033).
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
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402  assets/blender/topology.py
sys.path.insert(0, HERE)
import furn_counter_a_layout as LY  # noqa: E402

NAME = 'furn_counter_' + LY.VARIANT   # COUNTER_VARIANT=b builds furn_counter_b, the short run
TEX = json.load(open(os.path.join(HERE, NAME + '_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025

# ---- measurements (m), shared with the texture painter (furn_counter_a_layout.py). x = length,
# y = depth (front at -y), z = up
L_TOP, L_CAB = LY.L_TOP, LY.L_CAB
Y_NOSE, Y_BACK = LY.Y_NOSE, LY.Y_BACK
Z_DECK, Z_UNDER = LY.Z_DECK, LY.Z_UNDER
Z_SPLASH, Y_SPLASH = LY.Z_SPLASH, LY.Y_SPLASH
Y_FRAME, Y_KICK, Z_KICK = LY.Y_FRAME, LY.Y_KICK, LY.Z_KICK
LIP, LIP_OVER, Y_FACE = LY.LIP, LY.LIP_OVER, LY.Y_FACE
CABS = LY.CABS
Z_RAIL_B, Z_DOOR1, Z_DRAW0, Z_DRAW1 = LY.Z_RAIL_B, LY.Z_DOOR1, LY.Z_DRAW0, LY.Z_DRAW1
NOSE_CH = 0.003              # the band's eased top edge
SHADE_UNDER = 0.42           # vertex grey under the face frame's bottom rail (over the black kick)
U_FIT = min(1.0, 2.0 / (2 * L_TOP))   # laminate u: a run longer than the sheet's 2 m is fitted to it
TILE_V = TEX['paint']['tile_v']   # the paint's plain enamel tile (m of texture), under the elevation

# sink: 8-gon rings (half x, y0, y1, chamfer, z) round the bowl centre
XS, YB = LY.SINK_X, -0.035
HOLE = (XS - 0.252, XS + 0.252, YB - 0.182, YB + 0.182)   # cut-out in the deck
POCKET = (XS - 0.43, XS + 0.43, -0.265, 0.29, 0.72)       # the sink base's hollow under the bowl
RINGS = [
    (0.220, YB - 0.150, YB + 0.150, 0.035, 0.745),   # R0 bowl bottom, inside
    (0.240, YB - 0.170, YB + 0.170, 0.045, 0.912),   # R1 bowl top, inside
    (0.252, YB - 0.182, YB + 0.182, 0.050, 0.918),   # R2 rolled lip
    (0.296, YB - 0.211, YB + 0.256, 0.060, 0.918),   # R3 rim top, outer
    (0.300, YB - 0.215, YB + 0.260, 0.062, Z_DECK),  # R4 rim on the deck, outer
    (0.248, YB - 0.178, YB + 0.178, 0.047, Z_DECK),  # R5 bowl outside, under the rim
    (0.228, YB - 0.158, YB + 0.158, 0.040, 0.737),   # R6 bowl bottom, outside
]
Z_RIM = 0.918
FAUCET_Y = YB + 0.225        # faucet deck centre line on the rim's back

SLOTS = ['paint', 'laminate', 'metal']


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
    tex.interpolation = 'Closest'  # glTF sampler NEAREST: PS2 texels
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


def tex_key(slot_index):
    return ('paint', 'laminate', 'metal')[slot_index]


def tex_m(key):
    w, h = TEX[key]['size_px']
    return w / PX_M, h / PX_M


# ---- UVs
def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_box(bm, key, band=None, offset=0.0, faces=None):
    """Box-project each face by its dominant axis, one island per axis and side, 1 m of texture per
    metre. band (v range in metres): the island's short side is squeezed into it when it does not fit
    (lower density, never higher). No band: the tile wraps, nothing is squeezed."""
    uv = bm.loops.layers.uv.verify()
    tw, th = tex_m(key)
    groups = {}
    for f in (faces if faces is not None else bm.faces):
        ax = dominant(f.normal)
        groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
    for (axis, _s), fs in groups.items():
        pts = [planar(l.vert.co, axis) for f in fs for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        swap = (b1 - b0) > (a1 - a0)
        if band is None:
            k, v_lo = 1.0, 0.0
        else:
            short = (a1 - a0) if swap else (b1 - b0)
            k = min(1.0, (band[1] - band[0] - 0.02) / max(short, 1e-6))
            v_lo = band[0] + 0.01
        for f in fs:
            for l in f.loops:
                a, b = planar(l.vert.co, axis)
                u, v = (b - b0 + offset, (a - a0) * k + v_lo) if swap else (a - a0 + offset, (b - b0) * k + v_lo)
                l[uv].uv = (u / tw, v / th)


def obj_from(bm, name, shade=None):
    """Material index per face is already set. shade: face -> vertex grey (written as sRGB bytes, L-032)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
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


def box_bm(x0, y0, z0, x1, y1, z1, slot):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    set_slot(bm, slot)
    return bm


def set_slot(bm, slot):
    """Every face to one slot. Called again after every bevel: bevel faces come out in slot 0 (L-035)."""
    for f in bm.faces:
        f.material_index = SLOTS.index(slot) if isinstance(slot, str) else slot


def sweep_x(bm, profile, xs, skip=()):
    """Profile (y, z) swept along x through stations xs, capped at both ends. skip: (section, segment)
    quads left out (holes, filled by the caller). Returns rings[station][profile index] and
    {face: profile segment index} for the swept quads."""
    rings = [[bm.verts.new((x, y, z)) for (y, z) in profile] for x in xs]
    n = len(profile)
    seg_of = {}
    for s in range(len(xs) - 1):
        for i in range(n):
            if (s, i) in skip:
                continue
            j = (i + 1) % n
            seg_of[bm.faces.new((rings[s][i], rings[s][j], rings[s + 1][j], rings[s + 1][i]))] = i
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return rings, seg_of


def sweep_path(bm, pts, up, hw, hh):
    """A closed tube of square section (hw across, hh along `up`) along a planar path whose plane is
    perpendicular to `up`, mitred at the bends, capped at both ends. The end caps lie in the planes
    perpendicular to the first and last segment, so a path that starts square to a surface seats on it."""
    up = Vector(up).normalized()
    rings = []
    for i, p in enumerate(pts):
        d_in = (pts[i] - pts[i - 1]).normalized() if i > 0 else None
        d_out = (pts[i + 1] - pts[i]).normalized() if i < len(pts) - 1 else None
        t = (d_in + d_out).normalized() if d_in and d_out else (d_in or d_out)
        side = t.cross(up).normalized()
        seg = (d_in or d_out).cross(up).normalized()
        k = 1.0 / max(0.3, side.dot(seg))   # mitre: keep the tube's width through the bend
        rings.append([bm.verts.new(p + side * (sa * hw * k) + up * (sb * hh))
                      for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return rings


# ---- worktop: self-edged laminate, one piece with its backsplash, aluminium band on the nose
def worktop_profile(hole=True, fine=True):
    """(y, z) round the section, from the back of the underside up the back. Collinear points on the
    deck and the underside mark the sink cut-out (hole) so every station shares them. Square self-edged
    nose (the aluminium band, eased NOSE_CH at the top), square backsplash with an aluminium cap."""
    p = [(Y_BACK, Z_UNDER), (Y_BACK, Z_SPLASH), (Y_SPLASH, Z_SPLASH), (Y_SPLASH, Z_DECK)]
    if hole:
        p += [(HOLE[3], Z_DECK), (HOLE[2], Z_DECK)]
    p += [(Y_NOSE + NOSE_CH, Z_DECK), (Y_NOSE, Z_DECK - NOSE_CH)] if fine else [(Y_NOSE, Z_DECK)]
    p += [(Y_NOSE, Z_UNDER)]
    if hole:
        p += [(HOLE[2], Z_UNDER), (HOLE[3], Z_UNDER)]
    return p


def worktop(hole=True, fine=True):
    prof = worktop_profile(hole, fine)
    n = len(prof)
    bm = bmesh.new()
    xs = [-L_TOP, HOLE[0], HOLE[1], L_TOP] if hole else [-L_TOP, L_TOP]
    skip = ()
    if hole:
        a = prof.index((HOLE[3], Z_DECK))
        c = prof.index((HOLE[2], Z_UNDER))
        skip = ((1, a), (1, c))
    rings, seg_of = sweep_x(bm, prof, xs, skip)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    walls = []
    if hole:   # the cut-out's four walls, from the deck down to the underside
        b, d = a + 1, c + 1
        A1, B1, A2, B2 = rings[1][a], rings[1][b], rings[2][a], rings[2][b]
        C1, D1, C2, D2 = rings[1][c], rings[1][d], rings[2][c], rings[2][d]
        for q in ((A1, B1, C1, D1), (A2, B2, C2, D2), (A1, A2, D2, D1), (B1, B2, C2, C1)):
            walls.append(bm.faces.new(q))
    set_slot(bm, 'laminate')
    nose0 = prof.index((Y_NOSE + NOSE_CH, Z_DECK) if fine else (Y_NOSE, Z_DECK))
    nose1 = prof.index((Y_NOSE, Z_UNDER))
    cap = prof.index((Y_BACK, Z_SPLASH))
    for f, i in seg_of.items():
        if nose0 <= i < nose1 or i == cap:
            f.material_index = 2   # metal
    bm.normal_update()
    arc = [0.0]
    for i in range(1, n + 1):
        arc.append(arc[-1] + (Vector(prof[i % n]) - Vector(prof[i - 1])).length)
    total = arc[-1]
    vidx = {}
    for ring in rings:
        for i, v in enumerate(ring):
            vidx[v] = i
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('laminate')
    mw, mh = tex_m('metal')
    edge, capv = TEX['metal']['edge_v'], TEX['metal']['cap_v']
    band_len = arc[nose1] - arc[nose0]
    k_band = min(1.0, (edge[1] - edge[0] - 0.002) / band_len)
    for f in bm.faces:
        if f in walls:
            continue
        if abs(f.normal.x) > 0.9 and len(f.verts) > 4:
            for l in f.loops:   # end cap: a plain patch of the sheet, clear of the burn ring and worn patch
                l[uvl].uv = ((1.45 + l.vert.co.y) / tw, (l.vert.co.z - 0.35) / th)
            continue
        i = seg_of.get(f)
        if f.material_index == 2 and i == cap:   # aluminium cap on the splash, 20 mm across
            for l in f.loops:
                l[uvl].uv = ((l.vert.co.x + L_TOP) / mw, (capv[0] + 0.004 + (Y_BACK - l.vert.co.y)) / mh)
            continue
        if f.material_index == 2:   # the band: its top row is the bright lip, its bottom the grimy foot
            for l in f.loops:
                dd = arc[vidx[l.vert]] - arc[nose0]
                l[uvl].uv = ((l.vert.co.x + L_TOP) / mw, (edge[1] - 0.001 - dd * k_band) / mh)
            continue
        # laminate: u along the run (the 2.2 m on the sheet's 2 m, U_FIT: 116 px/m), v by arc length
        # from the nose's top edge back across the deck, up the splash and round (the band and cap are
        # metal, so the laminate's own seam hides at the band's top edge)
        ids = [vidx[l.vert] for l in f.loops]
        ss = [(arc[nose0] - arc[j]) % total for j in ids]
        if max(ss) - min(ss) > total / 2:
            ss = [x + total if x < total / 2 else x for x in ss]
        for l, s in zip(f.loops, ss):
            l[uvl].uv = ((l.vert.co.x + L_TOP) * U_FIT / tw, s / th)
    if walls:
        uv_box(bm, 'laminate', faces=walls)
    return obj_from(bm, 'worktop')


def uv_elev(bm, faces):
    """Front-facing paint faces: the painted elevation of the whole run (furn_counter_a_layout)."""
    uvl = bm.loops.layers.uv.verify()
    for f in faces:
        for l in f.loops:
            l[uvl].uv = LY.elev_uv(l.vert.co.x, l.vert.co.z)


# ---- carcass: the three boxes as one closed shell (end panels, face frame, toe kick)
def carcass(pocket=True):
    prof = [(Y_BACK, 0.0), (Y_KICK, 0.0), (Y_KICK, Z_KICK), (Y_FRAME, Z_KICK), (Y_FRAME, Z_UNDER)]
    if pocket:
        prof += [(POCKET[2], Z_UNDER), (POCKET[3], Z_UNDER)]
    prof += [(Y_BACK, Z_UNDER)]
    bm = bmesh.new()
    xs = [-L_CAB, POCKET[0], POCKET[1], L_CAB] if pocket else [-L_CAB, L_CAB]
    skip = ()
    if pocket:
        a = prof.index((POCKET[2], Z_UNDER))
        skip = ((1, a),)
    rings, _seg = sweep_x(bm, prof, xs, skip)
    if pocket:   # the sink base is hollow under the bowl: four walls and a floor
        P1, Q1, P2, Q2 = rings[1][a], rings[1][a + 1], rings[2][a], rings[2][a + 1]
        low = {v: bm.verts.new((v.co.x, v.co.y, POCKET[4])) for v in (P1, Q1, P2, Q2)}
        for q in ((P1, Q1), (Q1, Q2), (Q2, P2), (P2, P1)):
            bm.faces.new((q[0], q[1], low[q[1]], low[q[0]]))
        bm.faces.new((low[P1], low[P2], low[Q2], low[Q1]))
    set_slot(bm, 'paint')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)   # the sweep winds inward: face out before picking by normal
    bm.normal_update()
    # face frame and kick board: the painted elevation (frame a step darker, the black kick, the
    # reveals under each front); every other face the plain enamel tile
    elev = [f for f in bm.faces if f.normal.y < -0.9 and (abs(f.calc_center_median().y - Y_FRAME) < 1e-4
                                                          or abs(f.calc_center_median().y - Y_KICK) < 1e-4)]
    uv_elev(bm, elev)
    uv_box(bm, 'paint', TILE_V, faces=[f for f in bm.faces if f not in elev])

    def shade(f):
        if f.normal.z < -0.9 and abs(f.calc_center_median().z - Z_KICK) < 1e-4:
            return SHADE_UNDER
        return 1.0
    return obj_from(bm, 'carcass', shade=shade)


# ---- fronts
def front(o, recess=True):
    """A lipped front: its back seats on the face frame, LIP_OVER past the opening all round. recess: a
    flat stile round a panel sunk PANEL_D behind the face down a PANEL_S slope (two insets)."""
    fx0, fx1, fz0, fz1 = LY.front_rect(o)
    bm = box_bm(fx0, Y_FACE, fz0, fx1, Y_FRAME, fz1, 'paint')
    bm.normal_update()
    if recess:
        face = [f for f in bm.faces if f.normal.y < -0.9][0]
        bmesh.ops.inset_individual(bm, faces=[face], thickness=LY.stile(o), depth=0.0)
        bm.normal_update()
        bmesh.ops.inset_individual(bm, faces=[face], thickness=LY.PANEL_S, depth=-LY.PANEL_D)
        set_slot(bm, 'paint')   # L-035: set the slot again after every topology op
    bm.normal_update()
    elev = [f for f in bm.faces if f.normal.y < -0.1]
    uv_elev(bm, elev)
    uv_box(bm, 'paint', TILE_V, offset=fx0, faces=[f for f in bm.faces if f not in elev])
    return obj_from(bm, 'front')


PULL_C, PULL_OUT, PULL_H, PULL_W = LY.PULL_C, LY.PULL_OUT, LY.PULL_H, LY.PULL_W


def pull(o, simple=False):
    """Polished brass wire pull, 102 mm centres: a 13 x 10 mm bar on two standoffs whose feet seat on
    the front (drawers: on the recessed panel; doors: on the hinge-free stile)."""
    cx, cz, vertical, yf = LY.pull_at(o)
    if simple:
        yf = Y_FACE   # LOD1 fronts are flat
    h = PULL_C / 2
    yb = yf - PULL_OUT - PULL_W   # the bar's centre line
    if simple:   # LOD1: the bar alone, standing on the face
        if vertical:
            bm = box_bm(cx - PULL_H, yb - PULL_W, cz - h - PULL_W, cx + PULL_H, yf, cz + h + PULL_W, 'metal')
        else:
            bm = box_bm(cx - h - PULL_W, yb - PULL_W, cz - PULL_H, cx + h + PULL_W, yf, cz + PULL_H, 'metal')
    else:
        bm = bmesh.new()
        if vertical:
            pts = [Vector((cx, yf, cz - h)), Vector((cx, yb, cz - h)), Vector((cx, yb, cz + h)), Vector((cx, yf, cz + h))]
            sweep_path(bm, pts, (1, 0, 0), PULL_W, PULL_H)
        else:
            pts = [Vector((cx - h, yf, cz)), Vector((cx - h, yb, cz)), Vector((cx + h, yb, cz)), Vector((cx + h, yf, cz))]
            sweep_path(bm, pts, (0, 0, 1), PULL_W, PULL_H)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['brass_v'], offset=cx)
    return obj_from(bm, 'pull')


def fronts(recess=True, pulls=True, simple_pulls=False):
    parts = []
    for o in LY.openings():
        parts.append(front(o, recess))
        if pulls and LY.pull_at(o) is not None:
            parts.append(pull(o, simple_pulls))
    return parts


# ---- sink
def ring_pts(r):
    hx, y0, y1, c, z = r
    return [(XS - hx + c, y0, z), (XS + hx - c, y0, z), (XS + hx, y0 + c, z), (XS + hx, y1 - c, z),
            (XS + hx - c, y1, z), (XS - hx + c, y1, z), (XS - hx, y1 - c, z), (XS - hx, y0 + c, z)]


SINK_BANDS = ['wall_v', 'lip_v', 'rim_v', 'lip_v', 'rim_v', 'wall_v']   # between RINGS k and k+1


def sink(rings=RINGS, bands=SINK_BANDS, name='sink'):
    """Rings joined in order into one closed stainless shell: inside of the bowl, rolled lip, rim, the
    rim's rolled outer edge, the rim's underside lying on the deck, the outside of the bowl through the
    cut-out. First and last ring are capped (the bowl bottom inside, with the strainer, and outside).
    UVs per band of the metal sheet: bowl walls darker brushed steel (water line at the foot), the
    rolled lips bright, the rim warm brushed; the bottom the darkest, the strainer at its centre."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in ring_pts(r)] for r in rings]
    strips = []
    for k, (a, b) in enumerate(zip(vs, vs[1:])):
        row = []
        for i in range(8):
            j = (i + 1) % 8
            row.append(bm.faces.new((a[i], a[j], b[j], b[i])))
        strips.append(row)
    bottom = bm.faces.new(vs[0])
    under = bm.faces.new(list(reversed(vs[-1])))
    set_slot(bm, 'metal')
    bm.normal_update()
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('metal')
    for k, row in enumerate(strips):
        band = TEX['metal'][bands[k]]
        a = vs[k]
        arc = [0.0]
        for i in range(1, 9):
            arc.append(arc[-1] + (a[i % 8].co - a[i - 1].co).length)
        width = max((a[i].co - vs[k + 1][i].co).length for i in range(8))
        kv = min(1.0, (band[1] - band[0] - 0.004) / width)
        for i, f in enumerate(row):
            # each strip face is its own island, laid flat in its plane: u along the ring's edge, v across
            # the strip, so a trapezoid between two rings of different size keeps 128 px/m exactly
            o = a[i].co
            t = (a[(i + 1) % 8].co - o).normalized()
            w = f.normal.cross(t).normalized()
            for l in f.loops:
                p = l.vert.co - o
                l[uvl].uv = ((arc[i] + 0.1 * k + p.dot(t)) / tw, (band[0] + 0.002 + abs(p.dot(w)) * kv) / th)
    du, dv = TEX['metal']['drain_at']
    for cap in (bottom, under):   # the strainer at the bowl bottom's centre
        for l in cap.loops:
            l[uvl].uv = ((du + l.vert.co.x - XS) / tw, (dv + l.vert.co.y - YB) / th)
    return obj_from(bm, name)


def frustum(x0, y0, x1, y1, z0, z1, inset, slot='metal'):
    bm = box_bm(x0, y0, z0, x1, y1, z1, slot)
    for v in bm.verts:
        if v.co.z > z0 + 1e-6:
            v.co.x += inset if v.co.x < (x0 + x1) / 2 else -inset
            v.co.y += inset if v.co.y < (y0 + y1) / 2 else -inset
    return bm


FAUCET_BASE = (0.10, 0.0275, 0.030, 0.006)   # half length, half depth, height, top inset
SPOUT_T = 0.012                              # half section of the riser and spout (24 mm)


def faucet(fine=True):
    """Two-handle 4 in centreset on the sink's back deck, chunky enough to read at 2 m: a chamfered
    chrome deck plate, a 24 mm square-section gooseneck riser and spout reaching over the bowl, two
    frustum handle bodies with blade levers pointing forward."""
    parts = []
    z0 = Z_RIM
    hx, hy, bh, ins = FAUCET_BASE
    bm = frustum(XS - hx, FAUCET_Y - hy, XS + hx, FAUCET_Y + hy, z0, z0 + bh, ins if fine else 0.0)
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'])
    parts.append(obj_from(bm, 'faucet_base'))
    zt = z0 + bh
    bm = bmesh.new()
    if fine:
        path = [(FAUCET_Y, zt), (FAUCET_Y, zt + 0.10), (FAUCET_Y - 0.03, zt + 0.13),
                (YB + 0.07, zt + 0.13), (YB + 0.05, zt + 0.10)]
    else:
        path = [(FAUCET_Y, zt), (FAUCET_Y, zt + 0.13), (YB + 0.06, zt + 0.13)]
    sweep_path(bm, [Vector((XS, y, z)) for y, z in path], (1, 0, 0), SPOUT_T, SPOUT_T)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.3)
    parts.append(obj_from(bm, 'spout'))
    if fine:
        for s in (-1, 1):
            hxh = XS + s * 0.07
            hz = zt + 0.034
            bm = frustum(hxh - 0.019, FAUCET_Y - 0.019, hxh + 0.019, FAUCET_Y + 0.019, zt, hz, 0.005)
            bm.normal_update()
            uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.6 + s * 0.1)
            parts.append(obj_from(bm, 'handle'))
            bm = box_bm(hxh - 0.006, FAUCET_Y - 0.038, hz, hxh + 0.006, FAUCET_Y + 0.014, hz + 0.012, 'metal')
            bm.normal_update()
            uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.8 + s * 0.1)
            parts.append(obj_from(bm, 'lever'))
    return parts


# ---- builds
def build():
    parts = [carcass(), worktop()]
    parts += fronts()
    parts.append(sink())
    parts += faucet()
    return parts


def build_lod1():
    """10 to 20 m: flat fronts (the panels, hinges and shadows are in the paint), bar pulls, no cut-out
    (the sink is a shallow tray on the deck: from eye height at 10 m the bowl is never seen), a plain
    nose, the spout in two runs, no handles."""
    parts = [carcass(pocket=False), worktop(hole=False, fine=False)]
    parts += fronts(recess=False, simple_pulls=True)
    tray = [(0.240, YB - 0.170, YB + 0.170, 0.045, Z_RIM - 0.004), RINGS[2], RINGS[3], RINGS[4]]
    parts.append(sink(tray, ['lip_v', 'rim_v', 'lip_v'], 'sink'))
    parts += faucet(fine=False)
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Carcass with its kick, a plain top, one slab per cabinet front
    carrying the painted elevation, the sink rim as a slab."""
    parts = [carcass(pocket=False), worktop(hole=False, fine=False)]
    for k, (c0, c1) in enumerate(CABS):
        x0 = c0 + (0.04 if k == 0 else 0.025) - LIP_OVER
        x1 = c1 - (0.04 if k == len(CABS) - 1 else 0.025) + LIP_OVER
        bm = box_bm(x0, Y_FACE, Z_RAIL_B - LIP_OVER, x1, Y_FRAME, Z_DRAW1 + LIP_OVER, 'paint')
        bm.normal_update()
        elev = [f for f in bm.faces if f.normal.y < -0.9]
        uv_elev(bm, elev)
        uv_box(bm, 'paint', TILE_V, offset=x0, faces=[f for f in bm.faces if f not in elev])
        parts.append(obj_from(bm, 'front'))
    hx, y0, y1 = RINGS[4][0], RINGS[4][1], RINGS[4][2]
    bm = box_bm(XS - hx, y0, Z_DECK, XS + hx, y1, Z_RIM, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['rim_v'])
    parts.append(obj_from(bm, 'sink'))
    return parts


# ---- QC (as furn_bed_a.py)
def bvh(o):
    me = o.data
    vs = [o.matrix_world @ v.co for v in me.vertices]
    return vs, BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), me


def floating(parts, gap=CONTACT):
    """Indices of parts that don't touch the first part, directly or through others."""
    t = [bvh(o) for o in parts]

    def touch(a, b):
        return bool(t[a][1].overlap(t[b][1])) or any(
            t[y][1].find_nearest(v, gap)[0] is not None for x, y in ((a, b), (b, a)) for v in t[x][0])
    seen, todo = {0}, [0]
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
    """Pairs where one part sinks into another deeper than `depth`: a vertex of one inside the other
    (closed parts), or triangles crossing (an open part)."""
    t = [bvh(o) for o in parts]
    shut = [closed(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b:
                continue
            if shut[b]:
                for v in t[a][0]:
                    if inside(t[b][1], v):
                        near = t[b][1].find_nearest(v)
                        if near[3] > depth:
                            bad.append((parts[a].name, parts[b].name, round(near[3], 4)))
                            break
            elif a < b or shut[a]:
                hits = t[a][1].overlap(t[b][1])
                if hits:
                    bad.append((parts[a].name, parts[b].name, f'{len(hits)} crossing tris'))
    return bad


def joint_report(parts):
    """Each resting face's worst distance to what holds it (L-035), in mm: 0 means seated."""
    by = {}
    for o in parts:
        by.setdefault(o.name.split('.')[0], []).append(o)
    trees = {k: [bvh(o) for o in v] for k, v in by.items()}

    def worst(name, pick, onto):
        w = 0.0
        for o in by.get(name, []):
            vs = [o.matrix_world @ v.co for v in o.data.vertices]
            for v in pick(vs):
                d = min(t[1].find_nearest(v)[3] for k in onto for t in trees.get(k, []))
                w = max(w, d)
        return round(w * 1000, 2)

    def lowest(vs):
        z = min(v.z for v in vs)
        return [v for v in vs if v.z < z + 1e-5]

    def rearmost(vs):
        y = max(v.y for v in vs)
        return [v for v in vs if v.y > y - 1e-5]

    def feet(vs):   # a pull's two caps: the vertices lying on the front's face
        y = max(v.y for v in vs)
        return [v for v in vs if v.y > y - 1e-5]
    out = {
        # the underside over the carcass (not the 25 mm nose overhang or the 10 mm end overhangs, which
        # stand free by design, nor the cut-out's edge over the sink base's hollow)
        'worktop_underside_on_carcass': worst('worktop', lambda vs: [v for v in lowest(vs) if abs(v.x) < L_CAB + 1e-4
                                                                      and v.y > Y_FRAME - 1e-4 and not (
            POCKET[0] < v.x < POCKET[1] and POCKET[2] < v.y < POCKET[3])], ['carcass']),
        'fronts_backs_on_frame': worst('front', rearmost, ['carcass']),
        'pull_feet_on_fronts': worst('pull', feet, ['front']),
        'sink_rim_underside_on_deck': worst('sink', lambda vs: [v for v in vs if abs(v.z - Z_DECK) < 1e-5 and (
            v.x < HOLE[0] or v.x > HOLE[1] or v.y < HOLE[2] or v.y > HOLE[3])], ['worktop']),
        'faucet_base_on_rim': worst('faucet_base', lowest, ['sink']),
        'spout_on_base': worst('spout', lowest, ['faucet_base']),
        'handles_on_base': worst('handle', lowest, ['faucet_base']),
        # a blade lever overhangs its handle: measure the middle of its underside, which rests on the top
        'levers_on_handles': worst('lever', lambda vs: [sum(lowest(vs), Vector()) / len(lowest(vs))], ['handle']),
    }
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
    """Native px/m per slot, measured from the UVs (texel.py cap 128)."""
    bm = _bm_of(o)
    uvl = bm.loops.layers.uv.active
    out = {}
    for f in bm.faces:
        a = f.calc_area()
        if a < 1e-5:
            continue
        w, h = TEX[tex_key(f.material_index)]['size_px']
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


def finish_lod(parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    joints = joint_report(parts) if with_joints else None
    shut = {o.name: closed(o) for o in parts}
    o = join(parts, name)
    bm = _bm_of(o)
    clean = topology.clean(bm)
    bm.to_mesh(o.data)
    bm.free()
    o.data.color_attributes.active_color = o.data.color_attributes[0]
    o.data.color_attributes.render_color_index = 0   # L-032: COLOR_0 is the real layer
    vs = [v.co for v in o.data.vertices]
    lo = [round(min(v[i] for v in vs), 4) for i in range(3)]
    hi = [round(max(v[i] for v in vs), 4) for i in range(3)]
    r = {'tris': tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
         'intersections': hits, 'open_parts': [k for k, v in shut.items() if not v],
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
    """Blender AABB -> Godot box (x, y up, z = -Blender y)."""
    return {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
            'centre': [round((a.x + b.x) / 2, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]}


def main(argv):
    global MATS
    if '--tint' in argv:
        SLOTS[0] = 'fabric'
    clean_scene()
    MATS = [mat(s, os.path.join(HERE, '..', '..', '..', 'game', 'assets', 'textures', 'props', TEX[tex_key(i)]['texture']))
            for i, s in enumerate(SLOTS)]
    parts = build()
    lo, hi = aabb(parts)
    faucet_parts = [o for o in parts if o.name.split('.')[0] in ('faucet_base', 'spout', 'handle')]
    _fl, fh = aabb(faucet_parts)
    counter, report = finish_lod(parts, NAME, with_joints=True)
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', 'paint_slot': SLOTS[0], **report}
    # colliders (R3: none bigger than what you see): the toe kick, the cabinets up to the deck (front at
    # the worktop's nose: the fronts sit behind it, the pulls stand 18 mm past it), the backsplash, the
    # faucet. Their union is the mesh AABB to within the pulls.
    boxes = {
        'kick': (Vector((-L_CAB, Y_KICK, 0.0)), Vector((L_CAB, Y_BACK, Z_KICK))),
        'body': (Vector((-L_TOP, Y_NOSE, Z_KICK)), Vector((L_TOP, Y_BACK, Z_DECK))),
        'splash': (Vector((-L_TOP, Y_SPLASH, Z_DECK)), Vector((L_TOP, Y_BACK, Z_SPLASH))),
        # the faucet's riser and base only: the spout arm over the bowl stays open (a box round it would
        # be mostly air over the sink); the AABB union still covers it
        'faucet': (Vector((XS - FAUCET_BASE[0], FAUCET_Y - FAUCET_BASE[1], Z_DECK)),
                   Vector((XS + FAUCET_BASE[0], FAUCET_Y + FAUCET_BASE[1], fh.z))),
    }
    report['colliders'] = {k: godot_box(a, b) for k, (a, b) in boxes.items()}
    report['mesh_aabb_godot'] = godot_box(lo, hi)
    report['lods'] = {}
    for lvl, builder in ((1, build_lod1), (2, build_lod2)):
        _o, r = finish_lod(builder(), f'{NAME}_lod{lvl}')
        report['lods'][f'lod{lvl}'] = r
    glb = argv[argv.index('--glb') + 1] if '--glb' in argv else None
    if '--export' in argv:
        glb = glb or os.path.join(HERE, '..', '..', '..', 'game', 'assets', 'models', 'furniture', NAME + '.glb')
        os.makedirs(os.path.dirname(os.path.abspath(glb)), exist_ok=True)
    if glb:
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(glb), export_format='GLB', use_selection=False,
                                  export_yup=True, export_apply=True, export_vertex_color='ACTIVE',
                                  export_image_format='NONE' if '--export' in argv else 'AUTO')
        report['glb'] = os.path.relpath(os.path.abspath(glb), os.path.join(HERE, '..', '..', '..'))
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, NAME + '.blend'))
    with open(os.path.join(HERE, NAME + '_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    print(json.dumps(report))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
