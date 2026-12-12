"""furn_counter_a: the walk-up kitchen's base-cabinet run with a sink, round 1 (textured first pass, R6).

Reference: a builder-grade 1970s-80s kitchen run as a Port Carver landlord fitted it and left it: three
face-frame base cabinets (a 0.60 m drawer base, a 0.90 m sink base, a 0.68 m drawer base) on a recessed
toe kick (0.10 m high, 75 mm deep), lipped plywood doors and drawer fronts (the lip's back seats on the
face frame, the face stands 16 mm proud with a rolled edge), many coats of off-white enamel, chipped;
the sink base has a false front over two doors. Worktop: a post-formed laminate top in one piece, 38 mm
thick, rolled no-drip front edge, a coved 100 mm backsplash with a rolled top. A self-rimming single-
bowl stainless sink (0.60 x 0.475 m rim, 165 mm deep) with a two-handle centreset faucet on its back
deck; antique brass U pulls on every door and drawer.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_counter_a_tex.py
first:
    python assets/blender/furniture/furn_counter_a.py [-- --glb <path>] [--export] [--no-save] [--tint]
--export writes the game's glb (game/assets/models/furniture/furn_counter_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_counter_a_lod1 / _lod2 beside it.
--tint names the paint slot 'fabric', so FurniturePiece.set_tint tints carcass, doors and drawers.
Prints tris and QC counts as JSON, writes furn_counter_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 2.2 x 0.62 m footprint (worktop nose to
backsplash back; the pulls stand 18 mm past the nose), metres. Material slots: 0 'paint' (or 'fabric'),
1 'laminate', 2 'metal'. Every LOD carries all three slots in that order. Every surface is UV'd at
128 px/m or less (measured again below).
Joints (L-035): every part sits on or into what holds it; the gaps between fronts show the face frame,
never daylight; the worktop's underside lies on the carcass top; the backsplash is the worktop itself;
the sink rim's underside lies on the deck and covers the cut-out; material slots set after every bevel.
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

NAME = 'furn_counter_a'
TEX = json.load(open(os.path.join(HERE, 'furn_counter_a_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025

# ---- measurements (m). x = length, y = depth (front at -y), z = up
L_TOP = 1.10                 # worktop half length (2.2 m)
L_CAB = 1.09                 # carcass half length: the top overhangs each end by 10 mm
Y_NOSE, Y_BACK = -0.31, 0.31  # worktop nose, backsplash back (0.62 m deep)
Z_DECK, Z_UNDER = 0.91, 0.872  # deck, worktop underside (38 mm)
Z_SPLASH = 1.012             # backsplash top
Y_SPLASH = 0.29              # backsplash front face
Y_FRAME = -0.285             # face frame (carcass front)
Y_KICK, Z_KICK = -0.21, 0.10  # toe kick face and height
LIP = 0.016                  # door and drawer face proud of the frame
ROLL = 0.004                 # rolled edge on the fronts
SHADE_KICK = 0.42            # vertex grey on the toe kick (black-painted kick board)
SHADE_FRAME = 0.84           # vertex grey on the face frame's front: the gaps between fronts read as lines
U_FIT = 2.0 / 2.2            # laminate u: the run's 2.2 m on the sheet's 2 m

# cabinets: (x0, x1) of each box along the run; openings sit inside 40 mm end stiles and 25 mm half-stiles
CABS = [(-L_CAB, -0.49), (-0.49, 0.41), (0.41, L_CAB)]
Z_RAIL_B = Z_KICK + 0.035                # bottom rail top
Z_DOOR1 = 0.672                          # door opening top
Z_DRAW0, Z_DRAW1 = 0.707, 0.837          # drawer opening
LIP_OVER = 0.010                         # the lip overlaps the frame by 10 mm each side

# sink: 8-gon rings (half x, y0, y1, chamfer, z) round the bowl centre
XS, YB = -0.04, -0.035
HOLE = (XS - 0.252, XS + 0.252, YB - 0.182, YB + 0.182)   # cut-out in the deck
POCKET = (-0.47, 0.39, -0.265, 0.29, 0.72)                 # the sink base's hollow under the bowl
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
    quads left out (holes, filled by the caller). Returns rings[station][profile index]."""
    rings = [[bm.verts.new((x, y, z)) for (y, z) in profile] for x in xs]
    n = len(profile)
    for s in range(len(xs) - 1):
        for i in range(n):
            if (s, i) in skip:
                continue
            j = (i + 1) % n
            bm.faces.new((rings[s][i], rings[s][j], rings[s + 1][j], rings[s + 1][i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return rings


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


# ---- worktop: post-formed laminate, one piece with its backsplash
def worktop_profile(hole=True, fine=True):
    """(y, z) round the section, starting at the back of the underside, going up the back. Collinear
    points on the deck and the underside mark the sink cut-out (hole) so every station shares them."""
    p = [(Y_BACK, Z_UNDER), (Y_BACK, Z_SPLASH - 0.006)]
    p += [(Y_BACK - 0.01, Z_SPLASH), (Y_SPLASH, Z_SPLASH - 0.006)] if fine else [(Y_SPLASH, Z_SPLASH)]
    p += [(Y_SPLASH, Z_DECK + 0.015), (Y_SPLASH - 0.005, Z_DECK + 0.004), (Y_SPLASH - 0.015, Z_DECK)] if fine \
        else [(Y_SPLASH, Z_DECK)]
    if hole:
        p += [(HOLE[3], Z_DECK), (HOLE[2], Z_DECK)]
    p += [(Y_NOSE + 0.02, Z_DECK), (Y_NOSE + 0.007, Z_DECK - 0.005), (Y_NOSE, Z_DECK - 0.017)] if fine \
        else [(Y_NOSE + 0.01, Z_DECK), (Y_NOSE, Z_DECK - 0.01)]
    p += [(Y_NOSE, Z_UNDER + 0.008), (Y_NOSE + 0.004, Z_UNDER)]
    if hole:
        p += [(HOLE[2], Z_UNDER), (HOLE[3], Z_UNDER)]
    return p


def worktop(hole=True, fine=True):
    prof = worktop_profile(hole, fine)
    bm = bmesh.new()
    xs = [-L_TOP, HOLE[0], HOLE[1], L_TOP] if hole else [-L_TOP, L_TOP]
    skip = ()
    if hole:
        a = prof.index((HOLE[3], Z_DECK))
        c = prof.index((HOLE[2], Z_UNDER))
        skip = ((1, a), (1, c))
    rings = sweep_x(bm, prof, xs, skip)
    walls = []
    if hole:   # the cut-out's four walls, from the deck down to the underside
        b, d = a + 1, c + 1
        A1, B1, A2, B2 = rings[1][a], rings[1][b], rings[2][a], rings[2][b]
        C1, D1, C2, D2 = rings[1][c], rings[1][d], rings[2][c], rings[2][d]
        for q in ((A1, B1, C1, D1), (A2, B2, C2, D2), (A1, A2, D2, D1), (B1, B2, C2, C1)):
            walls.append(bm.faces.new(q))
    set_slot(bm, 'laminate')
    bm.normal_update()
    # UVs: u along the run, the 2.2 m fitted to the sheet's 2 m (U_FIT: 116 px/m, under the cap) so the
    # wrap, where the bake's grime does not tile, never lands on the deck; v round the profile by arc length from the nose's underside, so
    # front edge, deck and splash run on without a seam; the end caps by (y, z); the cut-out walls boxed
    arc = [0.0]
    for i in range(1, len(prof) + 1):
        arc.append(arc[-1] + (Vector(prof[i % len(prof)]) - Vector(prof[i - 1])).length)
    start = arc[prof.index((Y_NOSE + 0.004, Z_UNDER))]
    total = arc[-1]
    vidx = {}
    for ring in rings:
        for i, v in enumerate(ring):
            vidx[v] = i
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('laminate')
    for f in bm.faces:
        if f in walls:
            continue
        if abs(f.normal.x) > 0.9 and len(f.verts) > 4:
            for l in f.loops:   # end cap: a plain patch of the sheet, clear of the burn ring and worn patch
                l[uvl].uv = ((1.45 + l.vert.co.y) / tw, (l.vert.co.z - 0.35) / th)
            continue
        ids = [vidx[l.vert] for l in f.loops]
        ss = [(arc[i] - start) % total for i in ids]
        if max(ss) - min(ss) > total / 2:   # the face across the start of v: keep it in one piece
            ss = [x + total if x < total / 2 else x for x in ss]
        for l, s in zip(f.loops, ss):
            l[uvl].uv = ((l.vert.co.x + L_TOP) * U_FIT / tw, (0.02 + s) / th)
    if walls:
        uv_box(bm, 'laminate', faces=walls)
    return obj_from(bm, 'worktop')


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
    rings = sweep_x(bm, prof, xs, skip)
    if pocket:   # the sink base is hollow under the bowl: four walls and a floor
        P1, Q1, P2, Q2 = rings[1][a], rings[1][a + 1], rings[2][a], rings[2][a + 1]
        low = {v: bm.verts.new((v.co.x, v.co.y, POCKET[4])) for v in (P1, Q1, P2, Q2)}
        for q in ((P1, Q1), (Q1, Q2), (Q2, P2), (P2, P1)):
            bm.faces.new((q[0], q[1], low[q[1]], low[q[0]]))
        bm.faces.new((low[P1], low[P2], low[Q2], low[Q1]))
    set_slot(bm, 'paint')
    bm.normal_update()
    uv_box(bm, 'paint')
    def shade(f):
        c = f.calc_center_median()
        if c.z < Z_KICK - 1e-4 and (f.normal.y < -0.5 or f.normal.z < -0.5):
            return SHADE_KICK
        if f.normal.y < -0.9 and abs(c.y - Y_FRAME) < 1e-4:
            return SHADE_FRAME
        return 1.0
    return obj_from(bm, 'carcass', shade=shade)


# ---- fronts
def openings():
    """(x0, x1, z0, z1, kind, pull) per front, in frame openings; kind 'drawer', 'false', 'door'.
    pull: where the pull sits ('mid' centred, 'l'/'r' at that edge's top)."""
    out = []
    for k, (c0, c1) in enumerate(CABS):
        x0 = c0 + (0.04 if k == 0 else 0.025)
        x1 = c1 - (0.04 if k == len(CABS) - 1 else 0.025)
        if k == 1:   # sink base: a false front, two doors on a 40 mm centre stile
            out.append((x0, x1, Z_DRAW0, Z_DRAW1, 'false', None))
            xm = (x0 + x1) / 2
            out.append((x0, xm - 0.02, Z_RAIL_B, Z_DOOR1, 'door', 'r'))
            out.append((xm + 0.02, x1, Z_RAIL_B, Z_DOOR1, 'door', 'l'))
        else:
            out.append((x0, x1, Z_DRAW0, Z_DRAW1, 'drawer', 'mid'))
            out.append((x0, x1, Z_RAIL_B, Z_DOOR1, 'door', 'r' if k == 0 else 'l'))
    return out


def front(x0, x1, z0, z1, rolled=True):
    """A lipped front: its back seats on the face frame, LIP_OVER past the opening all round."""
    bm = box_bm(x0 - LIP_OVER, Y_FRAME - LIP, z0 - LIP_OVER, x1 + LIP_OVER, Y_FRAME, z1 + LIP_OVER, 'paint')
    if rolled:
        edges = [e for e in bm.edges if all(v.co.y < Y_FRAME - LIP + 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=edges, offset=ROLL, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
        set_slot(bm, 'paint')   # L-035: bevel faces come out in slot 0; set it explicitly every time
    bm.normal_update()
    uv_box(bm, 'paint', offset=x0)
    return obj_from(bm, 'front')


PULL_C = 0.096     # pull centres (3 3/4 in)
PULL_OUT = 0.022   # standoff from the front
PULL_T = 0.005     # half section of the bar


def pull(cx, cz, vertical, simple=False):
    """Antique brass U pull, its two feet seated on the front's face (y = Y_FRAME - LIP)."""
    yf = Y_FRAME - LIP
    bm = bmesh.new()
    h = PULL_C / 2
    if simple:   # LOD1: the bar alone, standing on the face
        if vertical:
            bm = box_bm(cx - PULL_T, yf - PULL_OUT - PULL_T, cz - h - PULL_T, cx + PULL_T, yf, cz + h + PULL_T, 'metal')
        else:
            bm = box_bm(cx - h - PULL_T, yf - PULL_OUT - PULL_T, cz - PULL_T, cx + h + PULL_T, yf, cz + PULL_T, 'metal')
    elif vertical:
        pts = [Vector((cx, yf, cz - h)), Vector((cx, yf - PULL_OUT, cz - h)),
               Vector((cx, yf - PULL_OUT, cz + h)), Vector((cx, yf, cz + h))]
        sweep_path(bm, pts, (1, 0, 0), PULL_T, PULL_T)
    else:
        pts = [Vector((cx - h, yf, cz)), Vector((cx - h, yf - PULL_OUT, cz)),
               Vector((cx + h, yf - PULL_OUT, cz)), Vector((cx + h, yf, cz))]
        sweep_path(bm, pts, (0, 0, 1), PULL_T, PULL_T)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['brass_v'], offset=cx)
    return obj_from(bm, 'pull')


def fronts(rolled=True, pulls=True, simple_pulls=False):
    parts = []
    for x0, x1, z0, z1, kind, where in openings():
        parts.append(front(x0, x1, z0, z1, rolled))
        if not pulls or where is None:
            continue
        if where == 'mid':
            parts.append(pull((x0 + x1) / 2, (z0 + z1) / 2, False, simple_pulls))
        else:   # door: vertical pull near the top of the edge away from the hinge
            px = x1 - 0.04 if where == 'r' else x0 + 0.04
            parts.append(pull(px, z1 - 0.10, True, simple_pulls))
    return parts


# ---- sink
def ring_pts(r):
    hx, y0, y1, c, z = r
    return [(XS - hx + c, y0, z), (XS + hx - c, y0, z), (XS + hx, y0 + c, z), (XS + hx, y1 - c, z),
            (XS + hx - c, y1, z), (XS - hx + c, y1, z), (XS - hx, y1 - c, z), (XS - hx, y0 + c, z)]


def sink(rings=RINGS, name='sink'):
    """Rings joined in order into one closed stainless shell: inside of the bowl, rolled lip, rim, the
    rim's underside lying on the deck, the outside of the bowl through the cut-out. First and last ring
    are capped (the bowl bottom inside, with the drain, and outside)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in ring_pts(r)] for r in rings]
    for a, b in zip(vs, vs[1:]):
        for i in range(8):
            j = (i + 1) % 8
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bottom = bm.faces.new(vs[0])
    bm.faces.new(list(reversed(vs[-1])))
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['steel_v'], offset=0.1, faces=[f for f in bm.faces if f is not bottom])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('metal')
    du, dv = TEX['metal']['drain_at']
    for l in bottom.loops:   # drain at the bowl's centre, a little toward the back as real bowls have it
        l[uvl].uv = ((du + l.vert.co.x - XS) / tw, (dv + (l.vert.co.y - YB) * 0.9 - 0.02) / th)
    return obj_from(bm, name)


def faucet(fine=True):
    """Two-handle centreset on the sink's back deck: chrome base plate, gooseneck-less swing spout,
    two frustum handles."""
    parts = []
    z0 = Z_RIM
    bh = 0.024
    bm = box_bm(XS - 0.085, FAUCET_Y - 0.025, z0, XS + 0.085, FAUCET_Y + 0.025, z0 + bh, 'metal')
    if fine:
        top = [e for e in bm.edges if all(v.co.z > z0 + bh - 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=top, offset=0.006, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
        set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'])
    parts.append(obj_from(bm, 'faucet_base'))
    zt = z0 + bh
    bm = bmesh.new()
    if fine:
        path = [(FAUCET_Y, zt), (FAUCET_Y, zt + 0.075), (FAUCET_Y - 0.035, zt + 0.10),
                (YB + 0.07, zt + 0.10), (YB + 0.05, zt + 0.075)]
    else:
        path = [(FAUCET_Y, zt), (FAUCET_Y, zt + 0.09), (YB + 0.06, zt + 0.09)]
    sweep_path(bm, [Vector((XS, y, z)) for y, z in path], (1, 0, 0), 0.009, 0.009)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.3)
    parts.append(obj_from(bm, 'spout'))
    if fine:
        for s in (-1, 1):
            bm = box_bm(-0.017, -0.017, zt, 0.017, 0.017, zt + 0.032, 'metal')
            for v in bm.verts:
                if v.co.z > zt + 1e-4:
                    v.co.x *= 0.6
                    v.co.y *= 0.6
                v.co.x += XS + s * 0.06
                v.co.y += FAUCET_Y
            bm.normal_update()
            uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.6 + s * 0.1)
            parts.append(obj_from(bm, 'handle'))
    return parts


# ---- builds
def build():
    parts = [carcass(), worktop()]
    parts += fronts()
    parts.append(sink())
    parts += faucet()
    return parts


def build_lod1():
    """10 to 20 m: square fronts, bar pulls, no cut-out (the sink is a shallow tray on the deck: from
    eye height at 10 m the bowl is never seen), a plainer profile, the spout in two runs, no handles."""
    parts = [carcass(pocket=False), worktop(hole=False, fine=False)]
    parts += fronts(rolled=False, simple_pulls=True)
    tray = [(0.240, YB - 0.170, YB + 0.170, 0.045, Z_RIM - 0.004), RINGS[2], RINGS[3], RINGS[4]]
    parts.append(sink(tray, 'sink'))
    parts += faucet(fine=False)
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Carcass with its kick, a plain top, one slab per cabinet front,
    the sink rim as a slab."""
    parts = [carcass(pocket=False), worktop(hole=False, fine=False)]
    for k, (c0, c1) in enumerate(CABS):
        x0 = c0 + (0.04 if k == 0 else 0.025) - LIP_OVER
        x1 = c1 - (0.04 if k == len(CABS) - 1 else 0.025) + LIP_OVER
        bm = box_bm(x0, Y_FRAME - LIP, Z_RAIL_B - LIP_OVER, x1, Y_FRAME, Z_DRAW1 + LIP_OVER, 'paint')
        bm.normal_update()
        uv_box(bm, 'paint', offset=x0)
        parts.append(obj_from(bm, 'front'))
    hx, y0, y1 = RINGS[4][0], RINGS[4][1], RINGS[4][2]
    bm = box_bm(XS - hx, y0, Z_DECK, XS + hx, y1, Z_RIM, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['steel_v'])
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
        'faucet': (Vector((XS - 0.085, FAUCET_Y - 0.025, Z_DECK)), Vector((XS + 0.085, FAUCET_Y + 0.025, fh.z))),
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
