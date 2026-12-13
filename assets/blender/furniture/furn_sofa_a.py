"""furn_sofa_a: the walk-up living-room sofa, round 2 (round 1 note: "Make it look more like fabric").

Reference: an American apartment-size Lawson sofa of the late 1990s, the kind every 2003 furniture
showroom sold on credit: boxy frame, low rolled arms with a set-on arm panel, three loose seat
cushions, three loose back cushions, four short tapered wood legs. Catalogue sizes for the type run
76 to 80 in wide, 31 to 36 in deep, 31 to 35 in high, seat 17 to 18 in; this one is built to the
interior slot it replaces (living_room.tres: 2.0 x 0.8 x 0.8 m), which sits inside that range.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file):
    python assets/blender/furniture/furn_sofa_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_sofa_a.glb, no images: the scene's
material carries the cloth) with LOD0 and the hand-built furn_sofa_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_sofa_a_report.json next to itself.

Conventions (game/assets/models/README.md, lessons R2): front faces Blender -Y (Godot +Z),
lowest point at z = 0, centred on x/y, metres.
Material slots: 0 'fabric' (neutral light, tinted per household in Godot), 1 'wood' (legs, never tinted).
Round 2: the fabric slot carries the tweed from furn_sofa_a_cloth.py (run that first), UV'd at 128 px/m;
piping (welts) is a darker vertex colour on single faces (flat, per face corner, no gradients);
cushions are soft profiles swept across the width (crowned or sat-in seats, bellied backs that dent
where they meet, corners pulled in). Worn patches are placed by UV on the middle seat and the arm tops.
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

WOOD = (0.26, 0.17, 0.11, 1.0)


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgba, image=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = rgba
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = rgba
    bsdf.inputs['Roughness'].default_value = 1.0
    if image:
        tex = nt.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(image)
        tex.interpolation = 'Closest'  # glTF sampler NEAREST: PS2 texels
        nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


WELT_SHADE = 0.68   # vertex colour on piping faces, as written to a byte colour layer (sRGB, ~0.42 linear)
CLOTH = json.load(open(os.path.join(HERE, 'furn_sofa_a_cloth.json')))
PX_M = CLOTH['px_per_m']
TEX_W_M, TEX_H_M = CLOTH['size_px'][0] / PX_M, CLOTH['size_px'][1] / PX_M
SIT_Y = -0.19       # where you sit on the middle seat (y), centre of the worn patch
ELBOW_Y = -0.16     # where the forearm rests on the arm (y)
ROLL_CX = 0.91      # |x| of the arm roll's centre line


def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_part(bm, wear, offset):
    """Box-project each face by its dominant axis, one island per axis, 1 m of cloth per metre.
    Plain islands: the long side runs along u (the cloth wraps), the short side lands in the plain
    band v 1..2 m. wear 'seat' / 'arm': the up-facing island is placed on that worn patch."""
    uv = bm.loops.layers.uv.verify()
    groups = {}
    for f in bm.faces:
        groups.setdefault(dominant(f.normal), []).append(f)
    for axis, faces in groups.items():
        pts = [planar(l.vert.co, axis) for f in faces for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        if wear and axis == 2:
            if wear == 'seat':      # u along x from the cushion's centre, v along y from where you sit
                cu, cv = CLOTH['seat_wear']['c']
                f_uv = lambda a, b, cu=cu, cv=cv, m=(a0 + a1) / 2: (a - m + cu, b - SIT_Y + cv)
            else:                   # arm: u along the arm (y) from the elbow spot, v across the roll
                cu, cv = CLOTH['arm_wear']['c']
                f_uv = lambda a, b, cu=cu, cv=cv: (b - ELBOW_Y + cu, abs(a) - ROLL_CX + cv)
        else:
            swap = (b1 - b0) > (a1 - a0)
            short = (a1 - a0) if swap else (b1 - b0)
            assert short <= 0.98, f'island too big for the plain band: {short:.2f} m'
            v_lo = CLOTH['plain_v'][0] + 0.01
            if swap:
                f_uv = lambda a, b, a0=a0, b0=b0: (b - b0 + offset, a - a0 + v_lo)
            else:
                f_uv = lambda a, b, a0=a0, b0=b0: (a - a0 + offset, b - b0 + v_lo)
        for f in faces:
            for l in f.loops:
                u, v = f_uv(*planar(l.vert.co, axis))
                l[uv].uv = (u / TEX_W_M, v / TEX_H_M)


def obj_from(bm, name, slot, wear=None, welt=None):
    """welt: a function face -> bool for piping faces, besides the faces cushion() tags."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    wl = bm.faces.layers.int.get('welt')
    col = bm.loops.layers.color.new('Col')
    for f in bm.faces:
        f.material_index = slot
        dark = (wl is not None and f[wl] == 1) or (welt is not None and welt(f))
        c = (WELT_SHADE, WELT_SHADE, WELT_SHADE, 1.0) if dark else (1.0, 1.0, 1.0, 1.0)
        for l in f.loops:
            l[col] = c
    uv_part(bm, wear, (len(bpy.data.objects) * 0.37) % 1.0)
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


