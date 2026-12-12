"""furn_stove_a: the walk-up kitchen's freestanding 30-inch gas range, round 2 (quality pass, L-036).

Reference: a builder-grade 1970s-80s 30-inch freestanding gas range as a Port Carver landlord bought it
and left it (Magic Chef / Tappan class, no brand shown): 0.77 m wide, 0.66 m deep over the door, deck at
0.91 m to line up with the counter, a backguard with a sloped clock panel under a chrome cap. White
porcelain enamel, clean but for crisp chips at the edges and grease where hands and pots go. Four
burners, each a cast head with a ring of ports under a black cap, in a chrome drip pan, under a square
cast-iron grate raised on four corner feet with a finger from each inner corner. Front-mounted controls
on a brushed steel manifold panel with chrome trim, tucked under the cooktop's chrome nose strip: four
skirted burner knobs and the oven knob, each over a printed dial ring. A lift-down oven door with a
chrome-bezelled window (smoked glass, the inner door and racks seen through it), a chunky chrome bar
handle on standoffs, a broiler drawer with a chrome lip pull, a black recessed kick plate.

Round 2 (developer: "Increase the quality of these"; the lead's eight points): textures baked with the
'interior' preset and painted per face (furn_stove_a_tex.py, shared measurements in
furn_stove_a_layout.py); grates lifted 26 mm on corner feet with diagonal fingers; modelled burners with
a chamfered cap; drip pans painted as chrome bowls; skirted knobs; a window tray with the glass sunk in a
sloped chrome bezel; a chunkier handle; a chrome cap on the backguard and a chrome strip on the nose. The
body and cooktop are one sweep now (no hidden faces between them).

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_stove_a_tex.py
first:
    python assets/blender/furniture/furn_stove_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_stove_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_stove_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_stove_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 0.77 x 0.66 m footprint (body back to the
door's face; the handle stands past it), metres. Material slots: 0 'enamel', 1 'metal'; every LOD
carries both in that order. Every surface is UV'd at 128 px/m or less (measured again below).
Joints (L-035): every part sits on or into what holds it, measured in joints_mm. Material slots are set
again after every bevel. Mesh quality: each LOD goes through assets/blender/topology.py clean() (L-033)
and is triangulated with beauty before export.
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
import furn_stove_a_layout as L  # noqa: E402

NAME = 'furn_stove_a'
TEX = json.load(open(os.path.join(HERE, 'furn_stove_a_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025
SHADE_KICK = 0.42
SHADE_FRAME = 0.84
SHADE_UNDER = 0.7      # the nose's underside and the panel's bottom
SLOTS = ['enamel', 'metal']
HW, Y_BACK, Y_FRAME, Y_FACE, Y_NOSE = L.HW, L.Y_BACK, L.Y_FRAME, L.Y_FACE, L.Y_NOSE
Z_BODY, Z_DECK = L.Z_BODY, L.Z_DECK
GUARD_HW = HW - 0.005   # the backguard stands 5 mm in from the body's ends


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
    one longer than the sheet is squeezed along u (lower density, never higher)."""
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
    """The clean enamel tile (u 0..1, v 0..1 m of the enamel sheet)."""
    uv_band(bm, faces, 'enamel', (L.TILE[1], L.TILE[3]), u0=0.01, u1=L.TILE[2] - 0.01)


