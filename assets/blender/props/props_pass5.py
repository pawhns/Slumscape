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

# LODs: decimation ratios for the props built in pass 4 (the newsbox, mailbox and AC unit get
# hand-built LODs below). None = that LOD is skipped (the mesh is already below what the step would save).
# Each ratio was checked by eye in Godot (LOD0/1/2 side by side): collapse wrecks thin parts, so
# the bench and dumpster stop at LOD1 (their LOD2 lost legs and tilted the lid), and the pallet
# stack has none (collapse broke the boards apart at any ratio that saved real triangles).
LOD_RATIOS = {
    'prop_hydrant_a': (0.45, 0.22),
    'prop_trashcan_a': (0.35, 0.12),
    'prop_dumpster_a': (0.6, None),
    'prop_bench_a': (0.55, None),
    'prop_pallet_stack_a': (None, None),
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

    def poly(self, verts, mat=0, uv='box', hint=None):
        """hint: a rough outward direction; the winding is flipped to face it, for pieces whose
        corner order is easier to write than to wind."""
        vs = [Vector(v) for v in verts]
        if hint is not None:
            n = Vector()
            for i, v in enumerate(vs):  # Newell normal
                w = vs[(i + 1) % len(vs)]
                n += Vector(((v.y - w.y) * (v.z + w.z), (v.z - w.z) * (v.x + w.x), (v.x - w.x) * (v.y + w.y)))
            if n.dot(Vector(hint)) < 0:
                vs.reverse()
        self.faces.append((vs, mat, uv))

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
        """Extrude a CCW (seen from -Y) XZ profile from y0 (front) to y1 (back). caps: True, False,
        'front' or 'back' (skip a cap that would sit hidden inside another part)."""
        n = len(profile_xz)
        front = [Vector((x, y0, z)) for x, z in profile_xz]
        back = [Vector((x, y1, z)) for x, z in profile_xz]
        for i in range(n):
            j = (i + 1) % n
            self.poly([front[i], back[i], back[j], front[j]], mat)
        if caps in (True, 'front'):
            self.poly(front, mat)
        if caps in (True, 'back'):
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
    rect = uv[1]
    size = uv[2] if len(uv) > 2 else (layout.SIZE, layout.SIZE)  # wide decals pass their image size
    up = Vector((0, 0, 1))
    right = up.cross(n).normalized()
    upv = n.cross(right).normalized()
    pts = [(loop.vert.co.dot(right), loop.vert.co.dot(upv)) for loop in face.loops]
    r0, r1 = min(p[0] for p in pts), max(p[0] for p in pts)
    s0, s1 = min(p[1] for p in pts), max(p[1] for p in pts)
    u0, v0, u1, v1 = layout.uv_rect(rect, size)
    for loop, (r, s) in zip(face.loops, pts):
        loop[uv_layer].uv = (u0 + (r - r0) / (r1 - r0) * (u1 - u0), v0 + (s - s0) / (s1 - s0) * (v1 - v0))


# --------------------------------------------------------------------------------------------
# prop_newsbox_a: The Carver Ledger coin-op box on a pedestal (round 2)
# Reference: a K-Jack style steel vending rack bolted to the sidewalk, as on 2003 New York
# corners: sloped lid, framed pull-down door with a window, coin mechanism and coin return
# on the right, a pull handle and a hinge on the door, the paper's name above the door and on
# both sides, a square post with a mounting plate, and a base plate held by four anchor bolts.
# 0.47 W x 0.45 D x 1.0 H. Slots: 0 body (red enamel), 1 masthead, side plates and coin plate,
# 2 window.

def build_newsbox(lod=0):
    mw, mh = layout.size_m(layout.NEWSBOX_MASTHEAD)
    ww, wh = layout.size_m(layout.NEWSBOX_WINDOW)
    cw, ch = layout.size_m(layout.NEWSBOX_COIN)
    sw, sh = layout.size_m(layout.NEWSBOX_SIDE)
    b = Builder()
    CW, CD = 0.225, 0.19             # cabinet half width / half depth
    CZ0, CZ1 = 0.36, 0.92            # cabinet bottom / where the sloped lid starts
    fy = -CD                          # cabinet front plane
    frame_y = fy - 0.012              # door face, 12 mm proud of the cabinet
    door_x0, door_x1 = -0.205, 0.13
    win_x0 = -0.185
    win_x1 = win_x0 + ww
    door_z0, win_z0 = 0.40, 0.445
    win_z1 = win_z0 + wh
    door_z1 = win_z1 + 0.02
    head_z0 = door_z1 + 0.006

    # base plate and pedestal
    if lod < 2:
        b.box(-0.16, 0.16, -0.15, 0.15, 0.0, 0.02, skip=('-z',))
    if lod == 0:
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * 0.12, sy * 0.11
                b.box(x - 0.012, x + 0.012, y - 0.012, y + 0.012, 0.02, 0.034, skip=('-z',))  # anchor bolt
        b.box(-0.09, 0.09, -0.09, 0.09, CZ0 - 0.018, CZ0, skip=('+z',))  # mounting plate under the cabinet
    b.box(-0.045, 0.045, -0.045, 0.045, 0.0 if lod == 2 else 0.02, CZ0 - (0.018 if lod == 0 else 0.0),
          skip=('-z', '+z'))

    # cabinet
    if lod == 0:
        c = 0.018  # chamfered vertical corners catch a highlight edge
        prof = [(-CW + c, -CD), (CW - c, -CD), (CW, -CD + c), (CW, CD - c),
                (CW - c, CD), (-CW + c, CD), (-CW, CD - c), (-CW, -CD + c)]
        for i in range(8):
            (xa, ya), (xb, yb) = prof[i], prof[(i + 1) % 8]
            b.poly([(xa, ya, CZ0), (xb, yb, CZ0), (xb, yb, CZ1), (xa, ya, CZ1)])
        b.poly([(x, y, CZ0) for x, y in reversed(prof)])
    else:
        b.box(-CW, CW, -CD, CD, CZ0, CZ1, skip=('+z',))

    # sloped lid: low at the front so the box leans toward the reader, overhanging all round
    LX = CW + 0.012
    lid = [(-CD - 0.014, CZ1), (-CD - 0.014, CZ1 + 0.035), (CD + 0.01, 1.0), (CD + 0.01, CZ1)]  # (y, z)
    l0 = [(-LX, y, z) for y, z in lid]
    l1 = [(LX, y, z) for y, z in lid]
    hints = [(0, -1, 0), (0, -0.3, 1), (0, 1, 0), (0, 0, -1)]
    for i in range(4):
        j = (i + 1) % 4
        if lod > 0 and i == 3:
            continue  # underside of the lid
        b.poly([l0[i], l1[i], l1[j], l0[j]], hint=hints[i])
    b.poly(l0, hint=(-1, 0, 0))
    b.poly(l1, hint=(1, 0, 0))

    # masthead above the door, 3 mm proud
    b.front_quad(-mw / 2, mw / 2, head_z0, head_z0 + mh, fy - 0.003, 1, layout.NEWSBOX_MASTHEAD)
    if lod < 2:
        for sx in (-1, 1):  # the name again on both sides, where people queue at the box
            b.side_quad(sx, -sw / 2, sw / 2, 0.76, 0.76 + sh, sx * (CW + 0.002), 1, layout.NEWSBOX_SIDE)

    if lod == 0:
        # door: four rails around the recessed window
        b.box(door_x0, win_x0, frame_y, fy, door_z0, door_z1, skip=('+y',))
        b.box(win_x1, door_x1, frame_y, fy, door_z0, door_z1, skip=('+y',))
        b.box(win_x0, win_x1, frame_y, fy, door_z0, win_z0, skip=('+y', '-x', '+x'))
        b.box(win_x0, win_x1, frame_y, fy, win_z1, door_z1, skip=('+y', '-x', '+x'))
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
        # hinge rod along the door's foot
        b.box(door_x0 + 0.01, door_x1 - 0.01, frame_y - 0.012, frame_y, door_z0 - 0.012, door_z0 + 0.004,
              skip=('+y',))
        # U pull handle on the bottom rail: two standoffs and a grip bar
        hx0, hx1, hz0, hz1 = -0.08, 0.04, 0.412, 0.43
        b.box(hx0, hx0 + 0.012, frame_y - 0.026, frame_y, hz0, hz1, skip=('+y',))
        b.box(hx1 - 0.012, hx1, frame_y - 0.026, frame_y, hz0, hz1, skip=('+y',))
        b.box(hx0, hx1, frame_y - 0.036, frame_y - 0.026, hz0, hz1, skip=('+y',))
        # coin mechanism with its plate, and the coin return cup under it
        b.box(0.14, 0.14 + cw, fy - 0.045, fy, 0.62, 0.62 + ch, skip=('+y',),
              decal=('-y', 1, layout.NEWSBOX_COIN))
        b.box(0.15, 0.20, fy - 0.03, fy, 0.56, 0.595, skip=('+y',))
    elif lod == 1:
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
        b.box(0.14, 0.14 + cw, fy - 0.045, fy, 0.62, 0.62 + ch, skip=('+y', '-z'),
              decal=('-y', 1, layout.NEWSBOX_COIN))
        b.box(-0.08, 0.04, frame_y - 0.03, fy, 0.412, 0.43, skip=('+y', '-z', '+z'))
    else:
        b.front_quad(win_x0, win_x1, win_z0, win_z1, fy - 0.004, 2, layout.NEWSBOX_WINDOW)
    return b


# --------------------------------------------------------------------------------------------
# prop_mailbox_a: curbside collection box (round 2)
# Reference: the 2003 USPS standard collection box (about 0.5 W x 0.56 D x 1.27 H): a sheet
# body with an arched top wrapped between flat front and back panels, whose rolled flanges show
# as a lip around the sides and the arch; four angle-iron legs with bolted foot plates; the
# pull-down chute high on the front with its handle lip; a locked access door below it; the
# collection-times plate between them; the wordmark on both sides.
# 0.47 W x 0.6 D x 1.25 H. Slots: 0 body (postal blue), 1 wordmark and chute, 2 placard.

def _arch_profile(w, z0, shoulder, rise, segs):
    """Tombstone outline seen from the front: flat sides from z0 up to shoulder, then an arch."""
    arch = [(w * math.cos(math.pi * i / segs), shoulder + rise * math.sin(math.pi * i / segs))
            for i in range(segs + 1)]
    return [(-w, z0), (w, z0)] + arch


def build_mailbox(lod=0):
    b = Builder()
    W, D = 0.21, 0.25                 # body half width / half depth between the flanges
    FW, FD = 0.008, 0.02              # flange: how far it stands out, and its depth
    Z0 = {0: 0.16, 1: 0.16, 2: 0.10}[lod]
    SH, RISE = 0.95, 0.29
    segs = {0: 8, 1: 6, 2: 4}[lod]
    body = _arch_profile(W, Z0, SH, RISE, segs)
    if lod < 2:
        b.prism(body, -D, D, caps=False)
        flange = _arch_profile(W + FW, Z0, SH, RISE + FW, segs)
        b.prism(flange, -D - FD, -D)      # front panel and its rolled lip (inner cap closes the lip)
        b.prism(flange, D, D + FD)        # back panel
    else:
        b.prism(_arch_profile(W + FW, Z0, SH, RISE + FW, segs), -D - FD, D + FD)
    fy = -D - FD                          # the front face

    if lod < 2:
        # angle-iron legs at the corners: a plate facing front/back and one facing the side,
        # each with a foot plate bolted to the sidewalk
        for sx in (-1, 1):
            for sy in (-1, 1):
                ox, oy = sx * (W + FW + 0.004), sy * (D + FD + 0.004)  # outer corner
                x_in = ox - sx * 0.045
                y_in = oy - sy * 0.045
                t = 0.008
                xa, xb = sorted((ox, x_in))
                ya, yb = sorted((oy, oy - sy * t))
                b.box(xa, xb, ya, yb, 0.0 if lod else 0.008, 0.32, skip=('-z',))
                xa, xb = sorted((ox, ox - sx * t))
                ya, yb = sorted((oy - sy * t, y_in))
                b.box(xa, xb, ya, yb, 0.0 if lod else 0.008, 0.32, skip=('-z',))
                if lod == 0:
                    fxa, fxb = sorted((ox + sx * 0.012, x_in - sx * 0.012))
                    fya, fyb = sorted((oy + sy * 0.012, y_in - sy * 0.012))
                    b.box(fxa, fxb, fya, fyb, 0.0, 0.008, skip=('-z',))

    cw, ch = layout.size_m(layout.MAILBOX_CHUTE)
    cz0, cz1 = 0.86, 0.86 + ch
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
        # access door under the placard, with its lock
        b.box(-0.15, 0.15, fy - 0.006, fy, 0.24, 0.6, skip=('+y',))
        b.box(0.095, 0.125, fy - 0.02, fy - 0.006, 0.53, 0.575, skip=('+y',))
    else:
        b.front_quad(-cw / 2, cw / 2, cz0, cz1, fy - 0.01, 1, layout.MAILBOX_CHUTE)

    pw, ph = layout.size_m(layout.MAILBOX_PLACARD)
    if lod < 2:
        b.front_quad(-pw / 2, pw / 2, 0.68, 0.68 + ph, fy - 0.003, 2, layout.MAILBOX_PLACARD)
    sw, sh = layout.size_m(layout.MAILBOX_SIDE)
    side_x = (W if lod < 2 else W + FW) + 0.002
    for sx in (-1, 1):
        b.side_quad(sx, -sw / 2, sw / 2, 0.60, 0.60 + sh, sx * side_x, 1, layout.MAILBOX_SIDE)
    return b


# --------------------------------------------------------------------------------------------
# prop_ac_unit_a: through-the-window air conditioner, the part that hangs outside (round 2)
# Reference: a 2003 window unit as seen from the street: a beige sheet-steel case, the
# condenser coil behind a guard of horizontal bars on the outside face, rows of stamped
# louvres on both sides, a drip spout, and two support rails under it. Everything stays inside
# the route kit's 0.7 x 0.6 x 0.5 m step box (route_kit_tuning.ac_unit_size), top kept flat to
# stand on. The outside face is the prop's front (-Y here, +Z in Godot), the side the placer
# turns to the street. Slots: 0 body (beige steel), 1 coil and rating sticker.

def build_ac_unit(lod=0):
    b = Builder()
    W, D, H = 0.34, 0.25, 0.6        # case; the side louvres stand out to 0.349
    Z0 = 0.04                          # case bottom; the support rails sit under it
    fy = -D
    if lod < 2:
        for sx in (-1, 1):
            x = sx * 0.26
            b.box(x - 0.025, x + 0.025, -D + 0.02, D, 0.0, Z0, skip=('+z',))
    zb = 0.0 if lod == 2 else Z0
    if lod == 0:
        IN = 0.035                      # depth of the coil behind the front bezel
        cw, ch = layout.size_m(layout.AC_COIL)
        cz = (zb + H) / 2
        ox0, ox1, oz0, oz1 = -cw / 2, cw / 2, cz - ch / 2, cz + ch / 2  # the opening is the coil
        # case: top, bottom, back and two sides; front is a bezel ring around the coil opening
        b.box(-W, W, -D, D, zb, H, skip=('-y',))
        b.poly([(-W, fy, zb), (W, fy, zb), (W, fy, oz0), (-W, fy, oz0)])
        b.poly([(-W, fy, oz1), (W, fy, oz1), (W, fy, H), (-W, fy, H)])
        b.poly([(-W, fy, oz0), (ox0, fy, oz0), (ox0, fy, oz1), (-W, fy, oz1)])
        b.poly([(ox1, fy, oz0), (W, fy, oz0), (W, fy, oz1), (ox1, fy, oz1)])
        # the opening's inner walls, then the coil at the back of the recess
        b.poly([(ox0, fy, oz0), (ox0, fy + IN, oz0), (ox0, fy + IN, oz1), (ox0, fy, oz1)])
        b.poly([(ox1, fy, oz0), (ox1, fy, oz1), (ox1, fy + IN, oz1), (ox1, fy + IN, oz0)])
        b.poly([(ox0, fy, oz0), (ox1, fy, oz0), (ox1, fy + IN, oz0), (ox0, fy + IN, oz0)])
        b.poly([(ox0, fy, oz1), (ox0, fy + IN, oz1), (ox1, fy + IN, oz1), (ox1, fy, oz1)])
        b.front_quad(ox0, ox1, oz0, oz1, fy + IN, 1, layout.AC_COIL)
        # guard bars across the opening, set back 5 mm from the bezel face
        n_bars = 6
        for i in range(n_bars):
            z = oz0 + (oz1 - oz0) * (i + 0.5) / n_bars
            b.box(ox0, ox1, fy + 0.005, fy + 0.017, z - 0.007, z + 0.007, skip=('+y', '-x', '+x'))
        # stamped louvres on both sides: 2 columns x 4 rows of hoods leaning out 9 mm, open
        # underneath (the slot reads dark from the grime bake's occlusion)
        for sx in (-1, 1):
            x, xo = sx * W, sx * (W + 0.009)
            for col in range(2):
                y0 = -0.17 + col * 0.18
                y1 = y0 + 0.14
                for row in range(4):
                    z0 = 0.2 + row * 0.085
                    z1, zl = z0 + 0.045, z0 + 0.012
                    b.poly([(x, y0, z1), (xo, y0, zl), (xo, y1, zl), (x, y1, z1)], hint=(sx, 0, 1))
                    b.poly([(xo, y0, zl), (xo, y0, z0), (xo, y1, z0), (xo, y1, zl)], hint=(sx, 0, 0))
                    b.poly([(x, y0, z1), (x, y0, z0), (xo, y0, z0), (xo, y0, zl)], hint=(0, -1, 0))
                    b.poly([(x, y1, z1), (xo, y1, zl), (xo, y1, z0), (x, y1, z0)], hint=(0, 1, 0))
        # drip spout under the front edge, rating sticker on the right side
        b.box(0.22, 0.25, fy, fy + 0.03, Z0 - 0.025, Z0, skip=('+z',))
        stw, sth = layout.size_m(layout.AC_STICKER)
        b.side_quad(1, 0.16, 0.16 + stw, 0.48, 0.48 + sth, W + 0.002, 1, layout.AC_STICKER)
    else:
        b.box(-W, W, -D, D, zb, H, skip=('-y',))
        b.poly([(-W, fy, zb), (W, fy, zb), (W, fy, H), (-W, fy, H)])
        cw, ch = layout.size_m(layout.AC_COIL)
        b.front_quad(-cw / 2, cw / 2, (zb + H) / 2 - ch / 2, (zb + H) / 2 + ch / 2, fy - 0.003, 1,
                     layout.AC_COIL)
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
        _replace_object('prop_ac_unit_a', build_ac_unit)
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
