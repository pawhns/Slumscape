"""Door kit (Phase 3B facade kit, door variants): the leaves that hang in a rowhouse's front door
frame as real, openable Doors. The facade module keeps the frame, transom and lamp and exports the
leaf opening (rowhouse_anchors.json: leaf_x, leaf_w, leaf_h, leaf_d); FrontDresser picks a leaf by
household and district (data/tuning/front_dressing.tres, "doors") and HouseAssembler hangs it on
a hinge with a Door (game/scripts/interaction/door.gd), whose kick rules follow the leaf's build:
hollow, solid or steel.

Every leaf is drawn at 0.98 x 2.13 x 0.045 m (a 1.1 m rowhouse frame's opening) with its origin at
the hinge: bottom corner of the street face, hinge on the left seen from the street. Street face
toward Blender -Y (Godot +Z). HouseAssembler scales it to the frame it hangs in (0.96 to 1.0 m).

One material, 'door_kit': door_kit.png (tools/texture_bake/author_doors.py) times the vertex
colour. Paintable faces (wood, flush, steel, trim) carry alpha 1 and take the house's door paint.

Usage: /tmp/bv13/bin/python assets/blender/dressing/doors.py [-- --no-export]
"""
import json
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
from front_dressing import Piece  # noqa: E402
from author_doors import REGIONS  # noqa: E402

EXPORT_DIR = os.path.join(ROOT, 'game', 'assets', 'models', 'doors')
SCENE_DIR = os.path.join(ROOT, 'game', 'scenes', 'doors')
REPORT = os.path.join(HERE, 'doors_report.json')
BLEND = os.path.join(HERE, 'doors.blend')
W, H, T = 0.98, 2.13, 0.045
KNOB_X, KNOB_Z = W - 0.09, 0.95


def leaf(name):
    return Piece(name, REGIONS, 'door_kit')


def slab(p, cell, paint=True, holes=()):
    """The leaf's body on one cell: both faces built round any holes (the lights), the edges, and
    the reveal inside each hole."""
    xs = sorted({0.0, W, *[h[0] for h in holes], *[h[1] for h in holes]})
    zs = sorted({0.0, H, *[h[2] for h in holes], *[h[3] for h in holes]})
    for xa, xb in zip(xs, xs[1:]):
        for za, zb in zip(zs, zs[1:]):
            cx, cz = (xa + xb) / 2, (za + zb) / 2
            if any(h[0] < cx < h[1] and h[2] < cz < h[3] for h in holes):
                continue
            p.face([(xa, 0.0, za), (xb, 0.0, za), (xb, 0.0, zb), (xa, 0.0, zb)], cell, (0, -1, 0), paint, sub=sub(xa, xb, za, zb))
            p.face([(xa, T, za), (xb, T, za), (xb, T, zb), (xa, T, zb)], cell, (0, 1, 0), paint, sub=sub(xa, xb, za, zb))
    p.box(0.0, W, 0.0, T, 0.0, H, cell, paint, skip=('-y', '+y'))
    for x0, x1, z0, z1 in holes:
        p.face([(x0, 0, z0), (x1, 0, z0), (x1, T, z0), (x0, T, z0)], cell, (0, 0, 1), paint, shade=0.7)
        p.face([(x0, 0, z1), (x1, 0, z1), (x1, T, z1), (x0, T, z1)], cell, (0, 0, -1), paint, shade=0.7)
        p.face([(x0, 0, z0), (x0, T, z0), (x0, T, z1), (x0, 0, z1)], cell, (1, 0, 0), paint, shade=0.7)
        p.face([(x1, 0, z0), (x1, T, z0), (x1, T, z1), (x1, 0, z1)], cell, (-1, 0, 0), paint, shade=0.7)


def sub(x0, x1, z0, z1):
    return (x0 / W, x1 / W, z0 / H, z1 / H)


