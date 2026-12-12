"""furn_stove_a: the walk-up kitchen's freestanding 30-inch gas range, round 1 (textured first pass, R6).

Reference: a builder-grade 1970s-80s 30-inch freestanding gas range as a Port Carver landlord bought it
and left it (Magic Chef / Tappan class, no brand shown): 0.76 m wide, 0.66 m deep over the door, cooktop
at 0.91 m to line up with the counter, a 0.21 m backguard with a sloped clock panel. White porcelain
enamel gone ivory, chipped to black steel at the edges, grease round the burners. Four burners under
square cast-iron grates with four fingers each, chrome drip pans (painted on the top), a cast burner
cap in each. Front-mounted controls: a brushed steel manifold panel tucked under the cooktop's rolled
nose with four burner knobs and the oven knob in the middle. A lift-down oven door with a smoked glass
window and a chrome bar handle on standoffs, a broiler drawer under it with a short bar pull, a black
recessed kick plate.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_stove_a_tex.py
first:
    python assets/blender/furniture/furn_stove_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_stove_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_stove_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_stove_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 0.76 x 0.66 m footprint (body back to the
door's face; the handle, drawer pull and knobs stand past it), metres. Material slots: 0 'enamel', 1
'metal'; every LOD carries both in that order. Neither is named 'fabric': a landlord appliance takes no
household tint. Every surface is UV'd at 128 px/m or less (measured again below).
Lining up with furn_counter_a (both backs on the wall): the body's front frame stands 0.62 m off the
wall, on the counter's worktop nose; the cooktop's nose 0.635 m, the door's face 0.66 m. Deck 0.91 m.
Joints (L-035): every part sits on or into what holds it, measured in joints_mm: the cooktop's underside
on the body, the backguard on the cooktop, grates and burner caps on the cooktop, the manifold panel's
back on the frame and its top under the cooktop's nose, door and drawer backs on the frame, the window
on the door, handle and pull feet on their fronts, knob backs on the panel. Material slots are set again
after every bevel. Mesh quality: each LOD goes through assets/blender/topology.py clean() (L-033).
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

NAME = 'furn_stove_a'
TEX = json.load(open(os.path.join(HERE, 'furn_stove_a_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025

# ---- measurements (m). x = width, y = depth (front at -y), z = up
HW = 0.38                     # body half width (0.76 m)
TOP_HW = 0.385                # cooktop and backguard: a 5 mm lip past the sides
Y_BACK = 0.33                 # body back (on the wall)
Y_FRAME = -0.29               # body front frame: 0.62 m off the wall, the counter's nose line
Y_FACE = -0.33                # door and drawer faces (40 mm thick)
Y_NOSE = -0.305               # cooktop's rolled nose
Y_KICK, Z_KICK = -0.25, 0.07  # recessed kick plate
Z_BODY, Z_DECK = 0.885, 0.91  # body top = cooktop underside, cooktop deck
# backguard (y, z) profile: upright back, flat top, sloped clock panel, a short upright foot
GUARD = [(Y_BACK, Z_DECK), (Y_BACK, 1.12), (0.305, 1.12), (0.255, 0.985), (0.255, Z_DECK)]
# manifold panel under the nose
PANEL = (-HW, Y_NOSE + 0.005, 0.78, HW, Y_FRAME, Z_BODY)   # x0, y0 (front), z0, x1, y1 (back), z1
# fronts: (x half, z0, z1)
DOOR = (0.365, 0.265, 0.765)
DRAWER = (0.365, 0.085, 0.245)
ROLL = 0.006
WINDOW = (0.26, 0.44, 0.68, 0.004)   # half width, z0, z1, proud of the door
HANDLE = (0.30, 0.725, 0.045, 0.008)  # half span, z, standoff, half section
PULL = (0.10, 0.205, 0.022, 0.006)
KNOB_Z = (PANEL[2] + PANEL[5]) / 2
KNOB = (0.022, 0.019, 0.028)          # base radius, face radius, length
# burners and grates (TEX layout: the drip pans are painted where these sit)
BURNERS = [tuple(b) for b in TEX['burners']]
KNOB_X = TEX['knob_x']
G_HALF, G_BAR, G_H = 0.12, 0.018, 0.022     # grate half size, bar width, height
PRONG_W, PRONG_L = 0.008, 0.05              # finger half width, length from the inner edge
CAP = (0.036, 0.031, 0.016)                 # burner cap base radius, top radius, height
SHADE_KICK = 0.42
SHADE_FRAME = 0.84

SLOTS = ['enamel', 'metal']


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
    (lower density, never higher). No band: the enamel tile (u 0..1 m of its sheet) wraps in v; offset
    is kept so the island stays inside the tile's metre in u."""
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
        long_side = (b1 - b0) if swap else (a1 - a0)
        if band is None:
            k, v_lo = 1.0, 0.0
            off = offset % max(1e-6, 0.995 - long_side) if long_side < 0.99 else 0.0
        else:
            short = (a1 - a0) if swap else (b1 - b0)
            k = min(1.0, (band[1] - band[0] - 0.02) / max(short, 1e-6))
            v_lo = band[0] + 0.01
            off = offset
        for f in fs:
            for l in f.loops:
                a, b = planar(l.vert.co, axis)
                u, v = (b - b0 + off, (a - a0) * k + v_lo) if swap else (a - a0 + off, (b - b0) * k + v_lo)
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