def uv_plane(bm, faces, slot, axis, origin, uv0, scale=(1.0, 1.0)):
    """Planar map onto a fixed island: planar(co, axis) - origin, in metres, lands at uv0 (metres)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    for f in faces:
        for l in f.loops:
            a, b = planar(l.vert.co, axis)
            l[uv].uv = ((uv0[0] + (a - origin[0]) * scale[0]) / tw, (uv0[1] + (b - origin[1]) * scale[1]) / th)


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


def box_bm(x0, y0, z0, x1, y1, z1, slot):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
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


def lathe_y(bm, cx, cz, y0, prof, n, phase):
    """A closed lathe about a line along -y from (cx, y0, cz): prof is (radius, distance out)."""
    rings = []
    for r, d in prof:
        rings.append([bm.verts.new((cx + r * math.cos(phase + 2 * math.pi * i / n), y0 - d,
                                    cz + r * math.sin(phase + 2 * math.pi * i / n))) for i in range(n)])
    walls = []
    for a, b in zip(rings, rings[1:]):
        walls.append([bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)])
    back, front = bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[-1])))
    return walls, back, front


def lathe_z(bm, cx, cy, z0, prof, n, phase):
    """A closed lathe about a vertical line through (cx, cy) from z0: prof is (radius, height)."""
    rings = []
    for r, h in prof:
        rings.append([bm.verts.new((cx + r * math.cos(phase + 2 * math.pi * i / n),
                                    cy + r * math.sin(phase + 2 * math.pi * i / n), z0 + h)) for i in range(n)])
    walls = []
    for a, b in zip(rings, rings[1:]):
        walls.append([bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)])
    bottom, top = bm.faces.new(list(reversed(rings[0]))), bm.faces.new(rings[-1])
    return walls, bottom, top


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
        k = 1.0 / max(0.3, side.dot(seg))
        rings.append([bm.verts.new(p + side * (sa * hw * k) + up * (sb * hh))
                      for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))


# ---- body and cooktop: one closed sweep from the floor to the deck
def body(fine=True):
    yn = Y_NOSE
    if fine:
        prof = [(Y_BACK, 0.0), (L.Y_KICK, 0.0), (L.Y_KICK, L.Z_KICK), (Y_FRAME, L.Z_KICK), (Y_FRAME, Z_BODY),
                (yn + 0.005, Z_BODY), (yn, Z_DECK - 0.016), (yn + 0.002, Z_DECK - 0.006), (L.NOSE_TOP, Z_DECK),
                (Y_BACK, Z_DECK)]
        chrome = {5, 6, 7}
    else:
        prof = [(Y_BACK, 0.0), (L.Y_KICK, 0.0), (L.Y_KICK, L.Z_KICK), (Y_FRAME, L.Z_KICK), (Y_FRAME, Z_BODY),
                (yn, Z_BODY), (yn, Z_DECK), (Y_BACK, Z_DECK)]
        chrome = {5}
    bm = bmesh.new()
    sides, caps = sweep_x(bm, prof, -HW, HW)
    finish_normals(bm)
    set_slot(bm, 'enamel')
    nose = [sides[i] for i in sorted(chrome)]
    set_slot(bm, 'metal', nose)
    deck = sides[len(prof) - 2]
    uv_band(bm, nose, 'metal', L.CHROME_V)
    uv_plane(bm, [deck], 'enamel', 2, L.COOK_XY0, L.COOK_UV0)
    uv_plane(bm, caps, 'enamel', 0, (Y_NOSE, 0.0), L.SIDE_UV0)
    uv_tile(bm, [f for f in bm.faces if f not in nose and f is not deck and f not in caps])

    def shade(f):
        c = f.calc_center_median()
        if c.z < L.Z_KICK + 1e-4 and (f.normal.y < -0.5 or f.normal.z < -0.5) and f not in caps:
            return SHADE_KICK
        if f.normal.y < -0.9 and abs(c.y - Y_FRAME) < 1e-4:
            return SHADE_FRAME
        if f.normal.z < -0.9 and c.z > 0.5:
            return SHADE_UNDER
        return 1.0
    return obj_from(bm, 'body', shade=shade)


def backguard():
    bm = bmesh.new()
    sides, caps = sweep_x(bm, L.GUARD, -GUARD_HW, GUARD_HW)
    finish_normals(bm)
    set_slot(bm, 'enamel')
    cap = [sides[i] for i in L.GUARD_CAP]
    set_slot(bm, 'metal', cap)
    front = [sides[i] for i in L.GUARD_FRONT]
    uv_band(bm, cap, 'metal', L.CHROME_V)
    uv_tile(bm, [f for f in bm.faces if f not in cap and f not in front])
    # the clock panel by arc length up from the deck: the foot, then the slope
    p4, p5, p6 = (Vector(L.GUARD[i]) for i in (4, 5, 6))
    arc = {6: 0.0, 5: (p5 - p6).length}
    arc[4] = arc[5] + (p4 - p5).length
    uvl = bm.loops.layers.uv.verify()
    tw, th = sheet_m('enamel')
    gu, gv = L.GUARD_UV0
    for f in front:
        for l in f.loops:
            co = l.vert.co
            k = next(i for i in (4, 5, 6) if abs(L.GUARD[i][0] - co.y) < 1e-5 and abs(L.GUARD[i][1] - co.z) < 1e-5)
            l[uvl].uv = ((gu + co.x + HW) / tw, (gv + arc[k]) / th)
    return obj_from(bm, 'backguard')


def panel():
    x0, y0, z0, x1, y1, z1 = L.PANEL
    bm = box_bm(x0, y0, z0, x1, y1, z1, 'metal')
    front = [f for f in bm.faces if f.normal.y < -0.9]
    uv_plane(bm, front, 'metal', 1, (x0, z0), (L.PANEL_U0, L.PANEL_V[0] + 0.01))
    uv_band(bm, [f for f in bm.faces if f not in front], 'metal', L.CHROME_V)

    def shade(f):
        return SHADE_UNDER if f.normal.z < -0.9 else 1.0
    return obj_from(bm, 'panel', shade=shade)


def knob(kx, fine=True):
    """Skirted Bakelite knob, its back seated on the panel's face: a chrome skirt flaring onto the panel,
    the fluted black grip, the face with a white pointer (up: off)."""
    yb = L.PANEL[1]
    kz = L.KNOB_Z
    if fine:
        bm = bmesh.new()
        walls, back, face = lathe_y(bm, kx, kz, yb, L.KNOB, 6, math.pi / 2 + math.pi / 6)
        finish_normals(bm)
        set_slot(bm, 'metal')
        uv_band(bm, walls[0] + [back], 'metal', L.CHROME_V, u0=0.05 + 0.15 * L.KNOB_X.index(kx), u1=0.99)
        uv_band(bm, walls[1], 'metal', L.KNOB_V, u0=0.02 + 0.08 * L.KNOB_X.index(kx), u1=0.49)
        uv_plane(bm, [face], 'metal', 1, (kx, kz), L.KNOB_FACE_C)
    else:
        r = L.KNOB[2][0]
        bm = box_bm(kx - r, yb - L.KNOB[2][1], kz - r, kx + r, yb, kz + r, 'metal')
        face = [f for f in bm.faces if f.normal.y < -0.9]
        uv_band(bm, [f for f in bm.faces if f not in face], 'metal', L.KNOB_V, u1=0.49)
        uv_plane(bm, face, 'metal', 1, (kx, kz), L.KNOB_FACE_C)
    return obj_from(bm, 'knob')


def front(spec, name, uv0, rolled=True):
    half, z0, z1 = spec
    bm = box_bm(-half, Y_FACE, z0, half, Y_FRAME, z1, 'enamel')
    if rolled:
        edges = [e for e in bm.edges if all(abs(v.co.y - Y_FACE) < 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=edges, offset=L.ROLL, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
        finish_normals(bm)
    set_slot(bm, 'enamel')   # L-035: bevel faces come out in slot 0; set it explicitly every time
    face = [f for f in bm.faces if f.normal.y < -0.3]
    uv_plane(bm, face, 'enamel', 1, (-half, z0), uv0)
    uv_tile(bm, [f for f in bm.faces if f not in face])
    return obj_from(bm, name)


def window(fine=True):
    """Chrome bezel tray on the door's face with the smoked glass sunk inside it: outer walls, a flat
    bezel face, a sloped inner wall down to the glass."""
    hw, z0, z1 = L.WIN_HW, L.WIN_Z0, L.WIN_Z1
    gh, gz0, gz1 = L.GLASS
    bm = bmesh.new()
    if fine:
        def rect(h, a, b, y):
            return [bm.verts.new(p) for p in ((-h, y, a), (h, y, a), (h, y, b), (-h, y, b))]
        bez = L.WIN_BEZ
        B = rect(hw, z0, z1, Y_FACE)
        F = rect(hw, z0, z1, Y_FACE - L.WIN_OUT)
        I = rect(hw - bez, z0 + bez, z1 - bez, Y_FACE - L.WIN_OUT)
        G = rect(gh, gz0, gz1, Y_FACE - L.WIN_GLASS)
        bm.faces.new(B)
        for a, b in ((B, F), (F, I), (I, G)):
            for i in range(4):
                j = (i + 1) % 4
                bm.faces.new((a[i], a[j], b[j], b[i]))
        glass = bm.faces.new(list(reversed(G)))
        finish_normals(bm)
        set_slot(bm, 'metal')
        trim = [f for f in bm.faces if f is not glass]
    else:
        bm.free()
        bm = box_bm(-gh, Y_FACE - L.WIN_GLASS, gz0, gh, Y_FACE, gz1, 'metal')
        glass = next(f for f in bm.faces if f.normal.y < -0.9)
        trim = [f for f in bm.faces if f is not glass]
    uv_band(bm, trim, 'metal', L.CHROME_V)
    uv_plane(bm, [glass], 'metal', 1, (-gh, gz0), L.GLASS_UV0)
    return obj_from(bm, 'window')


def handle(simple=False):
    """Chunky chrome bar on two standoffs, its feet seated on the door's face."""
    half, z, out, t = L.HANDLE
    if simple:
        bm = box_bm(-half - t, Y_FACE - out - t, z - t, half + t, Y_FACE, z + t, 'metal')
    else:
        bm = bmesh.new()
        pts = [Vector((-half, Y_FACE, z)), Vector((-half, Y_FACE - out, z)), Vector((half, Y_FACE - out, z)),
               Vector((half, Y_FACE, z))]
        sweep_path(bm, pts, (0, 0, 1), t, t)
        finish_normals(bm)
    set_slot(bm, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.CHROME_V)
    return obj_from(bm, 'handle')


