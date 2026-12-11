"""Street kit pass 5: rebuilds the newsbox and the mailbox, gives every street prop vertex-colour
base grime and hand-checked LODs, and exports the kit to game/assets/models/props/.

Run headless on the kit file (Blender 5.1, or the `bpy` 5.1 wheel):
    blender -b assets/blender/props/street_kit_pass4.blend --python assets/blender/props/props_pass5.py
    python assets/blender/props/props_pass5.py   # same, with the bpy module
Flags after `--`: --no-save (leave the .blend alone), --no-export, --report-only.

Conventions it keeps from pass 4 (game/assets/models/README.md): front faces Blender -Y (Godot +Z),
lowest point at z = 0, centred on x/y; body UVs are a box projection at 1 texture tile per metre
(128 px/m on a 128 px tile); one-off graphics sit on their own faces, UV'd onto the rects in
tools/texture_bake/prop_decal_layout.py, and those faces are sized from the same rects so every
decal lands at exactly 128 px/m.
"""
import math
import os
import sys

import bpy  # first: the bpy wheel only exposes bmesh/mathutils once bpy is loaded
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
import prop_decal_layout as layout  # noqa: E402

KIT_BLEND = os.path.join(HERE, 'street_kit_pass4.blend')
EXPORT_DIR = os.path.join(ROOT, 'game', 'assets', 'models', 'props')
TILE_M = 1.0  # body textures: one 128 px tile per metre

# Grime: darkening toward the ground and into corners, as a multiplier on the albedo (1 = clean).
# Values are perceptual (what the eye sees on the sRGB texture); bake_grime converts them to the
# linear multiplier Godot applies (vertex_color_is_srgb off), or 0.7 would only read as 0.85.
GRIME_ATTR = 'grime'
GRIME_HEIGHT_M = 0.45      # ground grime fades out by this height
GRIME_GROUND = 0.70        # multiplier right at the ground (before occlusion)
GRIME_AO_FLOOR = 0.60      # fully enclosed corners never go darker than this
GRIME_AO_RAYS = 64
GRIME_AO_DIST_M = 0.35
GRIME_MIN = 0.50

# LODs: decimation ratios for the props built in pass 4 (the newsbox and mailbox get hand-built
# LODs below). None = that LOD is skipped (the mesh is already below what the step would save).
# Each ratio was checked by eye in Godot (LOD0/1/2 side by side): collapse wrecks thin parts, so
# the bench and dumpster stop at LOD1 (their LOD2 lost legs and tilted the lid), and the pallet
# stack has none (collapse broke the boards apart at any ratio that saved real triangles).
LOD_RATIOS = {
    'prop_hydrant_a': (0.45, 0.22),
    'prop_trashcan_a': (0.35, 0.12),
    'prop_dumpster_a': (0.6, None),
    'prop_bench_a': (0.55, None),
    'prop_pallet_stack_a': (None, None),
    'prop_ac_unit_a': (None, None),
    'posts_rail': (0.5, None),
}

PROPS = ['prop_hydrant_a', 'prop_dumpster_a', 'prop_trashcan_a', 'prop_newsbox_a', 'prop_mailbox_a',
         'prop_bench_a', 'prop_fence_chainlink_a', 'prop_pallet_stack_a', 'prop_ac_unit_a']


# --------------------------------------------------------------------------------------------
# mesh building helpers