def raised(p, x0, x1, z0, z1, cell, both=True):
    """A raised, bevelled field: a flat top 15 mm proud of the leaf, inset 35 mm, joined to the
    leaf by four sloped bevels, the lower and lock-side ones baked darker so the panel reads at
    PS2 resolution. On the street side and (both) the room side."""
    b, r = 0.035, 0.015
    for y0, y1, want in ((0.0, -r, -1), (T, T + r, 1)) if both else ((0.0, -r, -1),):
        o = [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]
        t = [(x0 + b, y1, z0 + b), (x1 - b, y1, z0 + b), (x1 - b, y1, z1 - b), (x0 + b, y1, z1 - b)]
        p.face(t, cell, (0, want, 0), True, sub=sub(x0 + b, x1 - b, z0 + b, z1 - b))
        for k, shade in ((0, 0.62), (1, 0.75), (2, 1.0), (3, 0.9)):   # bottom, lock side, top, hinge side
            q = [o[k], o[(k + 1) % 4], t[(k + 1) % 4], t[k]]
            mid = [(o[k][i] + o[(k + 1) % 4][i]) / 2 for i in range(3)]
            c = [(x0 + x1) / 2, y1, (z0 + z1) / 2]
            p.face(q, cell, tuple(mid[i] - c[i] if i != 1 else want for i in range(3)), True, shade=shade)


def light(p, x0, x1, z0, z1, bead='trim'):
    """A glazed opening through the leaf: glass on both faces set 15 mm in, a bead round it."""
    for y, want in ((0.015, (0, -1, 0)), (T - 0.015, (0, 1, 0))):
        p.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], 'glass', want, False, sub=(0, 1, 0, 1))
    b = 0.025
    for y0, y1 in ((-0.01, 0.015), (T - 0.015, T + 0.01)):
        p.box(x0 - b, x1 + b, y0, y1, z1, z1 + b, bead, True)
        p.box(x0 - b, x1 + b, y0, y1, z0 - b, z0, bead, True)
        p.box(x0 - b, x0, y0, y1, z0, z1, bead, True)
        p.box(x1, x1 + b, y0, y1, z0, z1, bead, True)


def lathe(p, cx, cz, side, prof, region, segs=8):
    """A turned part on one face of the leaf, round an axis through the leaf at (cx, cz): prof is
    [(radius, distance out from the face)], starting on the face and ending on the axis (r = 0) so
    the end is closed. side -1 is the street face, +1 the room face. Normals come from the
    profile, so discs face out and walls face away from the axis."""
    import math
    base = 0.0 if side < 0 else T
    ring = lambda r, d: [(cx + r * math.cos(2 * math.pi * k / segs), base + side * d,
                          cz + r * math.sin(2 * math.pi * k / segs)) for k in range(segs)]
    for (r0, d0), (r1, d1) in zip(prof, prof[1:]):
        a, b = ring(r0, d0), ring(r1, d1)
        nr, nd = (d1 - d0), -(r1 - r0)        # the profile segment's outward normal (radial, along)
        for k in range(segs):
            j = (k + 1) % segs
            th = 2 * math.pi * (k + 0.5) / segs
            want = (nr * math.cos(th), nd * side, nr * math.sin(th))
            up = want[2] / max(math.sqrt(nr * nr + nd * nd), 1e-9)       # faces turned down are baked darker
            shade = 0.78 + 0.22 * up
            if r1 == 0:
                p.face([a[k], a[j], b[k]], region, want, shade=shade)
            elif r0 == 0:
                p.face([a[k], b[j], b[k]], region, want, shade=shade)
            else:
                p.face([a[k], a[j], b[j], b[k]], region, want, shade=shade)


# Real hardware sizes (2003 residential): knob 57 mm across on a 64 mm rose, standing 70 mm proud
# of the face; a lever 115 mm long; a deadbolt cylinder 60 mm across. Centres stay at KNOB_X, KNOB_Z,
# where the wood texture already carries the hand wear.
KNOB_PROF = [(0.032, 0.0), (0.032, 0.007), (0.011, 0.009), (0.011, 0.03), (0.025, 0.038),
             (0.0285, 0.052), (0.02, 0.066), (0.0, 0.07)]
ROSE_PROF = [(0.032, 0.0), (0.032, 0.007), (0.011, 0.009), (0.011, 0.045), (0.0, 0.045)]