def set_slot(bm, slot):
    """Every face to one slot. Called again after every bevel: bevel faces come out in slot 0 (L-035)."""
    for f in bm.faces:
        f.material_index = SLOTS.index(slot) if isinstance(slot, str) else slot


def box_bm(x0, y0, z0, x1, y1, z1, slot):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    set_slot(bm, slot)
    return bm


def sweep_x(bm, profile, x0, x1):
    """Profile (y, z) swept along x from x0 to x1, capped at both ends. Returns the two rings."""
    rings = [[bm.verts.new((x, y, z)) for (y, z) in profile] for x in (x0, x1)]
    n = len(profile)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[1])))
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
        k = 1.0 / max(0.3, side.dot(seg))
        rings.append([bm.verts.new(p + side * (sa * hw * k) + up * (sb * hh))
                      for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return rings


def roll_front(bm, y_front):
    """Rolled edge round a front's face (its four edges at y_front), one segment; slots set again."""
    edges = [e for e in bm.edges if all(abs(v.co.y - y_front) < 1e-5 for v in e.verts)]
    bmesh.ops.bevel(bm, geom=edges, offset=ROLL, offset_type='OFFSET', segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)


# ---- body: one closed shell with the recessed kick
def body():
    prof = [(Y_BACK, 0.0), (Y_KICK, 0.0), (Y_KICK, Z_KICK), (Y_FRAME, Z_KICK), (Y_FRAME, Z_BODY), (Y_BACK, Z_BODY)]
    bm = bmesh.new()
    sweep_x(bm, prof, -HW, HW)
    set_slot(bm, 'enamel')
    bm.normal_update()
    uv_box(bm, 'enamel', offset=0.12)

    def shade(f):
        c = f.calc_center_median()
        if c.z < Z_KICK - 1e-4 and (f.normal.y < -0.5 or f.normal.z < -0.5):
            return SHADE_KICK
        if abs(c.z - Z_KICK) < 1e-4 and f.normal.z < -0.5:
            return SHADE_KICK
        if f.normal.y < -0.9 and abs(c.y - Y_FRAME) < 1e-4:
            return SHADE_FRAME
        return 1.0
    return obj_from(bm, 'body', shade=shade)


# ---- cooktop: rolled nose, the top face on the sheet's one-off half
def cooktop(fine=True):
    if fine:
        prof = [(Y_BACK, Z_BODY), (Y_BACK, Z_DECK), (Y_NOSE + 0.013, Z_DECK), (Y_NOSE + 0.002, Z_DECK - 0.006),
                (Y_NOSE, Z_DECK - 0.016), (Y_NOSE + 0.005, Z_BODY)]
    else:
        prof = [(Y_BACK, Z_BODY), (Y_BACK, Z_DECK), (Y_NOSE, Z_DECK), (Y_NOSE, Z_BODY)]
    bm = bmesh.new()
    sweep_x(bm, prof, -TOP_HW, TOP_HW)
    set_slot(bm, 'enamel')
    bm.normal_update()
    top = [f for f in bm.faces if f.normal.z > 0.99 and abs(f.calc_center_median().z - Z_DECK) < 1e-5]
    uv_box(bm, 'enamel', offset=0.31, faces=[f for f in bm.faces if f not in top])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('enamel')
    u0, v0 = TEX['enamel']['cook_uv0']
    x0, y0 = TEX['enamel']['cook_xy0']
    for f in top:
        for l in f.loops:
            l[uvl].uv = ((u0 + l.vert.co.x - x0) / tw, (v0 + l.vert.co.y - y0) / th)
    return obj_from(bm, 'cooktop')


def backguard():
    bm = bmesh.new()
    sweep_x(bm, GUARD, -HW, HW)
    set_slot(bm, 'enamel')
    bm.normal_update()
    front = [f for f in bm.faces if f.normal.y < -0.3]
    uv_box(bm, 'enamel', offset=0.5, faces=[f for f in bm.faces if f not in front])
    # the front by arc length up from the cooktop: the foot, then the slope
    arc = {GUARD[4]: 0.0}
    arc[GUARD[3]] = (Vector(GUARD[3]) - Vector(GUARD[4])).length
    arc[GUARD[2]] = arc[GUARD[3]] + (Vector(GUARD[2]) - Vector(GUARD[3])).length
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('enamel')
    u0 = TEX['enamel']['cook_uv0'][0]
    gv0 = TEX['enamel']['guard_v0']
    for f in front:
        for l in f.loops:
            key = (round(l.vert.co.y, 4), round(l.vert.co.z, 4))
            s = next(v for k, v in arc.items() if abs(k[0] - key[0]) < 1e-4 and abs(k[1] - key[1]) < 1e-4)
            l[uvl].uv = ((u0 + l.vert.co.x + TOP_HW) / tw, (gv0 + s) / th)
    return obj_from(bm, 'backguard')


def panel():
    x0, y0, z0, x1, y1, z1 = PANEL
    bm = box_bm(x0, y0, z0, x1, y1, z1, 'metal')
    bm.normal_update()
    front = [f for f in bm.faces if f.normal.y < -0.9]
    band = TEX['metal']['panel_v']
    uv_box(bm, 'metal', band, faces=[f for f in bm.faces if f not in front])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('metal')
    pu = TEX['metal']['panel_u0']
    for f in front:
        for l in f.loops:
            l[uvl].uv = ((pu + l.vert.co.x - x0) / tw, (band[0] + 0.01 + l.vert.co.z - z0) / th)
    return obj_from(bm, 'panel')


def knob(kx, fine=True):
    """Black Bakelite knob, its back seated on the panel's face, a pointer on its face."""
    r0, r1, ln = KNOB
    yb = PANEL[1]
    bm = bmesh.new()
    if fine:
        n = 6
        ring = lambda r, y: [bm.verts.new((kx + r * math.cos(math.pi / 2 + 2 * math.pi * i / n), y,
                                           KNOB_Z + r * math.sin(math.pi / 2 + 2 * math.pi * i / n)))
                             for i in range(n)]
        back, face = ring(r0, yb), ring(r1, yb - ln)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((back[i], back[j], face[j], face[i]))
        bm.faces.new(back)
        bm.faces.new(list(reversed(face)))
    else:
        bm = box_bm(kx - r1, yb - ln, KNOB_Z - r1, kx + r1, yb, KNOB_Z + r1, 'metal')
    set_slot(bm, 'metal')
    bm.normal_update()
    front = [f for f in bm.faces if f.normal.y < -0.99]
    band = TEX['metal']['knob_v']
    uv_box(bm, 'metal', band, offset=0.08 + 0.06 * KNOB_X.index(kx), faces=[f for f in bm.faces if f not in front])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('metal')
    mu, mv = TEX['metal']['knob_mark_u'], (band[0] + band[1]) / 2
    for f in front:
        for l in f.loops:
            l[uvl].uv = ((mu + l.vert.co.x - kx + 0.004) / tw, (mv + l.vert.co.z - KNOB_Z - 0.004) / th)
    return obj_from(bm, 'knob')


def front(half, z0, z1, name, rolled=True, offset=0.0):
    bm = box_bm(-half, Y_FACE, z0, half, Y_FRAME, z1, 'enamel')
    if rolled:
        roll_front(bm, Y_FACE)
        set_slot(bm, 'enamel')   # L-035: bevel faces come out in slot 0; set it explicitly every time
    bm.normal_update()
    uv_box(bm, 'enamel', offset=offset)
    return obj_from(bm, name)


def window():
    hw, z0, z1, proud = WINDOW
    bm = box_bm(-hw, Y_FACE - proud, z0, hw, Y_FACE, z1, 'metal')
    bm.normal_update()
    front_f = [f for f in bm.faces if f.normal.y < -0.9]
    uv_box(bm, 'metal', TEX['metal']['chrome_v'], faces=[f for f in bm.faces if f not in front_f])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('metal')
    g0, g1 = TEX['metal']['glass_v']
    # the painted glass sits in rows 17..46 of the sheet (bezel included): v 0.6328..0.8672
    vb, vt = (128 - 47) / 128, (128 - 17) / 128
    for f in front_f:
        for l in f.loops:
            l[uvl].uv = ((0.0017 + l.vert.co.x + hw) / tw, (vb + (l.vert.co.z - z0) * (vt - vb) / (z1 - z0)) / th)
    return obj_from(bm, 'window')


def bar(spec, z_front_face, name, simple=False):
    """Chrome bar on two standoffs, its feet seated on a front's face (y = Y_FACE)."""
    half, z, out, t = spec
    yf = Y_FACE
    if simple:
        bm = box_bm(-half - t, yf - out - t, z - t, half + t, yf, z + t, 'metal')
    else:
        bm = bmesh.new()
        pts = [Vector((-half, yf, z)), Vector((-half, yf - out, z)), Vector((half, yf - out, z)), Vector((half, yf, z))]
        sweep_path(bm, pts, (0, 0, 1), t, t)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.05)
    return obj_from(bm, name)


# ---- grates and burners
def rot(p, k):
    x, y = p
    for _ in range(k):
        x, y = -y, x
    return x, y


def grate(cx, cy, prongs=True):
    """Square cast-iron grate as one closed solid: a frame of G_BAR bars with a finger pointing in from
    the middle of each side, its whole underside lying on the cooktop (z = Z_DECK)."""
    O, I = G_HALF, G_HALF - G_BAR
    bm = bmesh.new()
    cache = {}

    def V(p, top):
        key = (round(p[0], 5), round(p[1], 5), top)
        if key not in cache:
            cache[key] = bm.verts.new((cx + p[0], cy + p[1], Z_DECK + (G_H if top else 0.0)))
        return cache[key]
    for k in range(4):
        Oa, Ob = rot((-O, -O), k), rot((O, -O), k)
        Ia, Ib = rot((-I, -I), k), rot((I, -I), k)
        inner = [Ib]
        if prongs:
            pb1, pb2 = rot((-PRONG_W, -I), k), rot((PRONG_W, -I), k)
            pt1, pt2 = rot((-PRONG_W, -I + PRONG_L), k), rot((PRONG_W, -I + PRONG_L), k)
            for top in (True, False):
                fs = [(Oa, pb1, Ia), (Oa, Ob, pb2, pb1), (Ob, Ib, pb2), (pb1, pb2, pt2, pt1)]
                for q in fs:
                    vs = [V(p, top) for p in q]
                    bm.faces.new(vs if top else list(reversed(vs)))
            inner += [pb2, pt2, pt1, pb1]
        else:
            for top in (True, False):
                vs = [V(p, top) for p in (Oa, Ob, Ib, Ia)]
                bm.faces.new(vs if top else list(reversed(vs)))
        inner.append(Ia)
        bm.faces.new((V(Oa, False), V(Ob, False), V(Ob, True), V(Oa, True)))
        for p, q in zip(inner, inner[1:]):
            bm.faces.new((V(p, False), V(q, False), V(q, True), V(p, True)))
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['iron_v'], offset=0.3 + cx)
    return obj_from(bm, 'grate')