class Builder:
    """Collects quads/polys with a material slot and a UV mode, then writes one bmesh."""

    def __init__(self):
        self.faces = []  # (verts[Vector], mat_index, uv) where uv is 'box' or ('decal', rect)

    def poly(self, verts, mat=0, uv='box'):
        self.faces.append(([Vector(v) for v in verts], mat, uv))

    def box(self, x0, x1, y0, y1, z0, z1, mat=0, skip=(), decal=None):
        """Axis box; skip any of '-x +x -y +y -z +z'; decal = (side, mat, rect) puts a graphic on one side."""
        v = lambda x, y, z: (x, y, z)
        sides = {
            '-y': [v(x0, y0, z0), v(x1, y0, z0), v(x1, y0, z1), v(x0, y0, z1)],
            '+y': [v(x1, y1, z0), v(x0, y1, z0), v(x0, y1, z1), v(x1, y1, z1)],
            '-x': [v(x0, y1, z0), v(x0, y0, z0), v(x0, y0, z1), v(x0, y1, z1)],
            '+x': [v(x1, y0, z0), v(x1, y1, z0), v(x1, y1, z1), v(x1, y0, z1)],
            '+z': [v(x0, y0, z1), v(x1, y0, z1), v(x1, y1, z1), v(x0, y1, z1)],
            '-z': [v(x0, y1, z0), v(x1, y1, z0), v(x1, y0, z0), v(x0, y0, z0)],
        }
        for k, quad in sides.items():
            if k in skip:
                continue
            if decal and decal[0] == k:
                self.poly(quad, decal[1], ('decal', decal[2]))
            else:
                self.poly(quad, mat)

    def front_quad(self, x0, x1, z0, z1, y, mat, rect):
        """A decal quad facing -Y (the prop's front) at depth y."""
        self.poly([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], mat, ('decal', rect))

    def side_quad(self, sign, y0, y1, z0, z1, x, mat, rect):
        """A decal quad facing +X (sign 1) or -X (sign -1) at x."""
        if sign > 0:
            q = [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)]
        else:
            q = [(x, y1, z0), (x, y0, z0), (x, y0, z1), (x, y1, z1)]
        self.poly(q, mat, ('decal', rect))

    def prism(self, profile_xz, y0, y1, mat=0, caps=True):
        """Extrude a CCW (seen from -Y) XZ profile from y0 (front) to y1 (back)."""
        n = len(profile_xz)
        front = [Vector((x, y0, z)) for x, z in profile_xz]
        back = [Vector((x, y1, z)) for x, z in profile_xz]
        for i in range(n):
            j = (i + 1) % n
            self.poly([front[i], back[i], back[j], front[j]], mat)
        if caps:
            self.poly(front, mat)
            self.poly(back[::-1], mat)

    def to_mesh(self, name):
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new('UVMap')
        cache = {}

        def vert(co):
            key = tuple(round(c, 5) for c in co)
            if key not in cache:
                cache[key] = bm.verts.new(co)
            return cache[key]

        for verts, mat, uv in self.faces:
            try:
                f = bm.faces.new([vert(c) for c in verts])
            except ValueError:
                continue  # duplicate face (two pieces sharing a hidden side)
            f.material_index = mat
            f.normal_update()
            _set_uv(f, uv_layer, uv)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        return me


def _set_uv(face, uv_layer, uv):
    n = face.normal
    if uv == 'box':
        # snap to the dominant axis; u runs to the viewer's right so nothing reads mirrored
        ax = max(range(3), key=lambda i: abs(n[i]))
        s = 1.0 if n[ax] > 0 else -1.0
        for loop in face.loops:
            x, y, z = loop.vert.co
            u, v = {0: (y * s, z), 1: (-x * s, z), 2: (x, y * s)}[ax]
            loop[uv_layer].uv = (u / TILE_M, v / TILE_M)
        return
    _, rect = uv
    up = Vector((0, 0, 1))
    right = up.cross(n).normalized()
    upv = n.cross(right).normalized()
    pts = [(loop.vert.co.dot(right), loop.vert.co.dot(upv)) for loop in face.loops]
    r0, r1 = min(p[0] for p in pts), max(p[0] for p in pts)
    s0, s1 = min(p[1] for p in pts), max(p[1] for p in pts)
    u0, v0, u1, v1 = layout.uv_rect(rect)
    for loop, (r, s) in zip(face.loops, pts):
        loop[uv_layer].uv = (u0 + (r - r0) / (r1 - r0) * (u1 - u0), v0 + (s - s0) / (s1 - s0) * (v1 - v0))