def cushion(x0, x1, stations, profile_at, slot=0):
    """A soft cushion: an XZ-closed profile (list of (y, z) points, see profile_at) swept across x.
    stations: x positions in 0..1 of the cushion's width; the first and last are the end caps.
    profile_at(t, end) -> list of (dx, y, z, tag): t in 0..1 across the width, end in 0..1 (1 at a cap),
    dx pulls the point in from the end (soft rounded ends), tag 'welt' marks the face that starts there.
    Returns the bmesh; faces carry the int layer 'welt' (1 = piping, darker in vertex colour)."""
    bm = bmesh.new()
    wl = bm.faces.layers.int.new('welt')
    rows = []
    tags = None
    for t in stations:
        end = 1.0 - min(1.0, min(t, 1.0 - t) / max(1e-6, stations[1]))  # 1 at the caps, 0 from station 1 in
        pts = profile_at(t, end)
        tags = [p[3] for p in pts]
        x = x0 + (x1 - x0) * t
        sgn = 1.0 if t < 0.5 else -1.0
        rows.append([bm.verts.new((x + sgn * p[0], p[1], p[2])) for p in pts])
    n = len(rows[0])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((a[i], a[j], b[j], b[i]))
            f[wl] = 1 if tags[i] == 'welt' else 0
    bm.faces.new(rows[0])
    bm.faces.new(list(reversed(rows[-1])))
    return bm


def seat_profile(y0, y1, z0, z1, crown, front_drop):
    """Boxed seat cushion seen from the side: tucked bottom, front boxing bulging out, a piped welt
    on the top front edge, a crowned (or, with crown < 0, sat-in) top. Fabric pulls in at the ends."""
    def at(t, end):
        mid = 1.0 - (2 * t - 1) ** 2                      # 0 at the ends, 1 in the middle
        c = crown * mid                                    # crown or sag across the width
        drop = 0.018 * end                                 # ends sit lower: stuffing pulled to the corners
        pull = 0.014 * end                                 # and the end face rounds in
        fd = front_drop
        return [
            (0.0, y1, z0, ''),                                         # back bottom (under the back cushion)
            (0.004, y0 + 0.022, z0, ''),                               # front bottom, tucked under
            (pull * 0.6, y0 - 0.006 + pull * 0.5, z0 + 0.055, ''),     # front boxing bulges out
            (pull, y0 + 0.003 + pull * 0.5, z1 - 0.011 - fd - drop * 0.6, 'welt'),  # welt: this face is piping
            (pull, y0 + 0.013 + pull * 0.5, z1 - fd - drop * 0.7, ''),  # top front edge
            (pull * 0.7, y0 + 0.11, z1 + 0.012 + c * 0.7 - fd * 0.5 - drop, ''),
            (pull * 0.7, y0 + 0.30, z1 + 0.016 + c - drop, ''),        # crown
            (pull * 0.4, y1 - 0.004, z1 - 0.004 - drop * 0.5, ''),     # top back, under the back cushion
        ]
    return at