def knob(p, region='brass', lever=False):
    """Turned knob (or a lever on its rose) on both faces at the lock stile: real geometry that
    stands 45 to 70 mm proud, so it throws its own shadow and reads from the stoop."""
    for side in (-1, 1):
        if not lever:
            lathe(p, KNOB_X, KNOB_Z, side, KNOB_PROF, region)
            continue
        lathe(p, KNOB_X, KNOB_Z, side, ROSE_PROF, region)
        y0 = -0.045 if side < 0 else T + 0.03                    # the handle, toward the hinge
        p.box(KNOB_X - 0.115, KNOB_X + 0.012, y0, y0 + 0.015, KNOB_Z - 0.011, KNOB_Z + 0.011, region)
        p.box(KNOB_X - 0.115, KNOB_X - 0.095, y0 + (0.015 if side < 0 else -0.012), y0 + (0.027 if side < 0 else 0.0),
              KNOB_Z - 0.011, KNOB_Z + 0.011, region)          # the end turned back toward the door


def deadbolt(p, z, region='brass', x=KNOB_X, r=0.03):
    """Key cylinder on the street face (a ring with the plug set in it), thumb turn on the room face."""
    lathe(p, x, z, -1, [(r, 0.0), (r, 0.006), (r * 0.63, 0.016), (0.0, 0.016)], region)
    lathe(p, x, z, 1, [(r + 0.002, 0.0), (r + 0.002, 0.008), (0.0, 0.008)], region)
    p.box(x - 0.007, x + 0.007, T + 0.008, T + 0.026, z - 0.022, z + 0.022, region)


def peephole(p, z=1.52):
    lathe(p, W / 2, z, -1, [(0.014, 0.0), (0.014, 0.006), (0.007, 0.008), (0.0, 0.008)], 'brass', segs=6)


def mail_slot(p, z=1.05):
    p.box(W / 2 - 0.16, W / 2 + 0.16, -0.008, 0.0, z - 0.045, z + 0.045, 'slot', skip=('+y',))


def kick_plate(p, h=0.25):
    p.box(0.03, W - 0.03, -0.003, 0.0, 0.0, h, 'kick', skip=('+y',))


# ---- leaves ------------------------------------------------------------------------------------
# Kick rules (03_player_and_controls.md, Doors): hollow breaks in 1 kick, solid in 3, steel never.

def door_panel4():
    """The original rowhouse door: solid wood, four raised panels, a brass knob and mail slot."""
    p = leaf('door_panel4')
    slab(p, 'wood')
    for x0, x1 in ((0.12, 0.45), (0.53, 0.86)):
        raised(p, x0, x1, 1.2, 1.98, 'wood')
        raised(p, x0, x1, 0.18, 0.92, 'wood')
    knob(p)
    deadbolt(p, 1.12)
    mail_slot(p, 1.05)
    return p, 'solid'


def door_brownstone():
    """Brownstone entrance door: two tall lights with lace behind them over two raised panels,
    a brass kick plate. Solid wood."""
    p = leaf('door_brownstone')
    slab(p, 'wood', holes=[(0.13, 0.44, 1.22, 1.96), (0.54, 0.85, 1.22, 1.96)])
    for x0, x1 in ((0.13, 0.44), (0.54, 0.85)):
        light(p, x0, x1, 1.22, 1.96)
        raised(p, x0, x1, 0.34, 0.96, 'wood')
    knob(p)
    deadbolt(p, 1.12)
    kick_plate(p, 0.24)
    return p, 'solid'


def door_flush():
    """A cheap replacement: hollow-core flush door, lever handle, a deadbolt and a peephole."""
    p = leaf('door_flush')
    slab(p, 'flush')
    knob(p, lever=True)
    deadbolt(p, 1.15)
    peephole(p)
    return p, 'hollow'


def door_alu():
    """Aluminium and glass, off a 1970s lobby: bronze stiles, one big light, a push bar, a kick
    rail. Hollow (the glass goes first)."""
    p = leaf('door_alu')
    s = 0.1
    p.box(0.0, s, 0.0, T, 0.0, H, 'aluminium')
    p.box(W - s, W, 0.0, T, 0.0, H, 'aluminium')
    p.box(s, W - s, 0.0, T, H - s, H, 'aluminium')
    p.box(s, W - s, 0.0, T, 0.0, 0.32, 'aluminium')
    for y, want in ((0.02, (0, -1, 0)), (T - 0.02, (0, 1, 0))):
        p.face([(s, y, 0.32), (W - s, y, 0.32), (W - s, y, H - s), (s, y, H - s)], 'glass', want, False,
               sub=(0, 1, 0, 0.5))   # the clear half of the glass cell: no lace on a lobby door
    for y0, y1 in ((-0.07, -0.05), (T + 0.05, T + 0.07)):
        p.box(s, W - s, y0, y1, 1.0, 1.04, 'black')                               # push bars
    for y0, y1 in ((-0.05, 0.0), (T, T + 0.05)):
        for x in (s + 0.04, W - s - 0.04):
            p.box(x - 0.012, x + 0.012, y0, y1, 1.0, 1.04, 'black')
    kick_plate(p, 0.3)
    deadbolt(p, 1.2, 'black', x=W - s / 2, r=0.022)   # centred in the 0.1 m stile, clear of the glass
    return p, 'hollow'