# --------------------------------------------------------------------------------------------
# prop_newsbox_a: The Carver Ledger coin-op box on a pedestal
# 0.47 W x 0.46 D x 1.0 H. Slots: 0 body (red enamel), 1 masthead + coin plate, 2 window.

def _nb_dims():
    mw, mh = layout.size_m(layout.NEWSBOX_MASTHEAD)
    ww, wh = layout.size_m(layout.NEWSBOX_WINDOW)
    cw, ch = layout.size_m(layout.NEWSBOX_COIN)
    return mw, mh, ww, wh, cw, ch


def build_newsbox(lod=0):
    mw, mh, ww, wh, cw, ch = _nb_dims()
    b = Builder()
    CW, CD = 0.225, 0.19            # cabinet half width / half depth
    CZ0, CZ1 = 0.34, 0.97           # cabinet bottom / top (lid above)
    fy = -CD                         # cabinet front plane
    door_x0, door_z0, door_z1 = -0.21, 0.40, 0.83
    win_x0, win_z1 = -0.19, 0.81
    win_x1, win_z0 = win_x0 + ww, win_z1 - wh
    door_x1 = win_x1 + 0.028
    frame_y = fy - 0.012
    head_z0 = 0.845

    if lod < 2:
        b.box(-0.15, 0.15, -0.14, 0.14, 0.0, 0.025, skip=('-z',))             # bolted base plate
    b.box(-0.05, 0.05, -0.05, 0.05, 0.0 if lod == 2 else 0.025, CZ0, skip=('-z', '+z'))  # pedestal
    if lod == 0:
        c = 0.018  # chamfered vertical corners catch a highlight edge
        prof = [(-CW + c, -CD), (CW - c, -CD), (CW, -CD + c), (CW, CD - c),
                (CW - c, CD), (-CW + c, CD), (-CW, CD - c), (-CW, -CD + c)]
        for i in range(8):
            (xa, ya), (xb, yb) = prof[i], prof[(i + 1) % 8]
            b.poly([(xa, ya, CZ0), (xb, yb, CZ0), (xb, yb, CZ1), (xa, ya, CZ1)])
        b.poly([(x, y, CZ0) for x, y in reversed(prof)])
        b.box(-CW - 0.01, CW + 0.01, -CD - 0.012, CD + 0.01, CZ1, 1.0)         # cap, overhangs all round
    elif lod == 1:
        b.box(-CW, CW, -CD, CD, CZ0, CZ1, skip=('+z',))
        b.box(-CW - 0.01, CW + 0.01, -CD - 0.012, CD + 0.01, CZ1, 1.0, skip=('-z',))
    else:
        b.box(-CW, CW, -CD, CD, CZ0, 1.0)

    # masthead band above the door, 3 mm proud
    b.front_quad(-mw / 2, mw / 2, head_z0, head_z0 + mh, fy - 0.003, 1, layout.NEWSBOX_MASTHEAD)

    if lod == 0:
        # door: a frame of four rails 12 mm proud around the recessed window
        b.box(door_x0, win_x0, frame_y, fy, door_z0, door_z1, skip=('+y',))
        b.box(win_x1, door_x1, frame_y, fy, door_z0, door_z1, skip=('+y',))
        b.box(win_x0, win_x1, frame_y, fy, door_z0, win_z0, skip=('+y', '-x', '+x'))
        b.box(win_x0, win_x1, frame_y, fy, win_z1, door_z1, skip=('+y', '-x', '+x'))
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
        # pull handle on the bottom rail
        b.box(-0.10, 0.02, frame_y - 0.024, frame_y, 0.43, 0.452, skip=('+y',))
        # coin mechanism right of the door, plate facing front
        b.box(0.14, 0.14 + cw, fy - 0.042, fy, 0.64, 0.64 + ch, skip=('+y',),
              decal=('-y', 1, layout.NEWSBOX_COIN))
    elif lod == 1:
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
        b.box(0.14, 0.14 + cw, fy - 0.042, fy, 0.64, 0.64 + ch, skip=('+y', '-z'),
              decal=('-y', 1, layout.NEWSBOX_COIN))
    else:
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
    return b