def pull():
    half, z, d, t = L.PULL
    bm = box_bm(-half, Y_FACE - d, z - t, half, Y_FACE, z + t, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.CHROME_V)
    return obj_from(bm, 'pull')


# ---- grates and burners
def rot(p, k):
    x, y = p
    for _ in range(k):
        x, y = -y, x
    return x, y


def grate(cx, cy):
    """Square cast-iron grate as one closed solid (genus 1): the frame's top at G_TOP, its underside at
    G_BOT (lifted clear of the burner), a foot under each corner tapering from the bars down to a point
    on the deck, and a finger from each inner corner reaching diagonally towards the burner."""
    O, I = L.G_O, L.G_O - L.G_BAR
    e, t, f = L.G_FIN_E, L.G_FIN_T, L.G_FOOT
    zt, zb, zd = Z_DECK + L.G_TOP, Z_DECK + L.G_BOT, Z_DECK
    bm = bmesh.new()

    def V(p, z):
        return bm.verts.new((cx + p[0], cy + p[1], z))
    # per corner k (corner 0 at (-O, -O)): outer corner C, A on the outgoing side, B on the incoming side,
    # the finger's base E1 (outgoing side of the hole), tip T, base E2 (incoming side)
    C_t, C_d, A_b, B_b, E1_t, T_t, E2_t, E1_b, T_b, E2_b = ([] for _ in range(10))
    for k in range(4):
        C_t.append(V(rot((-O, -O), k), zt))
        C_d.append(V(rot((-O, -O), k), zd))
        A_b.append(V(rot((-O + f, -O), k), zb))
        B_b.append(V(rot((-O, -O + f), k), zb))
        for lst_t, lst_b, p in ((E1_t, E1_b, (-I + e, -I)), (T_t, T_b, (-I + t, -I + t)), (E2_t, E2_b, (-I, -I + e))):
            lst_t.append(V(rot(p, k), zt))
            lst_b.append(V(rot(p, k), zb))
    for k in range(4):
        n = (k + 1) % 4
        # top: the corner's kite (corner, finger) and the bar to the next corner
        bm.faces.new((C_t[k], E1_t[k], T_t[k], E2_t[k]))
        bm.faces.new((C_t[k], C_t[n], E2_t[n], E1_t[k]))
        # underside: the foot's sloped face, the flat underside round the finger, the bar's underside
        bm.faces.new((C_d[k], B_b[k], A_b[k]))
        bm.faces.new((A_b[k], B_b[k], E2_b[k], T_b[k], E1_b[k]))
        bm.faces.new((A_b[k], E1_b[k], E2_b[n], B_b[n]))
        # outer wall of side k: down the corner's edge to the foot, along the bar's underside, down again
        bm.faces.new((C_t[k], C_d[k], A_b[k]))
        bm.faces.new((C_t[k], A_b[k], B_b[n], C_t[n]))
        bm.faces.new((C_t[n], B_b[n], C_d[n]))
        # inner walls: round the finger and along the hole's edge to the next finger
        for (at, ab), (bt, bb) in (((E1_t[k], E1_b[k]), (T_t[k], T_b[k])), ((T_t[k], T_b[k]), (E2_t[k], E2_b[k])),
                                    ((E1_t[k], E1_b[k]), (E2_t[n], E2_b[n]))):
            bm.faces.new((at, ab, bb, bt))
    bmesh.ops.triangulate(bm, faces=[fc for fc in bm.faces if len(fc.verts) > 3], quad_method='BEAUTY',
                          ngon_method='BEAUTY')
    finish_normals(bm)
    set_slot(bm, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.IRON_V, u0=0.02 + 0.2 * (0 if cx < 0 else 1) + 0.4 * (0 if cy < 0 else 1),
            u1=0.98)
    return obj_from(bm, 'grate')


