"""furn_armchair_a: the walk-up living-room armchair, round 1.

Reference: the Lawson club chair sold beside the Lawson sofa (furn_sofa_a) in every late-1990s
showroom: the same boxy frame, low rolled arms with a set-on arm panel and piping round its edge, one
loose boxed seat cushion, one loose back cushion, four short tapered wood legs. Catalogue sizes for
the type run 33 to 36 in wide, 33 to 37 in deep, 32 to 35 in high, seat 18 in; this one is 0.88 x 0.86
x 0.82 m. It is built with the sofa's own cushion, arm and frame code (imported from furn_sofa_a.py
with the chair's measurements), so the two read as one range, and it shares the sofa's tweed and wood
materials. In game the fabric takes its own household colour (WalkupKit, template key tint_key), so a
flat's armchair matches its sofa only sometimes, as a secondhand chair would.

Detail class (bible 11 "Detail marks importance"): ordinary walk-up flats, lean, 60 to 90% of the
Medium prop budget (200-800 tris).

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file):
    python assets/blender/furniture/furn_armchair_a.py [-- --export] [--no-save]
--export writes game/assets/models/furniture/furn_armchair_a.glb (no images) with LOD0 and the
hand-built _lod1 / _lod2, and the scene game/scenes/furniture/furn_armchair_a.tscn (a RigidBody3D
root: the armchair is movable, and a moved one is saved per flat, bible 13). Prints tris and QC
counts as JSON and writes furn_armchair_a_report.json next to itself.

Conventions as furn_sofa_a.py: front faces Blender -Y (Godot +Z), lowest point at z = 0, centred on
x and y. Slots: 0 'fabric' (tinted per household), 1 'wood'.
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import furn_sofa_a as S  # noqa: E402
import topology  # noqa: E402

NAME = 'furn_armchair_a'

# ---- the chair's measurements, written into the sofa module so its builders use them
S.W, S.D, S.H = 0.88, 0.86, 0.82
S.ARM_W = 0.17
S.ARM_IN = S.W / 2 - S.ARM_W            # 0.27: a 0.54 m seat between the arms
S.BACK_Y0 = S.D / 2 - 0.16              # back frame 16 cm deep at the deck, as the sofa's
S.SEAT_FRONT = -S.D / 2 - 0.01
S.SEAT_BACK = 0.11
S.ROLL_CX = S.W / 2 - S.ROLL_R - 0.005
S.SIT_Y = -0.2
S.ELBOW_Y = -0.17
GAP = S.GAP
CONTACT = 0.0025


def seat(lod):
    """One boxed seat cushion between the arms, sat in a little in the middle (the worn patch)."""
    st = [0.0, 0.08, 0.3, 0.5, 0.7, 0.92, 1.0] if lod == 0 else [0.0, 0.5, 1.0]
    x0, x1 = -S.ARM_IN + GAP, S.ARM_IN - GAP
    prof = (S.seat_profile if lod == 0 else S.seat_profile_lod)(S.SEAT_FRONT, S.SEAT_BACK, S.DECK_Z,
                                                                  S.DECK_Z + S.SEAT_T, -0.012, 0.004)
    return S.obj_from(S.cushion(x0, x1, st, prof), 'seat', 0, wear='seat')


def back_cushion(lod):
    st = [0.0, 0.08, 0.3, 0.5, 0.7, 0.92, 1.0] if lod == 0 else [0.0, 0.5, 1.0]
    x0, x1 = -S.ARM_IN + GAP, S.ARM_IN - GAP
    top = S.H - 0.06
    k = S.BACK_LEAN / (S.H - S.LEG_H)
    prof = (S.back_profile if lod == 0 else S.back_profile_lod)(S.SEAT_BACK + 0.002, S.BACK_Y0, S.DECK_Z, top,
                                                                  belly=0.034, slump=0.008)
    bm = S.cushion(x0, x1, st, prof)
    for v in bm.verts:
        v.co.y += (v.co.z - S.DECK_Z) * k
    return S.obj_from(bm, 'back_cushion', 0)


def legs():
    lx = S.W / 2 - 0.06
    return [S.obj_from(S.leg(sx * lx, y), 'leg', 1) for sx in (-1, 1) for y in (-S.D / 2 + 0.06, S.D / 2 - 0.06)]


def build(lod):
    k = S.BACK_LEAN / (S.H - S.LEG_H)
    if lod == 2:   # past 20 m: the silhouette, arms standing on the floor where the legs were
        parts = [S.obj_from(S.box_bm(-S.ARM_IN, S.SEAT_FRONT, S.LEG_H, S.ARM_IN, S.BACK_Y0, S.DECK_Z + S.SEAT_T),
                            'seat', 0, wear='seat')]
        parts.append(S.obj_from(S.back_frame(0), 'back', 0))
        for s in (-1, 1):
            parts.append(S.obj_from(S.prism(S.arm_profile(s, steps=2, z_floor=0.0), -S.D / 2, S.BACK_Y0, k), 'arm', 0, wear='arm'))
        bm = S.box_bm(-S.ARM_IN, S.SEAT_BACK - 0.03, S.DECK_Z + S.SEAT_T, S.ARM_IN, S.BACK_Y0, S.H - 0.07)
        for v in bm.verts:
            v.co.y += (v.co.z - S.LEG_H) * k
        parts.append(S.obj_from(bm, 'back_cushion', 0))
        return parts
    parts = legs()
    if lod == 0:
        bm = S.box_bm(-S.ARM_IN, -S.D / 2, S.LEG_H, S.ARM_IN, S.BACK_Y0, S.DECK_Z)
        S.bevel(bm, [e for e in bm.edges if all(v.co.y < -S.D / 2 + 1e-4 and v.co.z > S.DECK_Z - 1e-4 for v in e.verts)], 0.016)
        parts.append(S.obj_from(bm, 'base', 0, welt=lambda f: f.normal.y < -0.4 and f.normal.z > 0.4))
    else:
        parts.append(S.obj_from(S.box_bm(-S.ARM_IN, -S.D / 2, S.LEG_H, S.ARM_IN, S.BACK_Y0, S.DECK_Z), 'base', 0))
    parts.append(S.obj_from(S.back_frame(3 if lod == 0 else 1), 'back', 0))
    for s in (-1, 1):
        if lod == 0:
            parts.append(S.obj_from(S.prism(S.arm_profile(s, steps=9), -S.D / 2 + 0.015, S.BACK_Y0, k), 'arm', 0, wear='arm'))
            parts.append(S.obj_from(S.prism(S.arm_profile(s, shrink=0.012, z_floor=S.LEG_H + 0.02), -S.D / 2, -S.D / 2 + 0.015),
                                    'arm_panel', 0, welt=lambda f: abs(f.normal.y) < 0.5))
        else:
            parts.append(S.obj_from(S.prism(S.arm_profile(s, steps=4), -S.D / 2, S.BACK_Y0, k), 'arm', 0, wear='arm'))
    parts.append(seat(lod))
    parts.append(back_cushion(lod))
    return parts


def density(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    uvl = bm.loops.layers.uv.active
    w, h = S.CLOTH['size_px']
    dens = []
    for f in bm.faces:
        if f.material_index != 0 or f.calc_area() < 1e-5:
            continue
        pts = [Vector((l[uvl].uv.x * w, l[uvl].uv.y * h)) for l in f.loops]
        ua = sum(abs((pts[i] - pts[0]).cross(pts[i + 1] - pts[0])) / 2 for i in range(1, len(pts) - 1))
        dens.append(math.sqrt(ua / f.calc_area()))
    bm.free()
    return {'min': round(min(dens), 1), 'max': round(max(dens), 1)}


def joints(parts):
    """Resting joints (L-035), mm: each leg's top under the base or the arm, the seat cushion's bottom
    on the deck, the back cushion's back on the frame, its bottom on the deck."""
    by = {}
    for o in parts:
        by.setdefault(o.name.split('.')[0], []).append(o)
    trees = {k: [S.bvh(o) for o in v] for k, v in by.items()}

    def worst(part, pick, onto):
        w = 0.0
        for o in by[part]:
            for v in pick([o.matrix_world @ p.co for p in o.data.vertices]):
                if onto == 'floor':
                    d = abs(v.z)
                elif any(S.inside(t[1], v) for k in onto for t in trees[k]):
                    d = 0.0
                else:
                    d = min(t[1].find_nearest(v)[3] for k in onto for t in trees[k])
                w = max(w, d)
        return round(w * 1000, 2)

    def lowest(vs):
        z = min(v.z for v in vs)
        return [v for v in vs if v.z < z + 1e-5]

    def highest(vs):
        z = max(v.z for v in vs)
        return [v for v in vs if v.z > z - 1e-5]
    return {
        'legs_on_floor': worst('leg', lowest, 'floor'),
        'legs_under_frame': worst('leg', highest, ['base', 'arm', 'back']),
        'seat_on_deck': worst('seat', lambda vs: [v for v in lowest(vs) if v.y > S.SEAT_FRONT + 0.03], ['base']),
        'back_cushion_on_deck': worst('back_cushion', lowest, ['base', 'seat']),
        'back_cushion_on_frame': worst('back_cushion', lambda vs: [v for v in vs if v.y > max(w.y for w in vs) - 0.004 and v.z < S.H - 0.15], ['back']),
        'arm_panel_on_arm': worst('arm_panel', lambda vs: [v for v in vs if v.y > max(w.y for w in vs) - 1e-5], ['arm']),
    }