def back_profile(yf, yb, zb, zt, belly, slump):
    """Loose back cushion seen from the side, before the shear onto the back frame's lean: flat back,
    a belly that bulges forward above the seat, a piped welt on the top front edge, a crowned top.
    At the ends the belly falls back and the top drops: neighbours dent where they meet."""
    def at(t, end):
        mid = 1.0 - (2 * t - 1) ** 2
        b = belly * (0.45 + 0.55 * mid) * (1.0 - 0.75 * end)
        drop = 0.02 * end + slump * mid
        pull = 0.016 * end
        return [
            (0.0, yb, zb, ''),                                          # back bottom, against the frame
            (0.004, yf + 0.012, zb, ''),                                # front bottom, behind the seat cushion
            (pull * 0.5, yf + 0.002, zb + 0.15, ''),                    # just above the seat top
            (pull, yf - b, zb + 0.27, ''),                              # belly
            (pull, yf + 0.006 - b * 0.4, zt - 0.013 - drop, 'welt'),    # welt: piping on the top front edge
            (pull, yf + 0.016 - b * 0.3, zt - drop * 0.8, ''),          # top front
            (pull * 0.6, yf + 0.085, zt + 0.012 - drop, ''),            # crown
            (pull * 0.3, yb, zt - 0.012 - drop * 0.6, ''),              # top back, against the frame
        ]
    return at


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


def arm_profile(side, shrink=0.0, z_floor=LEG_H, steps=9):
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
    # base: the seat frame between the arms, front rail top edge rounded; that round is piped
    bm = box_bm(-ARM_IN, -D / 2, LEG_H, ARM_IN, BACK_Y0, DECK_Z)
    bevel(bm, [e for e in bm.edges if all(v.co.y < -D / 2 + 1e-4 and v.co.z > DECK_Z - 1e-4 for v in e.verts)], 0.016)
    parts.append(obj_from(bm, 'base', 0, welt=lambda f: f.normal.y < -0.4 and f.normal.z > 0.4))
    # back frame: full width, front face leaning back, top rounded
    parts.append(obj_from(back_frame(3), 'back', 0))
    # arms: rolled profile run from the front to the back frame (its top carries the elbow wear),
    # with a set-on front panel whose thin edge band is the piping round the arm front
    for s in (-1, 1):
        parts.append(obj_from(prism(arm_profile(s), -D / 2 + 0.015, BACK_Y0, BACK_LEAN / (H - LEG_H)), 'arm', 0, wear='arm'))
        parts.append(obj_from(prism(arm_profile(s, shrink=0.012, z_floor=LEG_H + 0.02), -D / 2, -D / 2 + 0.015), 'arm_panel', 0,
                              welt=lambda f: abs(f.normal.y) < 0.5))
    # seat cushions: three across. Left: front edge crushed; middle: sat in (worn patch); right: crowned
    cw = (2 * ARM_IN - 4 * GAP) / 3
    st = [0.0, 0.09, 0.5, 0.91, 1.0]
    worn = [(0.010, 0.012), (-0.020, 0.0), (0.014, 0.0)]  # (crown, front drop)
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        crown, drop = worn[i]
        prof = seat_profile(SEAT_FRONT, SEAT_BACK, DECK_Z, DECK_Z + SEAT_T, crown, drop)
        parts.append(obj_from(cushion(x0, x0 + cw, st, prof), 'seat', 0, wear='seat' if i == 1 else None))
    # back cushions: on the deck behind the seats, sheared onto the back frame's lean
    top = H - 0.06
    k = BACK_LEAN / (H - LEG_H)
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        prof = back_profile(SEAT_BACK + 0.002, BACK_Y0, DECK_Z, top, belly=0.03, slump=0.012 if i == 0 else 0.0)
        bm = cushion(x0, x0 + cw, st, prof)
        for v in bm.verts:
            v.co.y += (v.co.z - DECK_Z) * k
        if i == 0:  # one cushion slumped sideways toward the arm, as a used one does
            for v in bm.verts:
                v.co.x -= (v.co.z - DECK_Z) * 0.012
        parts.append(obj_from(bm, 'back_cushion', 0))
    return parts