def door_steel():
    """Security door on a unit that has been broken into before: pressed steel, two deadbolts,
    a lever, a peephole and an anti-pry plate over the latch. Steel: kicks do nothing."""
    p = leaf('door_steel')
    slab(p, 'steel')
    knob(p, region='black', lever=True)
    deadbolt(p, 1.15, 'black')
    deadbolt(p, 1.55, 'black')
    peephole(p)
    p.box(W - 0.03, W, -0.02, 0.0, 0.8, 1.7, 'black', skip=('+y',))   # anti-pry plate over the latch edge, inside the leaf's width
    return p, 'steel'


def door_boarded():
    """A dead unit's door: the old flush leaf with a plywood sheet screwed over the street side
    and a padlocked hasp. Hollow."""
    p = leaf('door_boarded')
    slab(p, 'flush')
    p.box(-0.01, W + 0.01, -0.02, 0.0, 0.02, H - 0.02, 'plywood', False, skip=('+y',))
    p.box(W - 0.14, W - 0.02, -0.035, -0.02, 0.8, 0.88, 'black', skip=('+y',))     # hasp, under the lettering
    p.box(W - 0.11, W - 0.05, -0.06, -0.035, 0.72, 0.82, 'brass', skip=('+y',))    # padlock
    return p, 'hollow'


LEAVES = [door_panel4, door_brownstone, door_flush, door_alu, door_steel, door_boarded]


def write_scene(name):
    L = ['[gd_scene format=3]', '',
         f'[ext_resource type="PackedScene" path="res://assets/models/doors/{name}.glb" id="glb"]',
         '[ext_resource type="Texture2D" path="res://assets/textures/door_kit.png" id="t"]', '',
         '[sub_resource type="StandardMaterial3D" id="m"]', 'resource_name = "door_kit"',
         'vertex_color_use_as_albedo = true', 'albedo_texture = ExtResource("t")', 'texture_filter = 2',
         'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '',
         f'[node name="{name}" type="Node3D"]', '', '[node name="model" parent="." instance=ExtResource("glb")]', '',
         f'[node name="{name}" parent="model" index="0"]', 'surface_material_override/0 = SubResource("m")', '']
    with open(os.path.join(SCENE_DIR, name + '.tscn'), 'w') as f:
        f.write('\n'.join(L))


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = {}
    objs = []
    for fn in LEAVES:
        p, build = fn()
        o = p.mesh()
        tris = sum(len(f.vertices) - 2 for f in o.data.polygons)
        report[o.name] = {'tris': tris, 'build': build, 'size_m': [W, H, T]}
        objs.append(o)
        print(f"{o.name:18s} {tris:4d} tris  {build}")
    with open(REPORT, 'w') as f:
        json.dump(report, f, indent=1, sort_keys=True)
    if '--no-export' not in argv:
        os.makedirs(EXPORT_DIR, exist_ok=True)
        os.makedirs(SCENE_DIR, exist_ok=True)
        for o in objs:
            for x in bpy.context.view_layer.objects:
                x.select_set(False)
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.export_scene.gltf(
                filepath=os.path.join(EXPORT_DIR, o.name + '.glb'), export_format='GLB', use_selection=True,
                export_yup=True, export_apply=True, export_image_format='NONE', export_materials='EXPORT',
                export_vertex_color='ACTIVE', export_all_vertex_colors=False,
                export_animations=False, export_cameras=False, export_lights=False)
            write_scene(o.name)
        bpy.ops.wm.save_as_mainfile(filepath=BLEND)


if __name__ == '__main__':
    main()