# --------------------------------------------------------------------------------------------
# prop_mailbox_a: curbside collection box, arched top, four corner legs, pull-down chute
# 0.47 W x 0.55 D x 1.25 H. Slots: 0 body (postal blue), 1 wordmark + chute, 2 placard.

def build_mailbox(lod=0):
    b = Builder()
    W, D = 0.22, 0.26
    Z0 = {0: 0.16, 1: 0.16, 2: 0.10}[lod]
    SH, RISE = 0.95, 0.30
    segs = {0: 8, 1: 6, 2: 4}[lod]
    arch = [(W * math.cos(math.pi * i / segs), SH + RISE * math.sin(math.pi * i / segs)) for i in range(segs + 1)]
    profile = [(-W, Z0), (W, Z0)] + arch  # arch runs from (W, SH) over to (-W, SH)
    b.prism(profile, -D, D)

    if lod < 2:
        # corner legs: angle-iron brackets wrapping each corner, bolted up the body
        for sx in (-1, 1):
            for sy in (-1, 1):
                xa, xb = sorted((sx * 0.205, sx * 0.235))
                ya, yb = sorted((sy * 0.245, sy * 0.275))
                b.box(xa, xb, ya, yb, 0.0, 0.32, skip=('-z',) if lod == 0 else ('-z', '+z'))

    fy = -D
    cw, ch = layout.size_m(layout.MAILBOX_CHUTE)
    cz0, cz1 = 0.90, 0.90 + ch
    if lod == 0:
        # pull-down chute door, top edge further out than the bottom edge
        p0, p1 = 0.012, 0.04
        x0, x1 = -cw / 2, cw / 2
        fb0, fb1 = (x0, fy - p0, cz0), (x1, fy - p0, cz0)
        ft1, ft0 = (x1, fy - p1, cz1), (x0, fy - p1, cz1)
        b.poly([fb0, fb1, ft1, ft0], 1, ('decal', layout.MAILBOX_CHUTE))
        b.poly([(x0, fy, cz1), ft0, ft1, (x1, fy, cz1)])                      # top
        b.poly([(x0, fy, cz0), (x1, fy, cz0), fb1, fb0])                      # bottom
        b.poly([(x0, fy, cz0), fb0, ft0, (x0, fy, cz1)])                      # left
        b.poly([(x1, fy, cz0), (x1, fy, cz1), ft1, fb1])                      # right
        # handle lip across the top of the chute
        b.box(-0.11, 0.11, fy - 0.052, fy, cz1, cz1 + 0.022, skip=('+y',))
    else:
        b.front_quad(-cw / 2, cw / 2, cz0, cz1, fy - 0.01, 1, layout.MAILBOX_CHUTE)

    pw, ph = layout.size_m(layout.MAILBOX_PLACARD)
    if lod < 2:
        b.front_quad(-pw / 2, pw / 2, 0.74, 0.74 + ph, fy - 0.003, 2, layout.MAILBOX_PLACARD)
    sw, sh = layout.size_m(layout.MAILBOX_SIDE)
    for sx in (-1, 1):
        b.side_quad(sx, -sw / 2, sw / 2, 0.60, 0.60 + sh, sx * (W + 0.002), 1, layout.MAILBOX_SIDE)
    return b


# --------------------------------------------------------------------------------------------
# object plumbing

def _materials(name):
    return [m for m in bpy.data.objects[name].data.materials]


