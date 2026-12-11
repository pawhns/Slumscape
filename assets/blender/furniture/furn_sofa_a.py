"""furn_sofa_a: the walk-up living-room sofa, round 1 block-out.

Reference: an American apartment-size Lawson sofa of the late 1990s, the kind every 2003 furniture
showroom sold on credit: boxy frame, low rolled arms with a set-on arm panel, three loose seat
cushions, three loose back cushions, four short tapered wood legs. Catalogue sizes for the type run
76 to 80 in wide, 31 to 36 in deep, 31 to 35 in high, seat 17 to 18 in; this one is built to the
interior slot it replaces (living_room.tres: 2.0 x 0.8 x 0.8 m), which sits inside that range.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file):
    python assets/blender/furniture/furn_sofa_a.py [-- --glb <path>] [--no-save]
Prints tris and QC counts as JSON, writes furn_sofa_a_report.json next to itself.

Conventions (game/assets/models/README.md, lessons R2): front faces Blender -Y (Godot +Z),
lowest point at z = 0, centred on x/y, metres.
Material slots: 0 'fabric' (neutral light, tinted per household in Godot), 1 'wood' (legs, never tinted).
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = 'furn_sofa_a'

# ---- measurements (m). x = width, y = depth (front at -y), z = up
W, D, H = 2.00, 0.80, 0.80
LEG_H = 0.08                 # short tapered legs
ARM_W = 0.17                 # arm from outer roll to inner face
ARM_IN = W / 2 - ARM_W       # inner face of the arm, x
ARM_TOP = 0.62               # top of the roll
ROLL_R = 0.085
DECK_Z = 0.30                # seat deck (top of the base frame)
SEAT_T = 0.13                # seat cushion thickness -> seat 0.43, middle one sagged to ~0.41
SEAT_FRONT = -D / 2 - 0.01   # cushions overhang the rail by 1 cm, as loose cushions do
BACK_Y0 = 0.24               # back frame front face at deck height
BACK_LEAN = 0.08             # back frame front face leans back this much by the top
SEAT_BACK = 0.09             # seat cushions end where the back cushions start
GAP = 0.006                  # between neighbouring cushions

FABRIC = (0.85, 0.85, 0.85, 1.0)  # neutral light: multiply by the household colour
WOOD = (0.26, 0.17, 0.11, 1.0)


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgba):
    m = bpy.data.materials.new(name)
    m.diffuse_color = rgba
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = rgba
    bsdf.inputs['Roughness'].default_value = 1.0
    return m


def obj_from(bm, name, slot):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.material_index = slot
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(M_FABRIC)
    o.data.materials.append(M_WOOD)
    return o


def box_bm(x0, y0, z0, x1, y1, z1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    return bm


def bevel(bm, edges, offset, segs=1):
    bmesh.ops.bevel(bm, geom=list(edges), offset=offset, offset_type='OFFSET', segments=segs,
                    profile=0.5, affect='EDGES', clamp_overlap=True)


def prism(profile, y0, y1, lean=0.0):
    """Extrude an XZ outline (counter-clockwise seen from -y) from y0 to y1, capped both ends.
    lean: the back end follows a face that moves back this much per metre up (the back frame)."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y0, z)) for x, z in profile]
    b = [bm.verts.new((x, y1 + (z - LEG_H) * lean, z)) for x, z in profile]
    n = len(profile)
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    return bm


def cushion(x0, x1, y0, y1, z0, z1, chamfer, sag=0.0, front_drop=0.0):
    """Chamfered box. sag lowers the middle of the top (worn), front_drop lowers the top front edge."""
    bm = box_bm(x0, y0, z0, x1, y1, z1)
    bevel(bm, bm.edges, chamfer)
    cx = (x0 + x1) / 2
    for v in bm.verts:
        if v.co.z > z1 - chamfer - 1e-4:
            k = 1.0 - min(1.0, abs(v.co.x - cx) / ((x1 - x0) / 2))
            v.co.z -= sag * k
            if v.co.y < y0 + chamfer + 1e-4:
                v.co.z -= front_drop
    return bm