def grate_flat(cx, cy):
    """LOD1: the frame lying on the deck, no fingers or feet (from 10 m the lift does not show)."""
    O, I = L.G_O, L.G_O - L.G_BAR
    bm = bmesh.new()
    vt = {}

    def V(p, top):
        key = (p, top)
        if key not in vt:
            vt[key] = bm.verts.new((cx + p[0], cy + p[1], Z_DECK + (L.G_TOP if top else 0.0)))
        return vt[key]
    for k in range(4):
        Oa, Ob, Ia, Ib = rot((-O, -O), k), rot((O, -O), k), rot((-I, -I), k), rot((I, -I), k)
        bm.faces.new([V(p, True) for p in (Oa, Ob, Ib, Ia)])
        bm.faces.new([V(p, False) for p in (Ia, Ib, Ob, Oa)])
        bm.faces.new((V(Oa, False), V(Ob, False), V(Ob, True), V(Oa, True)))
        bm.faces.new((V(Ib, False), V(Ia, False), V(Ia, True), V(Ib, True)))
    finish_normals(bm)
    set_slot(bm, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.IRON_V)
    return obj_from(bm, 'grate')


def grate_slab(side):
    """LOD2: one iron slab over each pair of burners."""
    xs = [b[0] for b in L.BURNERS if (b[0] > 0) == (side > 0)]
    ys = [b[1] for b in L.BURNERS]
    bm = box_bm(xs[0] - L.G_O, min(ys) - L.G_O, Z_DECK, xs[0] + L.G_O, max(ys) + L.G_O, Z_DECK + L.G_TOP, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.IRON_V)
    return obj_from(bm, 'grate')