def finish(parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = S.floating(parts)
    hits = S.intersections(parts)
    jr = joints(parts) if with_joints else None
    o = S.join(parts, name)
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
    r = {'tris': S.tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
         'sunk_into_m': hits, 'topology_clean': clean, 'aabb_min': lo, 'aabb_max': hi,
         'size_m': [round(hi[i] - lo[i], 4) for i in range(3)], 'cloth_px_per_m': density(o)}
    if jr is not None:
        r['joints_mm'] = jr
    return o, r


def scene_text(size, centre):
    """RigidBody3D root with the FurniturePiece script (tinted per household), the sofa's cloth and
    wood materials, LODs at 10 m and 20 m (margins 0, L-034), one box collider (R3)."""
    cloth = S.CLOTH['texture']
    s = ['[gd_scene load_steps=6 format=3]', '',
         '[ext_resource type="Script" path="res://scripts/props/furniture_piece.gd" id="1"]',
         f'[ext_resource type="PackedScene" path="res://assets/models/furniture/{NAME}.glb" id="2"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{cloth}" id="3"]', '',
         '[sub_resource type="StandardMaterial3D" id="mat_fabric"]', 'resource_name = "fabric"',
         'vertex_color_use_as_albedo = true', 'albedo_texture = ExtResource("3")', 'texture_filter = 2',
         'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '',
         '[sub_resource type="StandardMaterial3D" id="mat_wood"]', 'resource_name = "wood"',
         'vertex_color_use_as_albedo = true', 'albedo_color = Color(0.547, 0.449, 0.366, 1)', 'texture_filter = 2',
         'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '',
         '[sub_resource type="BoxShape3D" id="col"]', 'size = Vector3(%s, %s, %s)' % tuple(size), '',
         f'[node name="{NAME}" type="RigidBody3D"]', 'mass = 28.0', 'can_sleep = true', 'sleeping = true',
         'script = ExtResource("1")', '',
         '[node name="model" parent="." instance=ExtResource("2")]', '']
    for i, (suf, b, e) in enumerate((('', 0, 10.0), ('_lod1', 10.0, 20.0), ('_lod2', 20.0, 0))):
        s += [f'[node name="{NAME}{suf}" parent="model" index="{i}"]',
              'surface_material_override/0 = SubResource("mat_fabric")']
        if suf != '_lod2':
            s.append('surface_material_override/1 = SubResource("mat_wood")')
        if b:
            s.append(f'visibility_range_begin = {b}')
        if e:
            s.append(f'visibility_range_end = {e}')
        s.append('')
    s += ['[node name="CollisionShape3D" type="CollisionShape3D" parent="."]',
          'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)' % tuple(centre),
          'shape = SubResource("col")', '']
    return '\n'.join(s)


def main(argv):
    S.clean_scene()
    S.M_FABRIC = S.mat('fabric', (1.0, 1.0, 1.0, 1.0), os.path.join(HERE, S.CLOTH['texture']))
    S.M_WOOD = S.mat('wood', S.WOOD)
    o0, r = finish(build(0), NAME, with_joints=True)
    a, b = Vector(r['aabb_min']), Vector(r['aabb_max'])
    size = [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)]
    centre = [round((a.x + b.x) / 2, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', **r, 'collider': {'size': size, 'centre': centre}, 'lods': {}}
    objs = [o0]
    for lvl in (1, 2):
        o, rl = finish(build(lvl), f'{NAME}_lod{lvl}')
        report['lods'][f'lod{lvl}'] = rl
        objs.append(o)
    if '--export' in argv:
        glb = os.path.abspath(os.path.join(ROOT, 'game', 'assets', 'models', 'furniture', NAME + '.glb'))
        bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=False, export_yup=True,
                                  export_apply=True, export_vertex_color='ACTIVE', export_image_format='NONE')
        report['glb'] = os.path.relpath(glb, os.path.abspath(ROOT))
        with open(os.path.join(ROOT, 'game', 'scenes', 'furniture', NAME + '.tscn'), 'w') as f:
            f.write(scene_text(size, centre) + '\n')
    for i, o in enumerate(objs):
        o.location.x = i * 1.2
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, NAME + '.blend'))
    with open(os.path.join(HERE, NAME + '_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    print(json.dumps({k: report[k] for k in ('tris', 'loose_parts', 'sunk_into_m', 'joints_mm', 'size_m', 'cloth_px_per_m')}),
          {k: v['tris'] for k, v in report['lods'].items()})


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