def leg(cx, cy):
    top, bot = 0.025, 0.017  # half widths: tapered square leg
    bm = bmesh.new()
    vs = []
    for z, h in ((0.0, bot), (LEG_H, top)):
        vs.append([bm.verts.new((cx + sx * h, cy + sy * h, z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    bm.faces.new(list(reversed(vs[0])))
    bm.faces.new(vs[1])
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((vs[0][i], vs[0][j], vs[1][j], vs[1][i]))
    return bm


def arm_profile(side, shrink=0.0, z_floor=LEG_H):
    """Rolled arm outline in XZ for the arm on `side` (+1 right, -1 left), CCW seen from the front."""
    cxr = W / 2 - ROLL_R - 0.005           # roll centre: roll's outer edge at W/2 - 0.005
    cz = ARM_TOP - ROLL_R
    r = ROLL_R - shrink
    inner = ARM_IN + shrink
    outer = W / 2 - 0.012 - shrink         # outer panel sits tucked under the roll
    pts = [(inner, z_floor + shrink)]
    pts.append((outer, z_floor + shrink))
    # up the outer side to the tuck under the roll, then over the roll to the inner face
    a0 = math.radians(-35)
    tuck_z = cz + r * math.sin(a0)
    pts.append((outer, tuck_z - 0.01))
    steps = 9
    a1 = math.radians(180)
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * i / steps
        x = cxr + r * math.cos(a)
        pts.append((max(x, inner), cz + r * math.sin(a)))
    pts.append((inner, cz - 0.02))
    # drop duplicates
    out = []
    for p in pts:
        if not out or (abs(out[-1][0] - p[0]) > 1e-5 or abs(out[-1][1] - p[1]) > 1e-5):
            out.append(p)
    if side < 0:
        out = [(-x, z) for x, z in reversed(out)]
    return out


def build():
    parts = []
    # legs, under the arm corners
    lx = W / 2 - 0.06
    for sx in (-1, 1):
        for y in (-D / 2 + 0.06, D / 2 - 0.06):
            parts.append(obj_from(leg(sx * lx, y), 'leg', 1))
    # base: the seat frame between the arms, front rail top edge rounded a little
    bm = box_bm(-ARM_IN, -D / 2, LEG_H, ARM_IN, BACK_Y0, DECK_Z)
    bevel(bm, [e for e in bm.edges if all(v.co.y < -D / 2 + 1e-4 and v.co.z > DECK_Z - 1e-4 for v in e.verts)], 0.02)
    parts.append(obj_from(bm, 'base', 0))
    # back frame: full width, front face leaning back, top rounded
    bm = box_bm(-W / 2, BACK_Y0, LEG_H, W / 2, D / 2, H)
    for v in bm.verts:
        if v.co.y < BACK_Y0 + 1e-4 and v.co.z > H - 1e-4:
            v.co.y += BACK_LEAN
    bevel(bm, [e for e in bm.edges if all(v.co.z > H - 1e-4 for v in e.verts) and abs(e.verts[0].co.x - e.verts[1].co.x) > 1], 0.045, 3)
    parts.append(obj_from(bm, 'back', 0))
    # arms: rolled profile run from the front to the back frame, with a set-on front panel
    for s in (-1, 1):
        parts.append(obj_from(prism(arm_profile(s), -D / 2 + 0.015, BACK_Y0, BACK_LEAN / (H - LEG_H)), 'arm', 0))
        parts.append(obj_from(prism(arm_profile(s, shrink=0.012, z_floor=LEG_H + 0.02), -D / 2, -D / 2 + 0.015), 'arm_panel', 0))
    # seat cushions: three across, middle one sagged and the left one's front crushed (worn)
    cw = (2 * ARM_IN - 4 * GAP) / 3
    worn = [(0.0, 0.012), (0.022, 0.0), (0.008, 0.0)]
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        sag, drop = worn[i]
        parts.append(obj_from(cushion(x0, x0 + cw, SEAT_FRONT, SEAT_BACK, DECK_Z, DECK_Z + SEAT_T, 0.03, sag, drop), 'seat', 0))
    # back cushions: on the deck behind the seats, leaning on the back frame, top just under its roll
    bt = BACK_Y0 - SEAT_BACK - 0.002  # thickness at the bottom
    top = H - 0.06
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        bm = cushion(x0, x0 + cw, SEAT_BACK + 0.002, BACK_Y0, DECK_Z, top, 0.035, sag=0.0)
        k = BACK_LEAN / (H - LEG_H)
        for v in bm.verts:  # shear to the back frame's lean
            v.co.y += (v.co.z - DECK_Z) * k
        if i == 0:  # one cushion slumped sideways toward the arm, as a used one does
            cx = (x0 + x0 + cw) / 2
            for v in bm.verts:
                v.co.x -= (v.co.z - DECK_Z) * 0.018
                v.co.z -= 0.012 * max(0.0, (v.co.z - DECK_Z) / (top - DECK_Z))
        parts.append(obj_from(bm, 'back_cushion', 0))
    return parts


# ---- QC
def bvh(o):
    me = o.data
    vs = [o.matrix_world @ v.co for v in me.vertices]
    return vs, BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), me


def floating(parts, gap=0.0006):
    """Indices of parts that don't touch the first part, directly or through others (items_test.py)."""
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


def inside(tree, p):
    """Parity ray test against a closed mesh."""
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
    """Pairs of parts where one sinks into the other: a vertex of one lies inside the other's
    closed volume by more than `depth` (touching and flush faces do not count)."""
    t = [bvh(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b:
                continue
            for v in t[a][0]:
                if inside(t[b][1], v):
                    near = t[b][1].find_nearest(v)
                    if near[3] > depth:
                        bad.append((parts[a].name, parts[b].name, round(near[3], 4)))
                        break
    return bad


def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def join(parts):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = NAME
    o.data.name = NAME + '_mesh'
    return o


def main(argv):
    global M_FABRIC, M_WOOD
    clean_scene()
    M_FABRIC = mat('fabric', FABRIC)
    M_WOOD = mat('wood', WOOD)
    parts = build()
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    sofa = join(parts)
    bm = bmesh.new()
    bm.from_mesh(sofa.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)  # what glTF ships; also proves the concave arm caps fill
    bm.to_mesh(sofa.data)
    bm.free()
    vs = [v.co for v in sofa.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    report = {
        'asset': NAME, 'tris': tri_count(sofa), 'budget': '200-800 (Medium prop)',
        'parts': len(names), 'loose_parts': [names[i] for i in loose], 'intersections': hits,
        'aabb_min': [round(c, 4) for c in lo], 'aabb_max': [round(c, 4) for c in hi],
        'size_m': [round(c, 4) for c in (hi - lo)],
        'tris_by_slot': {m.name: sum(len(p.vertices) - 2 for p in sofa.data.polygons if p.material_index == i)
                         for i, m in enumerate(sofa.data.materials)},
    }
    glb = argv[argv.index('--glb') + 1] if '--glb' in argv else None
    if glb:
        bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=False,
                                  export_yup=True, export_apply=True)
        report['review_glb'] = glb
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, NAME + '.blend'))
    with open(os.path.join(HERE, NAME + '_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    print(json.dumps(report))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