def _replace_object(name, builder_fn):
    """Swap the named object's mesh for a fresh build (keeps object, location and materials),
    then (re)make its _lod1/_lod2 siblings from the same builder."""
    obj = bpy.data.objects[name]
    mats = _materials(name)
    old = obj.data
    obj.data = builder_fn(0).to_mesh(name)
    for m in mats:
        obj.data.materials.append(m)
    bpy.data.meshes.remove(old)
    lods = []
    for lod in (1, 2):
        lods.append(_make_lod_object(obj, lod, builder_fn(lod).to_mesh(f'{name}_lod{lod}')))
    return obj, lods


def _lod_collection():
    col = bpy.data.collections.get('LODs')
    if col is None:
        col = bpy.data.collections.new('LODs')
        bpy.context.scene.collection.children.link(col)
    return col


def _make_lod_object(src, lod, mesh):
    name = f'{src.name}_lod{lod}'
    old = bpy.data.objects.get(name)
    if old is not None:
        bpy.data.objects.remove(old)
    if mesh.materials[:] == [] and src.data.materials:
        for m in src.data.materials:
            mesh.materials.append(m)
    o = bpy.data.objects.new(name, mesh)
    o.parent = src.parent
    o.matrix_world = src.matrix_world.copy()
    _lod_collection().objects.link(o)
    return o


def decimate_lod(src, ratio, lod):
    me = src.data.copy()
    me.name = 'tmp_dec'
    tmp = bpy.data.objects.new('tmp_dec', me)
    bpy.context.scene.collection.objects.link(tmp)
    mod = tmp.modifiers.new('dec', 'DECIMATE')
    mod.decimate_type = 'COLLAPSE'
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = tmp.evaluated_get(dg)
    new_me = bpy.data.meshes.new_from_object(ev, depsgraph=dg)
    bpy.data.objects.remove(tmp)
    bpy.data.meshes.remove(me)
    stale = bpy.data.meshes.get(f'{src.name}_lod{lod}')
    if stale is not None and stale.users == 0:
        bpy.data.meshes.remove(stale)
    new_me.name = f'{src.name}_lod{lod}'
    new_me.validate(clean_customdata=False)  # collapse can leave zero-area faces behind
    for i, m in enumerate(src.data.materials):
        if i >= len(new_me.materials):
            new_me.materials.append(m)
    return _make_lod_object(src, lod, new_me)


def tri_count(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


# --------------------------------------------------------------------------------------------
# grime

def _fib_hemisphere(n):
    """Cosine-weighted directions around +Z, deterministic (golden-angle spiral)."""
    dirs = []
    for i in range(n):
        r = math.sqrt((i + 0.5) / n)
        a = i * 2.399963229728653
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(max(0.0, 1 - r * r)))))
    return dirs


_HEMI = _fib_hemisphere(GRIME_AO_RAYS)


def bake_grime(objs, ground_z):
    """Per-corner grime multiplier from occlusion (the prop's own parts and the ground plane)
    and height above the ground, written as a linear float colour attribute. objs are the parts
    of one mesh; ground_z is the prop's ground contact height in world space."""
    world_tris = []
    verts = []
    for o in objs:
        me = o.data
        me.calc_loop_triangles()
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in me.vertices]
        world_tris += [tuple(base + i for i in t.vertices) for t in me.loop_triangles]
    bvh = BVHTree.FromPolygons(verts, world_tris)
    for o in objs:
        me = o.data
        attr = me.color_attributes.get(GRIME_ATTR) or me.color_attributes.new(GRIME_ATTR, 'FLOAT_COLOR', 'CORNER')
        me.color_attributes.active_color = attr
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        nmat = o.matrix_world.to_3x3().inverted().transposed()
        for poly in me.polygons:
            n = (nmat @ poly.normal).normalized()
            t = n.orthogonal().normalized()
            bt = n.cross(t)
            for li in poly.loop_indices:
                p = o.matrix_world @ me.vertices[me.loops[li].vertex_index].co
                # sample a hair inside the face so corner verts don't see the neighbouring face edge-on
                inward = (o.matrix_world @ poly.center - p)
                origin = p + inward * 0.08 + n * 0.004
                occ = 0.0
                for d in _HEMI:
                    ray = (t * d.x + bt * d.y + n * d.z).normalized()
                    hit = bvh.ray_cast(origin, ray, GRIME_AO_DIST_M)
                    dist = hit[3] if hit[0] is not None else None
                    if ray.z < -1e-4:
                        tg = (origin.z - ground_z) / -ray.z
                        if tg < GRIME_AO_DIST_M and (dist is None or tg < dist):
                            dist = tg
                    if dist is not None:
                        occ += 1.0 - dist / GRIME_AO_DIST_M
                ao = 1.0 - occ / len(_HEMI)
                h = min(max((p.z - ground_z) / GRIME_HEIGHT_M, 0.0), 1.0)
                height = GRIME_GROUND + (1.0 - GRIME_GROUND) * (h * h * (3 - 2 * h))
                g = max(GRIME_MIN, (GRIME_AO_FLOOR + (1 - GRIME_AO_FLOOR) * ao) * height)
                g = g ** 2.2
                attr.data[li].color = (g, g, g * 0.94, 1.0)  # a touch warm: street dirt, not soot