# ---- LODs (lessons: hand-built, like the pass 5 newsbox, mailbox and AC unit; the sofa's swept
# cushions would tear under Collapse). Same footprint, slots, UVs and pivot as LOD0, so the collider
# and the household tint fit every level. No piping: a 1 cm welt is under one pixel past 10 m.
def seat_profile_lod(y0, y1, z0, z1, crown, front_drop):
    def at(t, end):
        mid = 1.0 - (2 * t - 1) ** 2
        drop = 0.018 * end
        pull = 0.014 * end
        return [
            (0.0, y1, z0, ''),
            (0.004, y0 + 0.022, z0, ''),
            (pull, y0 + pull * 0.5, z1 - front_drop - drop * 0.7, ''),
            (pull * 0.7, y0 + 0.30, z1 + 0.016 + crown * mid - drop, ''),
            (pull * 0.4, y1 - 0.004, z1 - 0.004 - drop * 0.5, ''),
        ]
    return at


def back_profile_lod(yf, yb, zb, zt, belly, slump):
    def at(t, end):
        mid = 1.0 - (2 * t - 1) ** 2
        b = belly * (0.45 + 0.55 * mid) * (1.0 - 0.75 * end)
        drop = 0.02 * end + slump * mid
        pull = 0.016 * end
        return [
            (0.0, yb, zb, ''),
            (0.004, yf + 0.012, zb, ''),
            (pull, yf - b, zb + 0.27, ''),
            (pull, yf + 0.016 - b * 0.3, zt - drop * 0.8, ''),
            (pull * 0.3, yb, zt - 0.012 - drop * 0.6, ''),
        ]
    return at


def back_frame(segs):
    bm = box_bm(-W / 2, BACK_Y0, LEG_H, W / 2, D / 2, H)
    for v in bm.verts:
        if v.co.y < BACK_Y0 + 1e-4 and v.co.z > H - 1e-4:
            v.co.y += BACK_LEAN
    if segs:
        bevel(bm, [e for e in bm.edges if all(v.co.z > H - 1e-4 for v in e.verts) and abs(e.verts[0].co.x - e.verts[1].co.x) > 1], 0.045, segs)
        # the two clamped bevels meet in one line along the top: weld it, or a zero-area quad
        # stays there (mesh_audit 'sliver', lessons L-033)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return bm


def build_lod1():
    """10 to 20 m: legs kept, arms one prism with a 4-step roll, cushions two spans with five-point
    profiles (still crowned, sat-in and bellied), back frame with one bevel."""
    parts = [obj_from(box_bm(-ARM_IN, -D / 2, LEG_H, ARM_IN, BACK_Y0, DECK_Z), 'base', 0)]
    lx = W / 2 - 0.06
    for sx in (-1, 1):
        for y in (-D / 2 + 0.06, D / 2 - 0.06):
            parts.append(obj_from(leg(sx * lx, y), 'leg', 1))
    parts.append(obj_from(back_frame(1), 'back', 0))
    for s in (-1, 1):
        parts.append(obj_from(prism(arm_profile(s, steps=4), -D / 2, BACK_Y0, BACK_LEAN / (H - LEG_H)), 'arm', 0, wear='arm'))
    cw = (2 * ARM_IN - 4 * GAP) / 3
    st = [0.0, 0.5, 1.0]
    worn = [(0.010, 0.012), (-0.020, 0.0), (0.014, 0.0)]
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        prof = seat_profile_lod(SEAT_FRONT, SEAT_BACK, DECK_Z, DECK_Z + SEAT_T, *worn[i])
        parts.append(obj_from(cushion(x0, x0 + cw, st, prof), 'seat', 0, wear='seat' if i == 1 else None))
    top = H - 0.06
    k = BACK_LEAN / (H - LEG_H)
    for i in range(3):
        x0 = -ARM_IN + GAP + i * (cw + GAP)
        prof = back_profile_lod(SEAT_BACK + 0.002, BACK_Y0, DECK_Z, top, belly=0.03, slump=0.012 if i == 0 else 0.0)
        bm = cushion(x0, x0 + cw, st, prof)
        for v in bm.verts:
            v.co.y += (v.co.z - DECK_Z) * k
        if i == 0:
            for v in bm.verts:
                v.co.x -= (v.co.z - DECK_Z) * 0.012
        parts.append(obj_from(bm, 'back_cushion', 0))
    return parts


