"""furn_fridge_a: the walk-up kitchen's top-freezer refrigerator, round 1 (textured first pass, R6).

Reference: a cheap 1980s-90s 18 cu ft top-freezer as a Port Carver landlord bought it and left it
(Hotpoint / Kenmore class, no brand shown): 0.76 m (30 in) wide, 1.68 m (66 in) tall, 0.72 m deep from
the wall to the door faces. Almond baked enamel, untinted. Parts, listed from the reference before the
block-out (L-008, L-018): a plain cabinet with a recessed toe space, a freezer door over a fresh-food door
with a 15 mm split between them, each door seated on a dark vinyl gasket that lies on the cabinet front
(the gasket line all round, no daylight), slightly rolled door edges, long vertical chrome handles on
standoffs on the latch side (left), a hinge cover on the top right and a centre hinge in the split, a
black plastic kick grille with louvres in the toe space. A takeout menu and magnets are painted on the
fresh-food door (flat, R4).

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_fridge_a_tex.py
first:
    python assets/blender/furniture/furn_fridge_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_fridge_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_fridge_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_fridge_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y, Godot -Z)
goes against the wall, lowest point at z = 0, centred on the 0.76 x 0.72 m footprint (cabinet back to
the door faces; the handles stand 49 mm past them), metres. Material slots: 0 'enamel', 1 'metal'; every
LOD carries both in that order. Neither is named 'fabric': a landlord appliance takes no household tint.
Every surface is UV'd at 128 px/m or less (measured again below).
Lining up with furn_counter_a and furn_stove_a (all backs on the wall): the counter's worktop nose is
0.62 m off the wall, the stove's door face 0.66 m; the fridge's cabinet front is 0.675 m and its door
faces 0.72 m, so the doors stand 10 cm past the worktop nose and 6 cm past the stove's door.
Joints (L-035): every part sits on or into what holds it, measured in joints_mm: gasket backs on the
cabinet front, door backs on the gaskets, handle feet on the door faces, the grille's back on the toe
space and its top under the cabinet, louvres on the grille, the centre hinge on the cabinet and between
the doors, the top hinge on the cabinet top and the freezer door. Material slots are set again after
every bevel. Mesh quality: each LOD goes through assets/blender/topology.py clean() (L-033).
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

NAME = 'furn_fridge_a'
TEX = json.load(open(os.path.join(HERE, 'furn_fridge_a_tex.json')))
PX_M = TEX['px_per_m']
CONTACT = 0.0025

# ---- measurements (m). x = width, y = depth (front at -y), z = up
HW = 0.38                       # cabinet and door half width (0.76 m): doors share the cabinet's sides (L-004)
Y_BACK = 0.36                   # cabinet back (on the wall)
Y_CAB = -0.315                  # cabinet front: 0.675 m off the wall
Y_DOOR = -0.325                 # door backs = gasket fronts (10 mm gasket)
Y_FACE = -0.36                  # door faces: 0.72 m off the wall
Y_KICK, Z_KICK = -0.27, 0.10    # toe space: 45 mm deep, 0.10 m high
Z_TOP = 1.675                   # cabinet top and freezer door top (the top hinge adds 7 mm)
FRESH = (0.105, 1.20)           # fresh-food door z range
FREEZER = (1.215, Z_TOP)        # freezer door z range: a 15 mm split
GASKET_IN = 0.008               # gasket inset from the door's edges
ROLL, ROLL_SEG = 0.008, 2       # rolled door edges
HANDLE_X = TEX['handle_x']
HANDLES = {'handle_fresh': (0.86, 1.17), 'handle_freezer': (1.24, 1.47)}
H_OUT, H_DEEP, H_WIDE = 0.04, 0.009, 0.008   # standoff (foot to grip centre), grip half depth, half width
GRILLE = (0.37, Y_KICK, 0.012, -0.295, Z_KICK)  # half width, back y, z0, front y, z1
SLATS = [0.032, 0.056, 0.080]   # louvre centres (z), 12 mm tall, 10 mm proud of the grille
SLAT_HW, SLAT_H, SLAT_OUT = 0.355, 0.006, 0.010
HINGE_MID = (0.32, HW, Y_CAB, Y_FACE + ROLL, FRESH[1], FREEZER[0])   # x0, x1, y back, y front, z0, z1
HINGE_TOP = (0.29, 0.375, -0.265, Y_FACE + 0.012, Z_TOP, Z_TOP + 0.007)
SHADE_KICK = 0.42
SHADE_FRONT = 0.62              # cabinet front: shows only in the split and the strip over the toe space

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


def roll_edges(bm, y_front):
    """Rolled edge round a door's face (its four edges at y_front), two segments; slots set again by
    the caller (L-035: bevel faces come out in slot 0)."""
    edges = [e for e in bm.edges if all(abs(v.co.y - y_front) < 1e-5 for v in e.verts)]
    bmesh.ops.bevel(bm, geom=edges, offset=ROLL, offset_type='OFFSET', segments=ROLL_SEG, profile=0.5,
                    affect='EDGES', clamp_overlap=True)


# ---- cabinet: one closed shell with the recessed toe space
def body():
    prof = [(Y_BACK, 0.0), (Y_KICK, 0.0), (Y_KICK, Z_KICK), (Y_CAB, Z_KICK), (Y_CAB, Z_TOP), (Y_BACK, Z_TOP)]
    bm = bmesh.new()
    sweep_x(bm, prof, -HW, HW)
    set_slot(bm, 'enamel')
    bm.normal_update()
    uv_box(bm, 'enamel', offset=0.1)

    def shade(f):
        c = f.calc_center_median()
        if c.z < Z_KICK - 1e-4 and f.normal.y < -0.5:
            return SHADE_KICK
        if abs(c.z - Z_KICK) < 1e-4 and f.normal.z < -0.5:
            return SHADE_KICK
        if f.normal.y < -0.9 and abs(c.y - Y_CAB) < 1e-4:
            return SHADE_FRONT
        return 1.0
    return obj_from(bm, 'body', shade=shade)


def gasket(z0, z1):
    """Dark vinyl gasket ring as a closed slab: back on the cabinet front, front under the door's back."""
    bm = box_bm(-HW + GASKET_IN, Y_DOOR, z0 + GASKET_IN, HW - GASKET_IN, Y_CAB, z1 - GASKET_IN, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['gasket_v'], offset=0.1)
    return obj_from(bm, 'gasket')