# --------------------------------------------------------------------------------------------
# export

def prop_parts(name):
    """The objects that make up one prop's LOD0, and its LOD objects (pairs), for grime and export."""
    o = bpy.data.objects[name]
    if o.type == 'EMPTY':
        return list(o.children)
    return [o]


def lods_of(obj):
    return [bpy.data.objects[f'{obj.name}_lod{i}'] for i in (1, 2) if f'{obj.name}_lod{i}' in bpy.data.objects]


def export_prop(name):
    root = bpy.data.objects[name]
    saved = root.location.copy()
    root.location = (0.0, 0.0, 0.0)
    for o in [root] + list(root.children):
        for lod in lods_of(o):
            if lod.parent is None:
                lod.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    sel = [root] + list(root.children)
    sel += [l for o in sel for l in lods_of(o)]
    for o in sel:
        o.hide_set(False)
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(EXPORT_DIR, f'{name}.glb'), export_format='GLB', use_selection=True,
        export_yup=True, export_apply=True, export_image_format='NONE', export_materials='EXPORT',
        export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False,
        export_cameras=False, export_lights=False)
    root.location = saved
    for o in [root] + list(root.children):
        for lod in lods_of(o):
            if lod.parent is None:
                lod.location = saved
    bpy.context.view_layer.update()


def main(argv):
    if not bpy.data.filepath:
        bpy.ops.wm.open_mainfile(filepath=KIT_BLEND)
    report_only = '--report-only' in argv
    if not report_only:
        _replace_object('prop_newsbox_a', build_newsbox)
        _replace_object('prop_mailbox_a', build_mailbox)
        for name, (r1, r2) in LOD_RATIOS.items():
            src = bpy.data.objects[name]
            for lod, r in ((1, r1), (2, r2)):
                stale = bpy.data.objects.get(f'{name}_lod{lod}')
                if stale is not None:
                    bpy.data.objects.remove(stale)
                if r is not None:
                    decimate_lod(src, r, lod)
        for name in PROPS:
            ground_z = bpy.data.objects[name].matrix_world.translation.z
            for p in prop_parts(name):
                for o in [p] + lods_of(p):
                    bake_grime([o], ground_z)
    for name in PROPS:
        for p in prop_parts(name):
            row = [p] + lods_of(p)
            dims = tuple(round(v, 3) for v in p.dimensions)
            print(f'{p.name:28s} tris ' + ' / '.join(str(tri_count(o)) for o in row) + f'  dims {dims}')
    if report_only:
        return
    if '--no-export' not in argv:
        os.makedirs(EXPORT_DIR, exist_ok=True)
        for name in PROPS:
            export_prop(name)
    if '--no-save' not in argv:
        bpy.ops.wm.save_mainfile(filepath=KIT_BLEND, compress=True)


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:])