def build_lod2():
    """20 m and beyond: the silhouette only. One seat block, one back cushion slab, the leaning back
    frame, two arms with a 2-step roll standing on the floor (they hide where the legs were)."""
    parts = [obj_from(box_bm(-ARM_IN, SEAT_FRONT, LEG_H, ARM_IN, BACK_Y0, DECK_Z + SEAT_T), 'seat', 0, wear='seat')]
    parts.append(obj_from(back_frame(0), 'back', 0))
    for s in (-1, 1):
        parts.append(obj_from(prism(arm_profile(s, steps=2, z_floor=0.0), -D / 2, BACK_Y0, BACK_LEAN / (H - LEG_H)), 'arm', 0, wear='arm'))
    k = BACK_LEAN / (H - LEG_H)
    z0 = DECK_Z + SEAT_T
    bm = box_bm(-ARM_IN, SEAT_BACK - 0.03, z0, ARM_IN, BACK_Y0, H - 0.07)
    for v in bm.verts:
        v.co.y += (v.co.z - LEG_H) * k  # the slab's back lies flat on the leaning frame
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


def join(parts, name=NAME):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name + '_mesh'
    return o


def finish_lod(parts, name):
    """QC, join, triangulate and set the render colour for one LOD; returns (object, report)."""
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    o = join(parts, name)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    o.data.color_attributes.active_color = o.data.color_attributes[0]
    o.data.color_attributes.render_color_index = 0
    vs = [v.co for v in o.data.vertices]
    return o, {'tris': tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
               'intersections': hits,
               'aabb_min': [round(min(v[i] for v in vs), 4) for i in range(3)],
               'aabb_max': [round(max(v[i] for v in vs), 4) for i in range(3)]}


def main(argv):
    global M_FABRIC, M_WOOD
    clean_scene()
    M_FABRIC = mat('fabric', (1.0, 1.0, 1.0, 1.0), os.path.join(HERE, CLOTH['texture']))
    M_WOOD = mat('wood', WOOD)
    parts = build()
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    sofa = join(parts)
    bm = bmesh.new()
    bm.from_mesh(sofa.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)  # what glTF ships; also proves the concave arm caps fill
    # native texel density of the cloth, measured from the UVs: sqrt(UV area in px^2 / area in m^2)
    uvl = bm.loops.layers.uv.active
    dens = []
    for f in bm.faces:
        if f.material_index != 0 or f.calc_area() < 1e-5:
            continue
        (a, b, c) = [Vector((l[uvl].uv.x * CLOTH['size_px'][0], l[uvl].uv.y * CLOTH['size_px'][1])) for l in f.loops]
        dens.append(math.sqrt(abs((b - a).cross(c - a)) / 2 / f.calc_area()))
    bm.to_mesh(sofa.data)
    bm.free()
    if sofa.data.color_attributes:
        sofa.data.color_attributes.active_color = sofa.data.color_attributes[0]
        sofa.data.color_attributes.render_color_index = 0
    vs = [v.co for v in sofa.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    report = {
        'asset': NAME, 'tris': tri_count(sofa), 'budget': '200-800 (Medium prop)',
        'parts': len(names), 'loose_parts': [names[i] for i in loose], 'intersections': hits,
        'aabb_min': [round(c, 4) for c in lo], 'aabb_max': [round(c, 4) for c in hi],
        'size_m': [round(c, 4) for c in (hi - lo)],
        'cloth_px_per_m': {'min': round(min(dens), 1), 'max': round(max(dens), 1)},
        'tris_by_slot': {m.name: sum(len(p.vertices) - 2 for p in sofa.data.polygons if p.material_index == i)
                         for i, m in enumerate(sofa.data.materials)},
    }
    # LODs: hand-built, switched in the scene at 10 m and 20 m (visibility_range)
    report['lods'] = {}
    for lvl, builder in ((1, build_lod1), (2, build_lod2)):
        _o, r = finish_lod(builder(), f'{NAME}_lod{lvl}')
        report['lods'][f'lod{lvl}'] = r
    glb = argv[argv.index('--glb') + 1] if '--glb' in argv else None
    if '--export' in argv:  # the game's glb: no images (the scene's material carries the texture)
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