def burner(cx, cy):
    """Cast burner on the deck: the head's ported side, the cap's chamfer and top (both seen from above in
    the burner cell: the silver port ring round the black cap)."""
    bm = bmesh.new()
    walls, bottom, top = lathe_z(bm, cx, cy, Z_DECK, L.BURNER, 6, 0.0)
    finish_normals(bm)
    set_slot(bm, 'metal')
    uv_band(bm, walls[0] + [bottom], 'metal', L.BURNER_V, u0=L.BURNER_SIDE_U[0], u1=L.BURNER_SIDE_U[1])
    uv_plane(bm, walls[1] + [top], 'metal', 2, (cx, cy), L.BURNER_C)
    return obj_from(bm, 'burner')


# ---- builds
def build():
    parts = [body(), backguard(), panel()]
    parts += [knob(kx) for kx in L.KNOB_X]
    parts.append(front(L.DOOR, 'door', L.DOOR_UV0))
    parts.append(window())
    parts.append(handle())
    parts.append(front(L.DRAWER, 'drawer', L.DRAWER_UV0))
    parts.append(pull())
    parts += [grate(bx, by) for bx, by in L.BURNERS]
    parts += [burner(bx, by) for bx, by in L.BURNERS]
    return parts


def build_lod1():
    """10 to 20 m: square nose and fronts, box knobs and handle, the glass on a plain plate, grates lying
    flat without fingers or feet, no burners (from eye height at 10 m the grates hide them)."""
    parts = [body(fine=False), backguard(), panel()]
    parts += [knob(kx, fine=False) for kx in L.KNOB_X]
    parts.append(front(L.DOOR, 'door', L.DOOR_UV0, rolled=False))
    parts.append(window(fine=False))
    parts.append(handle(simple=True))
    parts.append(front(L.DRAWER, 'drawer', L.DRAWER_UV0, rolled=False))
    parts.append(pull())
    parts += [grate_flat(bx, by) for bx, by in L.BURNERS]
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Body, backguard, panel, door with its window and handle, drawer,
    one iron slab per side."""
    parts = [body(fine=False), backguard(), panel()]
    parts.append(front(L.DOOR, 'door', L.DOOR_UV0, rolled=False))
    parts.append(window(fine=False))
    parts.append(handle(simple=True))
    parts.append(front(L.DRAWER, 'drawer', L.DRAWER_UV0, rolled=False))
    parts += [grate_slab(-1), grate_slab(1)]
    return parts


# ---- QC (as furn_counter_a.py)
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

    def rearmost(vs):
        y = max(v.y for v in vs)
        return [v for v in vs if v.y > y - 1e-5]
    return {
        'backguard_on_deck': worst('backguard', lowest, ['body']),
        'grate_feet_on_deck': worst('grate', lowest, ['body']),
        'burners_on_deck': worst('burner', lowest, ['body']),
        'panel_back_on_frame': worst('panel', rearmost, ['body']),
        'panel_top_under_nose': worst('panel', highest, ['body']),
        'knob_backs_on_panel': worst('knob', rearmost, ['panel']),
        'door_back_on_frame': worst('door', rearmost, ['body']),
        'drawer_back_on_frame': worst('drawer', rearmost, ['body']),
        'window_on_door': worst('window', rearmost, ['door']),
        'handle_feet_on_door': worst('handle', rearmost, ['door']),
        'pull_on_drawer': worst('pull', rearmost, ['drawer']),
    }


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
    stove, report = finish_lod(parts, NAME, with_joints=True)
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', **report}
    # colliders (R3: none bigger than what you see): the kick, the oven up to the door's top (front at
    # the door's face), the top band from the door to the deck (front at the nose), the two grate pairs,
    # the backguard in two steps under its slope, the door handle and the drawer pull. The knobs (32 mm
    # past the panel, 2 mm past the door's face) stay open: a box across them would be mostly air.
    gx = [b[0] for b in L.BURNERS]
    gy = [b[1] for b in L.BURNERS]
    G, D = L.G_O, L.DOOR
    hh, hz, ho, ht = L.HANDLE
    ph, pz, pd, pt = L.PULL
    boxes = {
        'kick': (Vector((-HW, L.Y_KICK, 0.0)), Vector((HW, Y_BACK, L.Z_KICK))),
        'oven': (Vector((-HW, Y_FACE, L.Z_KICK)), Vector((HW, Y_BACK, D[2]))),
        'top': (Vector((-HW, Y_NOSE, D[2])), Vector((HW, Y_BACK, Z_DECK))),
        'grates_l': (Vector((min(gx) - G, min(gy) - G, Z_DECK)), Vector((min(gx) + G, max(gy) + G, Z_DECK + L.G_TOP))),
        'grates_r': (Vector((max(gx) - G, min(gy) - G, Z_DECK)), Vector((max(gx) + G, max(gy) + G, Z_DECK + L.G_TOP))),
        'guard_low': (Vector((-GUARD_HW, L.GUARD[6][0], Z_DECK)), Vector((GUARD_HW, Y_BACK, L.GUARD[5][1]))),
        'guard_high': (Vector((-GUARD_HW, 0.28, L.GUARD[5][1])), Vector((GUARD_HW, Y_BACK, L.GUARD[1][1]))),
        'handle': (Vector((-hh - ht, Y_FACE - ho - ht, hz - ht)), Vector((hh + ht, Y_FACE, hz + ht))),
        'pull': (Vector((-ph, Y_FACE - pd, pz - pt)), Vector((ph, Y_FACE, pz + pt))),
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
