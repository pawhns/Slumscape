"""furn_fridge_a: the walk-up kitchen's top-freezer refrigerator, round 2 (quality pass, L-036, L-037).

Reference: a cheap 1980s top-freezer as a Port Carver landlord bought it and left it (Kenmore / Hotpoint
class, no brand shown): 0.76 m (30 in) wide, 1.67 m (66 in) tall, 0.72 m deep from the wall to the door
faces. Almond baked enamel. Parts, listed from the reference before the block-out (L-008, L-018): a
cabinet with rounded front vertical edges and a recessed toe space, a trim cap on the top with a rolled
nose; a freezer door over a fresh-food door with a 12 mm split, each a pressed skin with a rolled edge
all round and a slightly crowned face, seated on a dark vinyl gasket on the cabinet front (the dark line
in the split and down the sides); long vertical moulded handles (dark brown plastic with a chrome face
strip) on two end caps each, on the latch side (left); a small chrome nameplate with a plain script
mark on the freezer door; hinge covers on the cap and in the split; a black kick grille with five
slanted louvres. On the fresh-food door: a takeout menu card under a magnet, its lower corner curling,
and three more magnets, each a thin piece seated on the door (L-035) and coloured from the door's
elevation under it.

Round 2 (developer: "Increase the quality of these"; the lead's eight points): textures baked with the
'interior' preset and painted per face (furn_fridge_a_tex.py, shared measurements in
furn_fridge_a_layout.py); rolled door edges in three segments with smooth normals and a crowned face;
moulded handles on end caps; cap and rounded cabinet edges; louvred grille; nameplate; modelled magnets
and menu card. Round 1 was 228 tris (28% of the budget) and read as a slab.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_fridge_a_tex.py
first:
    python assets/blender/furniture/furn_fridge_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_fridge_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_fridge_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_fridge_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 0.76 x 0.72 m footprint (cabinet back to
the door faces' edges; the crown adds 4 mm and the handles stand 51 mm past it), metres. Material
slots: 0 'enamel', 1 'metal'; every LOD carries both in that order. Every surface is UV'd at 128 px/m
or less (measured again below). Lining up with furn_counter_a and furn_stove_a (all backs on the wall):
the counter's worktop nose is 0.62 m off the wall, the stove's door face 0.66 m; the fridge's cabinet
front is 0.675 m and its door faces 0.72 m.
Joints (L-035): every part sits on or into what holds it, measured in joints_mm. Material slots are set
again after every bevel. Normals: flat everywhere except the rolled and rounded faces (door rolls, the
crowned door face, the cabinet's rounded edges, the cap's nose, the handle grips), which are smooth
inside their own group and split from their neighbours by sharp edges. Mesh quality: each LOD goes
through assets/blender/topology.py clean() (L-033) and is triangulated with beauty before export.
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
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402  assets/blender/topology.py
import furn_fridge_a_layout as L  # noqa: E402

NAME = 'furn_fridge_a'
TEX = json.load(open(os.path.join(HERE, 'furn_fridge_a_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025
SHADE_KICK = 0.42
SHADE_FRONT = 0.5      # cabinet front and its rounded edges: show only in the split and the gaps round the doors
SHADE_UNDER = 0.55     # the cap's underside over the freezer door (the slit)
SLOTS = ['enamel', 'metal']
HW, Y_BACK, Y_CAB, Y_DOOR, Y_FACE = L.HW, L.Y_BACK, L.Y_CAB, L.Y_DOOR, L.Y_FACE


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


def sheet_m(slot):
    w, h = TEX[slot]['size_px']
    return w / PX_M, h / PX_M


# ---- UVs
def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_band(bm, faces, slot, band, u0=0.01, u1=None):
    """Box-project faces by their dominant axis, one island per axis and side, at most 1 m of texture per
    metre, into a v band (metres) of the slot's sheet: an island taller than the band is squeezed into it,
    one longer than the band's width is squeezed along u (lower density, never higher)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    u1 = tw - 0.01 if u1 is None else u1
    groups = {}
    for f in faces:
        ax = dominant(f.normal)
        groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
    for fs in groups.values():
        ax = dominant(fs[0].normal)
        pts = [planar(l.vert.co, ax) for f in fs for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        swap = (b1 - b0) > (a1 - a0)
        long_side, short = ((b1 - b0), (a1 - a0)) if swap else ((a1 - a0), (b1 - b0))
        kv = min(1.0, (band[1] - band[0] - 0.02) / max(short, 1e-6))
        ku = min(1.0, (u1 - u0) / max(long_side, 1e-6))
        for f in fs:
            for l in f.loops:
                a, b = planar(l.vert.co, ax)
                s, t = (b - b0, a - a0) if swap else (a - a0, b - b0)
                l[uv].uv = ((u0 + s * ku) / tw, (band[0] + 0.01 + t * kv) / th)


def uv_tile(bm, faces):
    """The clean enamel tile (L.TILE, metres on the enamel sheet)."""
    u0, v0, u1, v1 = L.TILE
    uv_band(bm, faces, 'enamel', (v0, v1), u0=u0, u1=u1)


def uv_plane(bm, faces, slot, axis, origin, uv0):
    """Planar map onto a fixed island: planar(co, axis) - origin, in metres, lands at uv0 (metres)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    for f in faces:
        for l in f.loops:
            a, b = planar(l.vert.co, axis)
            l[uv].uv = ((uv0[0] + a - origin[0]) / tw, (uv0[1] + b - origin[1]) / th)


def uv_door(bm, faces, door):
    """A door's elevation (layout FRESH_UV0 / FREEZER_UV0): (x, z) of the face, seen from the front."""
    z0 = (L.FRESH if door == 'door_fresh' else L.FREEZER)[0]
    uv0 = L.FRESH_UV0 if door == 'door_fresh' else L.FREEZER_UV0
    uv_plane(bm, faces, 'enamel', 1, (-HW, z0), uv0)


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


def set_slot(bm, slot, faces=None):
    """Faces to one slot. Called again after every bevel: bevel faces come out in slot 0 (L-035)."""
    for f in (faces if faces is not None else bm.faces):
        f.material_index = SLOTS.index(slot)


def finish_normals(bm):
    """Outward normals before any selection by normal (L-036: a sweep can wind inward)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()


def smooth_group(faces):
    """Smooth normals across these faces, a sharp edge wherever the group meets any other face."""
    group = set(faces)
    for f in group:
        f.smooth = True
        for e in f.edges:
            if any(g not in group for g in e.link_faces):
                e.smooth = False


def box_bm(x0, y0, z0, x1, y1, z1, slot):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    set_slot(bm, slot)
    finish_normals(bm)
    return bm


def frustum_bm(back, front, slot):
    """A closed frustum from two quads of four points each (same order): back and front faces, four
    sloped sides."""
    bm = bmesh.new()
    B = [bm.verts.new(p) for p in back]
    F = [bm.verts.new(p) for p in front]
    bm.faces.new(B)
    bm.faces.new(list(reversed(F)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((B[i], B[j], F[j], F[i]))
    set_slot(bm, slot)
    finish_normals(bm)
    return bm


def sweep_x(bm, profile, x0, x1):
    """Profile (y, z) swept along x from x0 to x1, capped at both ends. Returns the side faces in profile
    order (segment i -> i+1) and the two caps."""
    rings = [[bm.verts.new((x, y, z)) for (y, z) in profile] for x in (x0, x1)]
    n = len(profile)
    sides = []
    for i in range(n):
        j = (i + 1) % n
        sides.append(bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i])))
    caps = [bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[1])))]
    return sides, caps


def sweep_section(bm, pts, up, section):
    """A closed tube along a planar path whose plane is perpendicular to `up`: section is a list of
    (along side, along up) points, mitred at the bends, capped at both ends (the end caps lie square to
    the first and last segment). Returns the rings and the wall faces of each segment."""
    up = Vector(up).normalized()
    rings = []
    for i, p in enumerate(pts):
        d_in = (pts[i] - pts[i - 1]).normalized() if i > 0 else None
        d_out = (pts[i + 1] - pts[i]).normalized() if i < len(pts) - 1 else None
        t = (d_in + d_out).normalized() if d_in and d_out else (d_in or d_out)
        side = t.cross(up).normalized()
        seg = (d_in or d_out).cross(up).normalized()
        k = 1.0 / max(0.3, side.dot(seg))
        rings.append([bm.verts.new(p + side * (sa * k) + up * sb) for sa, sb in section])
    n = len(section)
    walls = []
    for a, b in zip(rings, rings[1:]):
        walls.append([bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)])
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return rings, walls


# ---- cabinet: one closed sweep with the recessed toe space, its front vertical edges rounded
def body(fine=True):
    prof = [(Y_BACK, 0.0), (L.Y_KICK, 0.0), (L.Y_KICK, L.Z_KICK), (Y_CAB, L.Z_KICK), (Y_CAB, L.Z_CAB),
            (Y_BACK, L.Z_CAB)]
    bm = bmesh.new()
    sweep_x(bm, prof, -HW, HW)
    finish_normals(bm)
    round_faces = []
    if fine:
        edges = [e for e in bm.edges if all(abs(v.co.y - Y_CAB) < 1e-5 and abs(abs(v.co.x) - HW) < 1e-5
                                            for v in e.verts) and abs(e.verts[0].co.z - e.verts[1].co.z) > 0.5]
        r = bmesh.ops.bevel(bm, geom=edges, offset=L.CAB_R, offset_type='OFFSET', segments=L.CAB_SEG,
                            profile=0.5, affect='EDGES', clamp_overlap=True)
        finish_normals(bm)
        round_faces = list(r['faces'])
    set_slot(bm, 'enamel')   # L-035: bevel faces come out in slot 0; set it explicitly every time
    ends = [f for f in bm.faces if abs(f.normal.x) > 0.99]
    uv_plane(bm, ends, 'enamel', 0, (Y_CAB, 0.0), L.SIDE_UV0)
    uv_tile(bm, [f for f in bm.faces if f not in ends])
    if round_faces:
        smooth_group(round_faces)

    def shade(f):
        c = f.calc_center_median()
        if c.z < L.Z_KICK + 1e-4 and (f.normal.y < -0.5 or f.normal.z < -0.5) and f not in ends:
            return SHADE_KICK
        if (f.normal.y < -0.9 and abs(c.y - Y_CAB) < 1e-4) or f in round_set:
            return SHADE_FRONT
        return 1.0
    round_set = set(round_faces)    # the rounded edges show only in the gap beside each door: dark there
    return obj_from(bm, 'body', shade=shade)


def cap(fine=True):
    """Trim cap on the cabinet top, its rolled nose flush with the door faces' edges."""
    z0, z1 = L.CAP
    r = L.CAP_R
    if fine:
        cy = Y_FACE + r

        def arc(cz, a0, a1):
            n = L.CAP_SEG
            return [(cy + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                     cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
        prof = [(Y_BACK, z0)] + arc(z0 + r, 270, 180) + arc(z1 - r, 180, 90) + [(Y_BACK, z1)]
        bm = bmesh.new()
        sides, _caps = sweep_x(bm, prof, -HW, HW)
        finish_normals(bm)
        nose = sides[1:1 + 2 * L.CAP_SEG + 1]
    else:
        bm = box_bm(-HW, Y_FACE, z0, HW, Y_BACK, z1, 'enamel')
        nose = []
    set_slot(bm, 'enamel')
    uv_tile(bm, list(bm.faces))
    if nose:
        smooth_group(nose)

    def shade(f):
        return SHADE_UNDER if f.normal.z < -0.9 else 1.0
    return obj_from(bm, 'cap', shade=shade)


def gasket(z0, z1):
    """Dark vinyl gasket as a closed slab: back on the flat of the cabinet front, front under the door's
    back, flush with the door's top and bottom so its dark end shows in the split."""
    bm = box_bm(-L.GASKET_X, Y_DOOR, z0, L.GASKET_X, Y_CAB, z1, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.GASKET_V)
    return obj_from(bm, 'gasket')


def door(spec, name, level=0, y_back=Y_DOOR):
    """A pressed door skin: flat back on the gasket, square sides, a rolled edge round the face in
    ROLL_SEG segments, the face crowned (its middle panel CROWN proud). level 1: a single 45 degree
    chamfer, no crown; level 2: a plain box."""
    z0, z1 = spec
    R = L.ROLL
    if level == 2:
        bm = box_bm(-HW, Y_FACE, z0, HW, y_back, z1, 'enamel')
        face = [f for f in bm.faces if f.normal.y < -0.9]
        uv_door(bm, face, name)
        uv_tile(bm, [f for f in bm.faces if f not in face])
        return obj_from(bm, name)
    bm = bmesh.new()
    segs = L.ROLL_SEG if level == 0 else 1
    crown = level == 0

    def ring(theta, y=None):
        c, s = math.cos(theta), math.sin(theta)
        xk = HW - R + R * c
        zb, zt = z0 + R - R * c, z1 - R + R * c
        yy = Y_FACE + R - R * s if y is None else y
        lift = L.CROWN * s if (crown and y is None) else 0.0
        if crown:
            pts = [(-xk, yy, zb), (-L.XC, yy - lift, zb), (L.XC, yy - lift, zb), (xk, yy, zb),
                   (xk, yy, zt), (L.XC, yy - lift, zt), (-L.XC, yy - lift, zt), (-xk, yy, zt)]
        else:
            pts = [(-xk, yy, zb), (xk, yy, zb), (xk, yy, zt), (-xk, yy, zt)]
        return [bm.verts.new(p) for p in pts]
    back = ring(0.0, y_back)
    rings = [ring(math.pi / 2 * k / segs) for k in range(segs + 1)]
    n = len(back)

    def strip(a, b):
        return [bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)]
    strip(back, rings[0])
    roll = []
    for a, b in zip(rings, rings[1:]):
        roll += strip(a, b)
    bm.faces.new(list(reversed(back)))
    F = rings[-1]
    if crown:
        front = [bm.faces.new((F[0], F[1], F[6], F[7])), bm.faces.new((F[1], F[2], F[5], F[6])),
                 bm.faces.new((F[2], F[3], F[4], F[5]))]
    else:
        front = [bm.faces.new(F)]
    finish_normals(bm)
    set_slot(bm, 'enamel')
    uv_door(bm, roll + front, name)
    uv_tile(bm, [f for f in bm.faces if f not in roll and f not in front])
    if level == 0:
        smooth_group(roll)
        smooth_group(front)
    return obj_from(bm, name)


def plate_quads(x0, z0, x1, z1, y_off, inset=0.0, out=0.0):
    """Back and front quads of a frustum seated on the door face (crown followed per vertex): the back at
    face_y(x) - y_off, the front `out` further and inset."""
    back = [(x, L.face_y(x) - y_off, z) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
    fx0, fz0, fx1, fz1 = x0 + inset, z0 + inset, x1 - inset, z1 - inset
    front = [(x, L.face_y(x) - y_off - out, z) for x, z in ((fx0, fz0), (fx1, fz0), (fx1, fz1), (fx0, fz1))]
    return back, front


def handle(name, fine=True):
    """Long vertical moulded handle: two end caps (frustum plates) on the door face, a grip of octagonal
    section on two standoffs, its chrome face strip forward."""
    za, zb = L.HANDLES[name]
    x = L.HANDLE_X
    pw, ph, pt, pi = L.PLATE
    w, d, c = L.BAR
    parts = []
    tag = name.split('_')[1]
    if not fine:
        y0 = Y_FACE
        bm = box_bm(x - w, y0 - pt - L.BAR_OUT - d, za - ph, x + w, y0, zb + ph, 'metal')
        front = [f for f in bm.faces if f.normal.y < -0.9]
        uv_band(bm, front, 'metal', L.CHROME_V)
        uv_band(bm, [f for f in bm.faces if f not in front], 'metal', L.PLASTIC_V)
        return [obj_from(bm, 'handle_' + tag)]
    for zc in (za, zb):
        back, front = plate_quads(x - pw, zc - ph, x + pw, zc + ph, 0.0, pi, pt)
        bm = frustum_bm(back, front, 'metal')
        uv_band(bm, list(bm.faces), 'metal', L.PLASTIC_V)
        parts.append(obj_from(bm, 'plate_' + tag))
    yp = L.face_y(x) - pt
    pts = [Vector((x, yp, za)), Vector((x, yp - L.BAR_OUT, za)), Vector((x, yp - L.BAR_OUT, zb)),
           Vector((x, yp, zb))]
    # section (along side, along up): side is the depth (y) on the grip, up is x
    sec = [(-d, -w + c), (-d + c, -w), (d - c, -w), (d, -w + c), (d, w - c), (d - c, w), (-d + c, w), (-d, w - c)]
    bm = bmesh.new()
    rings, walls = sweep_section(bm, pts, (1, 0, 0), sec)
    for v in rings[0] + rings[-1]:      # the feet follow the end cap's sloped face exactly (crown)
        v.co.y = L.face_y(v.co.x) - pt
    finish_normals(bm)
    set_slot(bm, 'metal')
    chrome = [f for f in walls[1] if f.normal.y < -0.9]
    uv_band(bm, chrome, 'metal', L.CHROME_V)
    uv_band(bm, [f for f in bm.faces if f not in chrome], 'metal', L.PLASTIC_V)
    for wl in walls:
        smooth_group(wl)
    parts.append(obj_from(bm, 'handle_' + tag))
    return parts


def badge():
    x0, z0, x1, z1, t, i = L.BADGE
    back, front = plate_quads(x0, z0, x1, z1, 0.0, i, t)
    bm = frustum_bm(back, front, 'enamel')
    uv_door(bm, list(bm.faces), 'door_freezer')
    return obj_from(bm, 'badge')


def magnet(spec):
    name, door_name, x0, z0, x1, z1 = spec
    on_card = L.CARD[0] <= x0 and x1 <= L.CARD[2] and L.CARD[1] <= z0 and z1 <= L.CARD[3]
    back, front = plate_quads(x0, z0, x1, z1, L.CARD[4] if on_card else 0.0, L.MAG_IN, L.MAG_T)
    bm = frustum_bm(back, front, 'enamel')
    uv_door(bm, list(bm.faces), door_name)
    return obj_from(bm, 'magnet_' + name)


def card():
    """The takeout menu: a 1.5 mm card flat on the door's middle panel, its lower right corner curled
    out CARD_LIFT (the corner's own vertex only, front and back)."""
    x0, z0, x1, z1, t = L.CARD
    xs = [x0, x1 - L.CARD_CURL, x1]
    zs = [z0, z0 + L.CARD_CURL, z1]
    bm = bmesh.new()

    def layer(off):
        g = {}
        for i, x in enumerate(xs):
            for j, z in enumerate(zs):
                lift = L.CARD_LIFT if (i == 2 and j == 0) else 0.0
                g[i, j] = bm.verts.new((x, L.face_y(x) - off - lift, z))
        return g
    B, F = layer(0.0), layer(t)
    for i in range(2):
        for j in range(2):
            bm.faces.new((B[i, j], B[i, j + 1], B[i + 1, j + 1], B[i + 1, j]))
            bm.faces.new((F[i, j], F[i + 1, j], F[i + 1, j + 1], F[i, j + 1]))
    rim = [(i, 0) for i in range(3)] + [(2, j) for j in range(1, 3)] + [(i, 2) for i in (1, 0)] + [(0, 1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((B[a], B[b], F[b], F[a]))
    bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method='BEAUTY', ngon_method='BEAUTY')
    finish_normals(bm)
    set_slot(bm, 'enamel')
    uv_door(bm, list(bm.faces), 'door_fresh')
    return obj_from(bm, 'card')


def grille(fine=True):
    hw, yb, z0, yf, z1 = L.GRILLE
    bm = box_bm(-hw, yf, z0, hw, yb, z1, 'metal')
    if fine:
        uv_band(bm, list(bm.faces), 'metal', L.GRILLE_V)
    else:
        face = [f for f in bm.faces if f.normal.y < -0.9]
        uv_plane(bm, face, 'metal', 1, (-hw, z0), L.GRILLE_PAINT_UV0)
        uv_band(bm, [f for f in bm.faces if f not in face], 'metal', L.GRILLE_V)
    return obj_from(bm, 'grille')


def louvre(zt):
    yf = L.GRILLE[3]
    bm = bmesh.new()
    sweep_x(bm, [(yf + dy, zt + dz) for dy, dz in L.LOUVRE], -L.LOUVRE_HW, L.LOUVRE_HW)
    finish_normals(bm)
    set_slot(bm, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.LOUVRE_V)

    def shade(f):
        if f.normal.z < -0.3:
            return 0.45        # underside
        return 1.0 if f.normal.z > 0.3 else 0.8   # lit top, the front lip a step down
    return obj_from(bm, 'louvre', shade=shade)


def hinge_mid():
    x0, x1, yb, yf, z0, z1 = L.HINGE_MID
    bm = box_bm(x0, yf, z0, x1, yb, z1, 'enamel')
    uv_tile(bm, list(bm.faces))
    return obj_from(bm, 'hinge_mid', shade=lambda f: 0.8)


def hinge_top():
    """Moulded hinge cover on the cap: a frustum, its top inset 6 mm."""
    x0, x1, y0, y1, z0, z1 = L.HINGE_TOP
    i = 0.006
    back = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]
    front = [(x0 + i, y0 + i, z1), (x1 - i, y0 + i, z1), (x1 - i, y1 - i, z1), (x0 + i, y1 - i, z1)]
    bm = frustum_bm(back, front, 'enamel')
    uv_tile(bm, list(bm.faces))
    return obj_from(bm, 'hinge_top', shade=lambda f: 0.88)


# ---- builds
def build():
    parts = [body(), cap(), gasket(*L.FRESH), gasket(*L.FREEZER)]
    parts += [door(L.FRESH, 'door_fresh'), door(L.FREEZER, 'door_freezer')]
    parts += handle('handle_fresh') + handle('handle_freezer')
    parts += [badge(), card()] + [magnet(m) for m in L.MAGNETS]
    parts.append(grille())
    parts += [louvre(z) for z in L.LOUVRES]
    parts += [hinge_mid(), hinge_top()]
    return parts


def build_lod1():
    """10 to 20 m: square cabinet edges and cap, doors with a single chamfer and no crown, box handles,
    the grille with its louvres painted; the card, magnets and nameplate drop (the door's elevation
    carries them painted in the same place). Gaskets and hinges kept: they draw the door lines."""
    parts = [body(fine=False), cap(fine=False), gasket(*L.FRESH), gasket(*L.FREEZER)]
    parts += [door(L.FRESH, 'door_fresh', level=1), door(L.FREEZER, 'door_freezer', level=1)]
    parts += handle('handle_fresh', fine=False) + handle('handle_freezer', fine=False)
    parts.append(grille(fine=False))
    parts += [hinge_mid(), hinge_top()]
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Cabinet, cap, two plain doors seated straight on the cabinet front
    (no gasket), box handles, the painted grille."""
    parts = [body(fine=False), cap(fine=False)]
    parts += [door(L.FRESH, 'door_fresh', level=2, y_back=Y_CAB),
              door(L.FREEZER, 'door_freezer', level=2, y_back=Y_CAB)]
    parts += handle('handle_fresh', fine=False) + handle('handle_freezer', fine=False)
    parts.append(grille(fine=False))
    return parts


# ---- QC (as furn_stove_a.py)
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

    def highest(vs):
        z = max(v.z for v in vs)
        return [v for v in vs if v.z > z - 1e-5]

    def rear(tol=1e-5):
        """The back: every vertex within tol of the rearmost (tol covers a back that follows the crown)."""
        def f(vs):
            y = max(v.y for v in vs)
            return [v for v in vs if v.y > y - tol]
        return f

    def front(vs):
        y = min(v.y for v in vs)
        return [v for v in vs if v.y < y + 1e-5]
    doors = ['door_fresh', 'door_freezer']
    r = {
        'cap_on_cabinet': worst('cap', lambda vs: [v for v in lowest(vs) if v.y >= Y_CAB - 1e-6], ['body']),
        'gasket_backs_on_cabinet': worst('gasket', rear(), ['body']),
        'gasket_fronts_under_doors': worst('gasket', front, doors),
        'end_caps_on_door_fresh': worst('plate_fresh', rear(0.0012), ['door_fresh']),
        'end_caps_on_door_freezer': worst('plate_freezer', rear(0.0012), ['door_freezer']),
        'handle_feet_on_end_caps_fresh': worst('handle_fresh', rear(0.0012), ['plate_fresh']),
        'handle_feet_on_end_caps_freezer': worst('handle_freezer', rear(0.0012), ['plate_freezer']),
        'badge_on_freezer_door': worst('badge', rear(0.001), ['door_freezer']),
        # the card's back except its curled corner (the corner's own vertex, measured below)
        'card_on_door_fresh': worst('card', rear(0.0007), ['door_fresh']),
        'grille_back_on_toe_space': worst('grille', rear(), ['body']),
        'grille_top_under_cabinet': worst('grille', highest, ['body']),
        'louvres_on_grille': worst('louvre', rear(), ['grille']),
        'hinge_mid_on_cabinet': worst('hinge_mid', rear(), ['body']),
        # only the corners in front of the door backs: the rear ones stand on the cabinet over the gasket gap
        'hinge_mid_under_freezer': worst('hinge_mid', lambda vs: [v for v in highest(vs) if v.y <= Y_DOOR],
                                         ['door_freezer']),
        'hinge_mid_on_fresh': worst('hinge_mid', lambda vs: [v for v in lowest(vs) if v.y <= Y_DOOR], ['door_fresh']),
        'hinge_top_on_cap': worst('hinge_top', lowest, ['cap']),
    }
    for name, door_name, x0, z0, x1, z1 in L.MAGNETS:
        on_card = L.CARD[0] <= x0 and x1 <= L.CARD[2] and L.CARD[1] <= z0 and z1 <= L.CARD[3]
        r[f'magnet_{name}_on_{"card" if on_card else door_name}'] = worst(
            f'magnet_{name}', rear(0.0012), ['card'] if on_card else [door_name])
    # the curl, for the record: the lifted corner's face off the door (5 mm lift + the card's 1.5 mm;
    # lifted on purpose, the rest of the card is measured above)
    r['card_corner_curl_mm'] = worst('card', lambda vs: [v for v in vs if v.x > L.CARD[2] - 1e-5 and
                                                         v.z < L.CARD[1] + 1e-5], ['door_fresh'])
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
    """Native px/m per slot, measured from the UVs (texel.py cap 128)."""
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


def finish_lod(parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    joints = joint_report(parts) if with_joints else None
    shut = {o.name: closed(o) for o in parts}
    o = join(parts, name)
    bm = _bm_of(o)
    clean = topology.clean(bm)
    # L-033: triangulate with beauty here, so the exporter never fans an n-gon (the body's ends are
    # concave ten-gons)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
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
    clean_scene()
    MATS = [mat(s, os.path.join(HERE, '..', '..', '..', 'game', 'assets', 'textures', 'props', TEX[s]['texture']))
            for s in SLOTS]
    parts = build()
    lo, hi = aabb(parts)
    fridge, report = finish_lod(parts, NAME, with_joints=True)
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', **report}
    # colliders (R3: none bigger than what you see): the cabinet and cap behind the doors, the toe space
    # to the louvres' face, the doors from the crown to the cabinet front (up to the cap's top, which
    # overhangs them), each handle from the door to the grip's face. The top hinge (7 mm), the magnets
    # and the menu card stay open.
    g = L.GRILLE
    yl = g[3] + min(dy for dy, _dz in L.LOUVRE)
    pw, ph, pt, _pi = L.PLATE
    boxes = {
        'cabinet': (Vector((-HW, Y_CAB, L.Z_KICK)), Vector((HW, Y_BACK, L.CAP[1]))),
        'toe': (Vector((-HW, yl, 0.0)), Vector((HW, Y_BACK, L.Z_KICK))),
        'doors': (Vector((-HW, Y_FACE - L.CROWN, L.FRESH[0])), Vector((HW, Y_CAB, L.CAP[1]))),
    }
    for k, (za, zb) in L.HANDLES.items():
        yf = L.face_y(L.HANDLE_X) - pt - L.BAR_OUT - L.BAR[1]
        boxes[k] = (Vector((L.HANDLE_X - pw, yf, za - ph)), Vector((L.HANDLE_X + pw, Y_FACE, zb + ph)))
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