def door(z0, z1, name, rolled=True, y_back=Y_DOOR, offset=0.0):
    bm = box_bm(-HW, Y_FACE, z0, HW, y_back, z1, 'enamel')
    if rolled:
        roll_edges(bm, Y_FACE)
    set_slot(bm, 'enamel')   # L-035: set explicitly after every bevel
    bm.normal_update()
    face = [f for f in bm.faces if f.normal.y < -0.999 and abs(f.calc_center_median().y - Y_FACE) < 1e-5]
    uv_box(bm, 'enamel', offset=offset, faces=[f for f in bm.faces if f not in face])
    uvl = bm.loops.layers.uv.verify()
    tw, th = tex_m('enamel')
    e = TEX['enamel']
    k = (e['front_v'][1] - e['front_v'][0]) / (e['front_z'][1] - e['front_z'][0])
    for f in face:
        for l in f.loops:
            x, z = l.vert.co.x, l.vert.co.z
            l[uvl].uv = ((e['front_u0'] + x - e['front_x0']) / tw, (e['front_v'][0] + (z - e['front_z'][0]) * k) / th)
    return obj_from(bm, name)


def handle(name, simple=False):
    """Chrome bar on two standoffs, vertical, its feet seated on the door's face."""
    z0, z1 = HANDLES[name]
    x = HANDLE_X
    if simple:
        bm = box_bm(x - H_WIDE, Y_FACE - H_OUT - H_DEEP, z0 - H_DEEP, x + H_WIDE, Y_FACE, z1 + H_DEEP, 'metal')
    else:
        bm = bmesh.new()
        pts = [Vector((x, Y_FACE, z0)), Vector((x, Y_FACE - H_OUT, z0)), Vector((x, Y_FACE - H_OUT, z1)),
               Vector((x, Y_FACE, z1))]
        sweep_path(bm, pts, (1, 0, 0), H_DEEP, H_WIDE)
    set_slot(bm, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['chrome_v'], offset=0.05 if 'fresh' in name else 0.45)
    return obj_from(bm, name)


def grille():
    hw, yb, z0, yf, z1 = GRILLE
    bm = box_bm(-hw, yf, z0, hw, yb, z1, 'metal')
    bm.normal_update()
    uv_box(bm, 'metal', TEX['metal']['grille_v'], offset=0.0)
    return obj_from(bm, 'grille')


def slat(zc):
    yf = GRILLE[3]
    bm = box_bm(-SLAT_HW, yf - SLAT_OUT, zc - SLAT_H, SLAT_HW, yf, zc + SLAT_H, 'metal')
    bm.normal_update()
    # the gasket's dark grey, a step lighter than the grille behind, so the louvres read
    uv_box(bm, 'metal', TEX['metal']['gasket_v'], offset=0.2)
    return obj_from(bm, 'slat')