def grate_slab(side):
    """LOD2: one iron slab over each pair of burners."""
    xs = [b[0] for b in BURNERS if (b[0] > 0) == (side > 0)]
    ys = [b[1] for b in BURNERS]
    bm = box_bm(xs[0] - G_HALF, min(ys) - G_HALF, Z_DECK, xs[0] + G_HALF, max(ys) + G_HALF, Z_DECK + G_H, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['iron_v'])
    return obj_from(bm, 'grate')


def burner_cap(cx, cy):
    r0, r1, h = CAP
    bm = bmesh.new()
    n = 6
    ring = lambda r, z: [bm.verts.new((cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n), z))
                         for i in range(n)]
    lo, hi = ring(r0, Z_DECK), ring(r1, Z_DECK + h)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['iron_v'], offset=0.6)
    return obj_from(bm, 'burner_cap')


# ---- builds
def build():
    parts = [body(), cooktop(), backguard(), panel()]
    parts += [knob(kx) for kx in KNOB_X]
    parts.append(front(DOOR[0], DOOR[1], DOOR[2], 'door', offset=0.05))
    parts.append(window())
    parts.append(bar(HANDLE, Y_FACE, 'handle'))
    parts.append(front(DRAWER[0], DRAWER[1], DRAWER[2], 'drawer', offset=0.2))
    parts.append(bar(PULL, Y_FACE, 'pull'))
    parts += [grate(bx, by) for bx, by in BURNERS]
    parts += [burner_cap(bx, by) for bx, by in BURNERS]
    return parts