def hinge(spec, name):
    """Hinge cover, painted steel to match (the enamel tile)."""
    if name == 'hinge_mid':
        x0, x1, yb, yf, z0, z1 = spec
        bm = box_bm(x0, yf, z0, x1, yb, z1, 'enamel')
    else:
        x0, x1, yb, yf, z0, z1 = spec
        bm = box_bm(x0, yf, z0, x1, yb, z1, 'enamel')
    bm.normal_update()
    uv_box(bm, 'enamel', offset=0.6)
    return obj_from(bm, name, shade=lambda f: 0.86)


# ---- builds
def build():
    parts = [body()]
    parts += [gasket(*FRESH), gasket(*FREEZER)]
    parts += [door(*FRESH, 'door_fresh', offset=0.1), door(*FREEZER, 'door_freezer', offset=0.4)]
    parts += [handle('handle_fresh'), handle('handle_freezer')]
    parts.append(grille())
    parts += [slat(z) for z in SLATS]
    parts += [hinge(HINGE_MID, 'hinge_mid'), hinge(HINGE_TOP, 'hinge_top')]
    return parts


def build_lod1():
    """10 to 20 m: square door edges, box handles, the grille without louvres (painted slots carry it);
    gaskets and hinges kept, they are the lines that make it read as a fridge."""
    parts = [body()]
    parts += [gasket(*FRESH), gasket(*FREEZER)]
    parts += [door(*FRESH, 'door_fresh', rolled=False, offset=0.1),
              door(*FREEZER, 'door_freezer', rolled=False, offset=0.4)]
    parts += [handle('handle_fresh', simple=True), handle('handle_freezer', simple=True)]
    parts.append(grille())
    parts += [hinge(HINGE_MID, 'hinge_mid'), hinge(HINGE_TOP, 'hinge_top')]
    return parts


def build_lod2():
    """20 m and beyond: the silhouette. Cabinet, two doors seated straight on the cabinet front (no
    gasket), box handles, the grille."""
    parts = [body()]
    parts += [door(*FRESH, 'door_fresh', rolled=False, y_back=Y_CAB, offset=0.1),
              door(*FREEZER, 'door_freezer', rolled=False, y_back=Y_CAB, offset=0.4)]
    parts += [handle('handle_fresh', simple=True), handle('handle_freezer', simple=True)]
    parts.append(grille())
    return parts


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

    def ext(axis, hi):
        def f(vs):
            m = max(v[axis] for v in vs) if hi else min(v[axis] for v in vs)
            return [v for v in vs if abs(v[axis] - m) < 1e-5]
        return f
    rear, front, low, high = ext(1, True), ext(1, False), ext(2, False), ext(2, True)
    doors = ['door_fresh', 'door_freezer']
    return {
        'gasket_backs_on_cabinet': worst('gasket', rear, ['body']),
        'gasket_fronts_under_doors': worst('gasket', front, doors),
        'handle_feet_on_door_fresh': worst('handle_fresh', rear, ['door_fresh']),
        'handle_feet_on_door_freezer': worst('handle_freezer', rear, ['door_freezer']),
        'grille_back_on_toe_space': worst('grille', rear, ['body']),
        'grille_top_under_cabinet': worst('grille', high, ['body']),
        'louvres_on_grille': worst('slat', rear, ['grille']),
        'hinge_mid_on_cabinet': worst('hinge_mid', rear, ['body']),
        # only the corners in front of the door backs: the rear ones stand on the cabinet over the gasket gap
        'hinge_mid_under_freezer': worst('hinge_mid', lambda vs: [v for v in high(vs) if v.y <= Y_DOOR], ['door_freezer']),
        'hinge_mid_on_fresh': worst('hinge_mid', lambda vs: [v for v in low(vs) if v.y <= Y_DOOR], ['door_fresh']),
        'hinge_top_on_cabinet_and_door': worst('hinge_top', low, ['body', 'door_freezer']),
    }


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
    fridge, report = finish_lod(parts, NAME, with_joints=True)
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', **report}
    # colliders (R3: none bigger than what you see): the cabinet over the toe space, the toe space to the
    # grille's face, the doors from their faces to the cabinet front, each handle. The top hinge (7 mm)
    # and the louvres (10 mm past the grille) stay open.
    g = GRILLE
    boxes = {
        'cabinet': (Vector((-HW, Y_CAB, Z_KICK)), Vector((HW, Y_BACK, Z_TOP))),
        'toe': (Vector((-HW, g[3], 0.0)), Vector((HW, Y_BACK, Z_KICK))),
        'doors': (Vector((-HW, Y_FACE, FRESH[0])), Vector((HW, Y_CAB, Z_TOP))),
    }
    for k, (z0, z1) in HANDLES.items():
        boxes[k] = (Vector((HANDLE_X - H_WIDE, Y_FACE - H_OUT - H_DEEP, z0 - H_DEEP)),
                    Vector((HANDLE_X + H_WIDE, Y_FACE, z1 + H_DEEP)))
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