def build_lod1():
    """10 to 20 m: square fronts, box knobs and bars, grates without fingers, no burner caps (from eye
    height at 10 m the grates hide them), a square cooktop edge."""
    parts = [body(), cooktop(fine=False), backguard(), panel()]
    parts += [knob(kx, fine=False) for kx in KNOB_X]
    parts.append(front(DOOR[0], DOOR[1], DOOR[2], 'door', rolled=False, offset=0.05))
    parts.append(window())
    parts.append(bar(HANDLE, Y_FACE, 'handle', simple=True))
    parts.append(front(DRAWER[0], DRAWER[1], DRAWER[2], 'drawer', rolled=False, offset=0.2))
    parts.append(bar(PULL, Y_FACE, 'pull', simple=True))
    parts += [grate(bx, by, prongs=False) for bx, by in BURNERS]
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Body, cooktop, backguard, panel, door with its window and
    handle, drawer, one iron slab per side."""
    parts = [body(), cooktop(fine=False), backguard(), panel()]
    parts.append(front(DOOR[0], DOOR[1], DOOR[2], 'door', rolled=False, offset=0.05))
    parts.append(window())
    parts.append(bar(HANDLE, Y_FACE, 'handle', simple=True))
    parts.append(front(DRAWER[0], DRAWER[1], DRAWER[2], 'drawer', rolled=False, offset=0.2))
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
        # the underside over the body (not the 5 mm side lips or the nose over the panel, which stand
        # free by design)
        'cooktop_underside_on_body': worst('cooktop', lambda vs: [v for v in lowest(vs) if abs(v.x) <= HW + 1e-4
                                                                   and v.y >= Y_FRAME - 1e-4], ['body']),
        'backguard_on_cooktop': worst('backguard', lowest, ['cooktop']),
        'grates_on_cooktop': worst('grate', lowest, ['cooktop']),
        'burner_caps_on_cooktop': worst('burner_cap', lowest, ['cooktop']),
        'panel_back_on_frame': worst('panel', rearmost, ['body']),
        'panel_top_under_cooktop': worst('panel', highest, ['cooktop']),
        'knob_backs_on_panel': worst('knob', rearmost, ['panel']),
        'door_back_on_frame': worst('door', rearmost, ['body']),
        'drawer_back_on_frame': worst('drawer', rearmost, ['body']),
        'window_on_door': worst('window', rearmost, ['door']),
        'handle_feet_on_door': worst('handle', rearmost, ['door']),
        'pull_feet_on_drawer': worst('pull', rearmost, ['drawer']),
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
    # the door's face), the top band from the door to the deck (front at the cooktop's nose), the two
    # grate pairs, the backguard in two steps under its slope, the door handle and the drawer pull.
    # The knobs (23 mm past the panel) stay open: a box across them would be mostly air.
    gx = [b[0] for b in BURNERS]
    gy = [b[1] for b in BURNERS]
    boxes = {
        'kick': (Vector((-HW, Y_KICK, 0.0)), Vector((HW, Y_BACK, Z_KICK))),
        'oven': (Vector((-HW, Y_FACE, Z_KICK)), Vector((HW, Y_BACK, DOOR[2]))),
        'top': (Vector((-TOP_HW, Y_NOSE, DOOR[2])), Vector((TOP_HW, Y_BACK, Z_DECK))),
        'grates_l': (Vector((min(gx) - G_HALF, min(gy) - G_HALF, Z_DECK)), Vector((min(gx) + G_HALF, max(gy) + G_HALF, Z_DECK + G_H))),
        'grates_r': (Vector((max(gx) - G_HALF, min(gy) - G_HALF, Z_DECK)), Vector((max(gx) + G_HALF, max(gy) + G_HALF, Z_DECK + G_H))),
        'guard_low': (Vector((-HW, GUARD[4][0], Z_DECK)), Vector((HW, Y_BACK, GUARD[3][1]))),
        'guard_high': (Vector((-HW, 0.28, GUARD[3][1])), Vector((HW, Y_BACK, GUARD[1][1]))),
        'handle': (Vector((-HANDLE[0] - HANDLE[3], Y_FACE - HANDLE[2] - HANDLE[3], HANDLE[1] - HANDLE[3])),
                   Vector((HANDLE[0] + HANDLE[3], Y_FACE, HANDLE[1] + HANDLE[3]))),
        'pull': (Vector((-PULL[0] - PULL[3], Y_FACE - PULL[2] - PULL[3], PULL[1] - PULL[3])),
                 Vector((PULL[0] + PULL[3], Y_FACE, PULL[1] + PULL[3]))),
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
