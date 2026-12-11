"""Phase 3B pass 3, facade kit: bld_mercer_rowhouse_a, a three-storey brick rowhouse front in three
stackable modules (ground floor with stoop, upper floor, cornice). Reference: the c. 1900 brick
rowhouses of the South Bronx and Brooklyn, 23 ft (7.0 m) wide, three window bays, raised parlour
floor over a stone basement, stoop with stone cheek walls and iron railings, double-hung sash
windows with stone lintels and sills, pressed-metal bracketed cornice.

Run headless (Blender 5.1, or the `bpy` 5.1 wheel):
    blender -b --python assets/blender/buildings/rowhouse_kit.py
    python assets/blender/buildings/rowhouse_kit.py
Flags after `--`: --no-export, --no-save.

Conventions (game/assets/models/README.md): the front faces Blender -Y (Godot +Z). Each module's
origin is the bottom centre of its front wall plane, which sits on the lot's building line; the
stoop and every trim piece project toward -Y. Sizes come from WorldBuildTuning: rowhouse_width_m
7.0, ground_floor_h 3.5, upper_floor_h 3.2. Brick and stone UVs are a world box projection at
64 px/m (a 256 px tile per 4 m, as the whitebox walls); metal 64 px/m on its 128 px tile; the door
and window pieces map onto rects of door_wood.png and window_frame.png. Material slots are named
for what the district recipes swap: body (brick), stone (trim, base, stoop), metal (cornice,
railings, bars, downspout), door, window, cornice (pressed metal).
"""
import json
import math
import os
import sys

import bpy  # first: the bpy wheel only exposes bmesh/mathutils once bpy is loaded
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
EXPORT_DIR = os.path.join(ROOT, 'game', 'assets', 'models', 'buildings')
BLEND = os.path.join(HERE, 'rowhouse_kit.blend')
REPORT = os.path.join(HERE, 'rowhouse_kit_report.json')

NAME = 'bld_mercer_rowhouse_a'
W = 7.0           # WorldBuildTuning.rowhouse_width_m
GROUND_H = 3.5    # ground_floor_h
UPPER_H = 3.2     # upper_floor_h
CORNICE_H = 1.2
HX = W / 2

MATS = ['body', 'stone', 'metal', 'door', 'window', 'cornice']
TILE_M = {'body': 4.0, 'stone': 4.0, 'metal': 2.0, 'cornice': 2.0}  # metres per texture tile (64 px/m)

# Rects in the 128 px window_frame.png (x0, y0, x1, y1 in px, y down): a glass pane with its glare
# stroke, and a flat run of the cream frame paint.
GLASS_PX = [(12, 12, 60, 102), (69, 12, 116, 102)]
CREAM_PX = (24, 110, 104, 124)


class Builder:
    """One module: a bmesh plus the AABB of every part, for the floating-part count."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new('UVMap')
        self.parts = []

    def _face(self, pts, mat, mode, want=None):
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        f.normal_update()
        if want is not None and f.normal.dot(Vector(want)) < 0:
            f.normal_flip()
        f.material_index = MATS.index(mat)
        self._uv(f, mat, mode)
        return f

    def _uv(self, f, mat, mode):
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]
        cos = [l.vert.co for l in f.loops]
        if mode == 'box':
            s = TILE_M[mat]
            for l in f.loops:
                l[self.uv].uv = (l.vert.co[a] / s, l.vert.co[b] / s)
        elif mode in ('glass0', 'glass1', 'door'):
            if mode == 'door':
                r = (0, 0, 128, 256, 128, 256)
            else:
                g = GLASS_PX[int(mode[-1])]
                r = (*g, 128, 128)
            us = [c[a] for c in cos]
            vs = [c[b] for c in cos]
            u0, u1, v0, v1 = min(us), max(us), min(vs), max(vs)
            flip = n[ax] > 0 and ax == 1  # a face looking +Y (into the house) reads mirrored
            for l in f.loops:
                fu = (l.vert.co[a] - u0) / max(u1 - u0, 1e-6)
                fv = (l.vert.co[b] - v0) / max(v1 - v0, 1e-6)
                if flip:
                    fu = 1 - fu
                px = r[0] + fu * (r[2] - r[0])
                py = r[3] - fv * (r[3] - r[1])
                l[self.uv].uv = (px / r[4], 1 - py / r[5])
        elif mode == 'cream':
            x0, y0, x1, y1 = CREAM_PX
            for l in f.loops:
                l[self.uv].uv = ((x0 + (x1 - x0) * (0.2 + 0.6 * ((l.vert.co[a] * 0.37) % 1.0))) / 128,
                                 1 - (y0 + (y1 - y0) * (0.3 + 0.4 * ((l.vert.co[b] * 0.37) % 1.0))) / 128)

    def quad(self, pts, mat, want, mode='box'):
        self._face(pts, mat, mode, want)

    def box(self, x0, x1, y0, y1, z0, z1, mat, mode='box', skip=(), part=True, modes=None):
        """Axis-aligned box. skip: faces to leave out ('-x' '+x' '-y' '+y' '-z' '+z'), the hidden ones.
        modes: per-face UV mode overrides, e.g. {'-y': 'door'}."""
        modes = modes or {}
        P = lambda x, y, z: (x, y, z)
        faces = {
            '-y': ([P(x0, y0, z0), P(x1, y0, z0), P(x1, y0, z1), P(x0, y0, z1)], (0, -1, 0)),
            '+y': ([P(x1, y1, z0), P(x0, y1, z0), P(x0, y1, z1), P(x1, y1, z1)], (0, 1, 0)),
            '-x': ([P(x0, y1, z0), P(x0, y0, z0), P(x0, y0, z1), P(x0, y1, z1)], (-1, 0, 0)),
            '+x': ([P(x1, y0, z0), P(x1, y1, z0), P(x1, y1, z1), P(x1, y0, z1)], (1, 0, 0)),
            '-z': ([P(x0, y1, z0), P(x1, y1, z0), P(x1, y0, z0), P(x0, y0, z0)], (0, 0, -1)),
            '+z': ([P(x0, y0, z1), P(x1, y0, z1), P(x1, y1, z1), P(x0, y1, z1)], (0, 0, 1)),
        }
        for k, (pts, n) in faces.items():
            if k not in skip:
                self._face(pts, mat, modes.get(k, mode), n)
        if part:
            self.parts.append(((x0, y0, z0), (x1, y1, z1)))

    def prism_x(self, x0, x1, profile, mat, mode='box', skip_edges=()):
        """Extrude a (y, z) profile polygon (counter-clockwise seen from +X) from x0 to x1.
        skip_edges: indices of profile edges whose side face is hidden (against the wall)."""
        a = [(x0, y, z) for y, z in profile]
        b = [(x1, y, z) for y, z in profile]
        self._face(list(reversed(a)), mat, mode, (-1, 0, 0))
        self._face(b, mat, mode, (1, 0, 0))
        n = len(profile)
        cy = sum(p[0] for p in profile) / n
        cz = sum(p[1] for p in profile) / n
        for i in range(n):
            if i in skip_edges:
                continue
            j = (i + 1) % n
            (y0, z0), (y1, z1) = profile[i], profile[j]
            out = Vector((0, z1 - z0, -(y1 - y0)))
            mid = Vector((0, (y0 + y1) / 2 - cy, (z0 + z1) / 2 - cz))
            if out.dot(mid) < 0:
                out = -out
            self._face([a[i], a[j], b[j], b[i]], mat, mode, tuple(out))
        ys = [p[0] for p in profile]
        zs = [p[1] for p in profile]
        self.parts.append(((x0, min(ys), min(zs)), (x1, max(ys), max(zs))))

    def beam(self, p0, p1, w, mat, mode='box'):
        """Square bar of side w from p0 to p1 (any direction in the YZ plane or vertical)."""
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0).normalized()
        side = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
        u = d.cross(side).normalized() * (w / 2)
        v = d.cross(u).normalized() * (w / 2)
        c = [p0 + u + v, p0 - u + v, p0 - u - v, p0 + u - v]
        e = [p1 + u + v, p1 - u + v, p1 - u - v, p1 + u - v]
        mid = (p0 + p1) / 2
        for i in range(4):
            j = (i + 1) % 4
            fc = (c[i] + c[j] + e[i] + e[j]) / 4
            self._face([c[i], c[j], e[j], e[i]], mat, mode, tuple(fc - mid))
        self._face(list(reversed(c)), mat, mode, tuple(-d))
        self._face(e, mat, mode, tuple(d))
        lo = [min(p0[i], p1[i]) - w / 2 for i in range(3)]
        hi = [max(p0[i], p1[i]) + w / 2 for i in range(3)]
        self.parts.append((tuple(lo), tuple(hi)))

    def wall(self, x0, x1, z0, z1, y, holes, mat='body', want=(0, -1, 0)):
        """Flat wall face at depth y with rectangular holes (x0, x1, z0, z1), cut on a grid."""
        xs = sorted({x0, x1, *[h[0] for h in holes], *[h[1] for h in holes]})
        zs = sorted({z0, z1, *[h[2] for h in holes], *[h[3] for h in holes]})
        xs = [x for x in xs if x0 <= x <= x1]
        zs = [z for z in zs if z0 <= z <= z1]
        for i in range(len(xs) - 1):
            for k in range(len(zs) - 1):
                cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[k] + zs[k + 1]) / 2
                if any(h[0] < cx < h[1] and h[2] < cz < h[3] for h in holes):
                    continue
                self.quad([(xs[i], y, zs[k]), (xs[i + 1], y, zs[k]), (xs[i + 1], y, zs[k + 1]),
                           (xs[i], y, zs[k + 1])], mat, want)
        self.parts.append(((x0, y, z0), (x1, y, z1)))

    def reveal(self, x0, x1, z0, z1, y0, y1, mat='body', bottom=True):
        """The four inner faces of an opening, from the wall face y0 back to y1."""
        self.quad([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], mat, (1, 0, 0))
        self.quad([(x1, y1, z0), (x1, y0, z0), (x1, y0, z1), (x1, y1, z1)], mat, (-1, 0, 0))
        self.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], mat, (0, 0, -1))
        if bottom:
            self.quad([(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], mat, (0, 0, 1))
        self.parts.append(((x0, y0, z0), (x1, y1, z1)))

    def mesh(self):
        me = bpy.data.meshes.new(self.name + '_mesh')
        self.bm.to_mesh(me)
        self.bm.free()
        for m in MATS:
            me.materials.append(material(m))
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def material(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m


# ---- pieces ----------------------------------------------------------------------------------

def sash_window(b, cx, z0, w, h, depth=0.16, pane=0, lintel=True, sill=True, keystone=True):
    """Double-hung 2-over-2 sash in a brick reveal: frame, upper sash outside, lower sash inside,
    one muntin per sash, cast-stone lintel with keystone and a projecting sill."""
    x0, x1, z1 = cx - w / 2, cx + w / 2, z0 + h
    b.reveal(x0, x1, z0, z1, 0.0, depth, bottom=not sill)
    fw, fd = 0.06, 0.10        # frame width, how far the frame stands proud of the back of the reveal
    yb = depth                  # the frame sits against the back of the reveal
    # frame: jambs, head, sub-sill
    b.box(x0, x0 + fw, yb - fd, yb, z0, z1, 'window', 'cream', skip=('+y', '-x', '-z', '+z'))
    b.box(x1 - fw, x1, yb - fd, yb, z0, z1, 'window', 'cream', skip=('+y', '+x', '-z', '+z'))
    b.box(x0 + fw, x1 - fw, yb - fd, yb, z1 - fw, z1, 'window', 'cream', skip=('+y', '+z', '-x', '+x'))
    b.box(x0 + fw, x1 - fw, yb - fd, yb, z0, z0 + 0.05, 'window', 'cream', skip=('+y', '-z', '-x', '+x'))
    ix0, ix1, iz0, iz1 = x0 + fw, x1 - fw, z0 + 0.05, z1 - fw
    mid = (iz0 + iz1) / 2
    sw, rw = 0.045, 0.04       # stile width, meeting-rail half height
    for outer, (sz0, sz1) in ((True, (mid - rw, iz1)), (False, (iz0, mid + rw))):
        ya, yb2 = (yb - fd + 0.005, yb - fd + 0.035) if outer else (yb - fd + 0.035, yb - fd + 0.065)
        bot = 0.07 if not outer else rw * 2
        top = rw * 2 if not outer else 0.05
        sk = ('+y',)
        b.box(ix0, ix0 + sw, ya, yb2, sz0, sz1, 'window', 'cream', skip=sk + ('-x',))
        b.box(ix1 - sw, ix1, ya, yb2, sz0, sz1, 'window', 'cream', skip=sk + ('+x',))
        b.box(ix0 + sw, ix1 - sw, ya, yb2, sz1 - top, sz1, 'window', 'cream', skip=sk + ('-x', '+x'))
        b.box(ix0 + sw, ix1 - sw, ya, yb2, sz0, sz0 + bot, 'window', 'cream', skip=sk + ('-x', '+x'))
        gz0, gz1 = sz0 + bot, sz1 - top
        gy = (ya + yb2) / 2
        b.box(cx - 0.0125, cx + 0.0125, ya + 0.008, yb2 - 0.008, gz0, gz1, 'window', 'cream',
              skip=sk + ('-z', '+z'))
        for k, (gx0, gx1) in enumerate(((ix0 + sw, cx - 0.0125), (cx + 0.0125, ix1 - sw))):
            b.quad([(gx0, gy, gz0), (gx1, gy, gz0), (gx1, gy, gz1), (gx0, gy, gz1)], 'window', (0, -1, 0),
                   'glass%d' % ((pane + k + (0 if outer else 1)) % 2))
    if lintel:
        b.box(x0 - 0.1, x1 + 0.1, -0.035, 0.0, z1, z1 + 0.26, 'stone', skip=('+y',))
        if keystone:
            b.box(cx - 0.09, cx + 0.09, -0.06, -0.035, z1 - 0.02, z1 + 0.30, 'stone', skip=('+y',))
    if sill:
        b.box(x0 - 0.07, x1 + 0.07, -0.07, yb - fd, z0 - 0.08, z0, 'stone', skip=('+y',))


def basement_window(b, cx, z0, w, h, y_face):
    x0, x1, z1 = cx - w / 2, cx + w / 2, z0 + h
    b.reveal(x0, x1, z0, z1, y_face, 0.14, 'stone')
    b.quad([(x0, 0.14, z0), (x1, 0.14, z0), (x1, 0.14, z1), (x0, 0.14, z1)], 'window', (0, -1, 0), 'glass1')
    yb0, yb1 = y_face + 0.03, y_face + 0.055
    b.box(x0, x1, yb0, yb1, z0 + 0.02, z0 + 0.05, 'metal', skip=('+y', '-x', '+x'))
    b.box(x0, x1, yb0, yb1, z1 - 0.05, z1 - 0.02, 'metal', skip=('+y', '-x', '+x'))
    n = 5
    for i in range(n):
        x = x0 + w * (i + 1) / (n + 1)
        b.box(x - 0.011, x + 0.011, yb0, yb1, z0, z1, 'metal', skip=('+y', '-z', '+z'))


def downspout(b, z0, z1, x=HX - 0.12, kick=False, head=False):
    """Painted steel leader on the party wall line, with straps; a kick-out shoe at the ground."""
    b.box(x - 0.045, x + 0.045, -0.13, -0.04, z0 + (0.25 if kick else 0.0), z1, 'metal', skip=('+y', '-z', '+z'))
    zz = z0 + 0.9
    while zz < z1 - 0.1:
        b.box(x - 0.06, x + 0.06, -0.14, 0.0, zz, zz + 0.04, 'metal', skip=('+y',))
        zz += 1.6
    if kick:
        b.box(x - 0.045, x + 0.045, -0.33, -0.04, 0.0, 0.25, 'metal', skip=('+y', '-z'))
    if head:
        b.box(x - 0.12, x + 0.12, -0.2, 0.0, z1 - 0.3, z1, 'metal', skip=('+y',))


def stoop(b, cx):
    """Five risers of 0.18 m up to a parlour floor at 0.9 m: landing 1.1 m deep, four 0.28 m treads,
    stone cheek walls each side with an iron railing on top. Projects 2.3 m from the wall."""
    rise, tread, land = 0.18, 0.28, 1.1
    inner = 0.75                     # half the tread width
    cheek = 0.2
    zl = 5 * rise                    # 0.9
    xa, xb = cx - inner, cx + inner
    b.box(xa, xb, -land, 0.0, 0.0, zl, 'stone', skip=('+y', '-z', '-x', '+x'))
    b.box(xa, xb, -land - 0.03, -land, zl - 0.05, zl, 'stone', skip=('+y', '-x', '+x'))  # nosing
    for i in range(1, 5):
        ytop = -land - tread * (i - 1)
        b.box(xa, xb, ytop - tread, ytop, 0.0, zl - rise * i, 'stone', skip=('+y', '-z', '-x', '+x'))
        b.box(xa, xb, ytop - tread - 0.03, ytop - tread, zl - rise * i - 0.05, zl - rise * i, 'stone',
              skip=('+y', '-x', '+x'))
    front = -land - tread * 4        # -2.22
    top_land = zl + 0.12
    top_foot = rise + 0.3
    prof = [(0.0, 0.0), (front - 0.08, 0.0), (front - 0.08, top_foot), (front + 0.2, top_foot),
            (-land, top_land), (0.0, top_land)]
    # profile in (y, z), counter-clockwise seen from +X; edge 5 (y=0 back) is against the wall
    prof = list(reversed(prof))
    for side in (-1, 1):
        x0 = cx + side * inner if side > 0 else cx - inner - cheek
        x1 = x0 + cheek
        n = len(prof)
        b.prism_x(x0, x1, prof, 'stone', skip_edges=(n - 1,))
        # iron railing on the cheek: newel at the foot, raked rail, level rail at the landing
        rx = (x0 + x1) / 2
        hrail = 0.78
        foot = Vector((rx, front + 0.06, top_foot))
        knee = Vector((rx, -land, top_land))
        back = Vector((rx, -0.05, top_land))
        b.beam(foot, foot + Vector((0, 0, hrail + 0.12)), 0.05, 'metal')
        b.box(rx - 0.04, rx + 0.04, front + 0.02, front + 0.10, top_foot + hrail + 0.12, top_foot + hrail + 0.18,
              'metal')
        b.beam(foot + Vector((0, 0, hrail)), knee + Vector((0, 0, hrail)), 0.04, 'metal')
        b.beam(knee + Vector((0, 0, hrail)), back + Vector((0, 0, hrail)), 0.04, 'metal')
        b.beam(foot + Vector((0, 0, 0.1)), knee + Vector((0, 0, 0.1)), 0.025, 'metal')
        b.beam(knee + Vector((0, 0, 0.1)), back + Vector((0, 0, 0.1)), 0.025, 'metal')
        b.beam(knee, knee + Vector((0, 0, hrail)), 0.035, 'metal')
        steps = 5
        for i in range(1, steps):
            p = foot.lerp(knee, i / steps)
            b.beam(p + Vector((0, 0, 0.1)), p + Vector((0, 0, hrail)), 0.018, 'metal')
        for i in range(1, 5):
            p = knee.lerp(back, i / 5)
            b.beam(p + Vector((0, 0, 0.1)), p + Vector((0, 0, hrail)), 0.018, 'metal')


def front_door(b, cx, zf):
    """Recessed entry: brick reveal 0.3 m deep, cream frame, panelled door, transom light, knob,
    mail slot, and a lamp beside it."""
    w, h = 1.1, 2.3
    x0, x1, z1 = cx - w / 2, cx + w / 2, zf + h
    d = 0.30
    b.reveal(x0, x1, zf, z1, 0.0, d, 'stone', bottom=True)
    fw = 0.07
    b.box(x0, x0 + fw, d - 0.06, d, zf, z1, 'window', 'cream', skip=('+y', '-x', '-z', '+z'))
    b.box(x1 - fw, x1, d - 0.06, d, zf, z1, 'window', 'cream', skip=('+y', '+x', '-z', '+z'))
    b.box(x0 + fw, x1 - fw, d - 0.06, d, z1 - fw, z1, 'window', 'cream', skip=('+y', '-x', '+x', '+z'))
    zt = z1 - fw - 0.3                               # transom bar
    b.box(x0 + fw, x1 - fw, d - 0.06, d, zt - 0.06, zt, 'window', 'cream', skip=('+y', '-x', '+x'))
    b.quad([(x0 + fw, d - 0.03, zt), (x1 - fw, d - 0.03, zt), (x1 - fw, d - 0.03, z1 - fw), (x0 + fw, d - 0.03, z1 - fw)],
           'window', (0, -1, 0), 'glass0')
    b.quad([(x0 + fw, d - 0.02, zf), (x1 - fw, d - 0.02, zf), (x1 - fw, d - 0.02, zt - 0.06), (x0 + fw, d - 0.02, zt - 0.06)],
           'door', (0, -1, 0), 'door')
    b.box(x1 - fw - 0.16, x1 - fw - 0.11, d - 0.08, d - 0.02, zf + 1.0, zf + 1.05, 'metal', skip=('+y',))   # knob
    b.box(cx - 0.15, cx + 0.15, d - 0.035, d - 0.02, zf + 1.25, zf + 1.3, 'metal', skip=('+y',))           # mail slot
    # lamp on the wall beside the door, the kind with a cage over the bulb
    lx = x1 + 0.28
    b.box(lx - 0.06, lx + 0.06, -0.03, 0.0, zf + 1.95, zf + 2.15, 'metal', skip=('+y',))
    b.box(lx - 0.05, lx + 0.05, -0.17, -0.03, zf + 1.95, zf + 2.12, 'window', 'cream', skip=('+y',))


def build_ground():
    b = Builder(NAME + '_ground')
    zf = 0.9                                   # parlour floor
    door_x = -2.2
    win_x = (0.0, 2.2)
    wins = [(x - 0.5, x + 0.5, 1.45, 3.05) for x in win_x]
    door = (door_x - 0.55, door_x + 0.55, zf, zf + 2.3)
    # brick above the stone base, cut for the parlour windows and the door
    b.wall(-HX, HX, 0.94, 3.32, 0.0, wins + [door])
    # stone base (basement storey showing 0.9 m above the sidewalk), proud of the brick by 4 cm
    base_y = -0.04
    bw = [(x - 0.45, x + 0.45, 0.2, 0.7) for x in win_x]
    b.wall(-HX, HX, 0.0, 0.94, base_y, bw, 'stone')
    b.box(-HX, HX, -0.09, 0.0, 0.86, 0.96, 'stone', skip=('+y', '-z'))   # water table
    for x in win_x:
        basement_window(b, x, 0.2, 0.9, 0.5, base_y)
    for i, x in enumerate(win_x):
        sash_window(b, x, 1.45, 1.0, 1.6, pane=i, keystone=False)
    front_door(b, door_x, zf)
    stoop(b, door_x)
    # belt course, with a hood over the stoop carried on two consoles
    b.box(-HX, HX, -0.08, 0.0, 3.32, 3.5, 'stone', skip=('+y',))
    b.box(-HX, HX, -0.12, -0.08, 3.44, 3.5, 'stone', skip=('+y',))
    b.box(door_x - 0.82, door_x + 0.82, -0.32, -0.08, 3.30, 3.46, 'stone', skip=('+y',))
    for sx in (-0.72, 0.72):
        x = door_x + sx
        b.prism_x(x - 0.07, x + 0.07, [(0.0, 2.85), (0.0, 3.30), (-0.30, 3.30), (-0.30, 3.2), (-0.1, 2.95)],
                  'stone', skip_edges=(0,))
    downspout(b, 0.0, GROUND_H, kick=True)
    return b


def build_upper():
    b = Builder(NAME + '_upper')
    xs = (-2.2, 0.0, 2.2)
    z0, w, h = 0.85, 1.0, 1.75
    b.wall(-HX, HX, 0.0, UPPER_H, 0.0, [(x - w / 2, x + w / 2, z0, z0 + h) for x in xs])
    for i, x in enumerate(xs):
        sash_window(b, x, z0, w, h, pane=i)
        # lintel cap moulding and two corbels under the sill
        b.box(x - w / 2 - 0.14, x + w / 2 + 0.14, -0.06, 0.0, z0 + h + 0.26, z0 + h + 0.31, 'stone', skip=('+y',))
        for sx in (-1, 1):
            cx = x + sx * (w / 2 - 0.02)
            b.box(cx - 0.05, cx + 0.05, -0.05, 0.0, z0 - 0.2, z0 - 0.08, 'stone', skip=('+y', '+z'))
        # pull-down shade in the upper sash, a different drop per window (0 = rolled up)
        drop = (0.45, 0.0, 0.8)[i]
        if drop:
            top = z0 + h - 0.06 - 0.05
            sz = top - (top - (z0 + 0.05 + (h - 0.11) / 2)) * drop
            gy = 0.16 - 0.10 + 0.02 - 0.003
            b.quad([(x - w / 2 + 0.105, gy, sz), (x + w / 2 - 0.105, gy, sz), (x + w / 2 - 0.105, gy, top),
                    (x - w / 2 + 0.105, gy, top)], 'window', (0, -1, 0), 'cream')
    # brick piers on the party-wall lines, standing 3 cm proud, as the row's dividing pilasters
    for sx in (-1, 1):
        x0, x1 = (-HX, -HX + 0.22) if sx < 0 else (HX - 0.22, HX)
        b.box(x0, x1, -0.03, 0.0, 0.0, UPPER_H, 'body', skip=('+y', '-z', '+z', '-x' if sx < 0 else '+x'))
    downspout(b, 0.0, UPPER_H)
    return b


def build_cornice():
    """Pressed-metal cornice over a brick frieze strip: frieze band with raised panels, six
    scroll brackets, a dentil course, soffit, crown and cap. The parapet behind is brick, and the
    cap's top and back stay closed because the roofs are walkable."""
    b = Builder(NAME + '_cornice')
    H = CORNICE_H
    b.wall(-HX, HX, 0.0, 0.25, 0.0, [])
    # parapet back (seen from the roof): brick, 0.3 m thick
    b.box(-HX, HX, 0.0, 0.3, 0.0, H - 0.1, 'body', skip=('-y', '-z', '+z', '-x', '+x'), part=False)
    b.box(-HX, HX, -0.08, 0.0, 0.25, 0.85, 'cornice', skip=('+y',))                 # frieze band
    b.box(-HX, HX, -0.10, -0.08, 0.25, 0.31, 'cornice', skip=('+y',))               # frieze foot moulding
    bx = [-HX + 0.2 + i * (W - 0.4) / 5 for i in range(6)]
    for i in range(5):
        a, c = bx[i] + 0.25, bx[i + 1] - 0.25
        b.box(a, c, -0.11, -0.08, 0.40, 0.70, 'cornice', skip=('+y',))               # raised panel
        b.box(a + 0.08, c - 0.08, -0.125, -0.11, 0.46, 0.64, 'cornice', skip=('+y',))  # its fielded centre
    prof = [(0.0, 0.32), (0.0, 0.92), (-0.46, 0.92), (-0.46, 0.84), (-0.24, 0.66), (-0.12, 0.42), (-0.08, 0.32)]
    for x in bx:
        b.prism_x(x - 0.11, x + 0.11, list(reversed(prof)), 'cornice', skip_edges=(len(prof) - 2,))
    # dentils between the brackets
    for i in range(5):
        a, c = bx[i] + 0.19, bx[i + 1] - 0.19
        n = max(1, int((c - a) / 0.16))
        step = (c - a) / n
        for k in range(n):
            x = a + step * (k + 0.25)
            b.box(x, x + step * 0.5, -0.17, -0.08, 0.76, 0.85, 'cornice', skip=('+y', '+z'))
    b.box(-HX, HX, -0.17, -0.08, 0.85, 0.88, 'cornice', skip=('+y',))
    b.box(-HX, HX, -0.50, 0.0, 0.88, 0.96, 'cornice', skip=('+y',))                 # soffit
    b.box(-HX, HX, -0.56, 0.0, 0.96, 1.06, 'cornice', skip=('+y',))                 # crown
    b.box(-HX, HX, -0.58, -0.56, 0.99, 1.06, 'cornice', skip=('+y', '-z', '+z'))     # crown fillet
    b.box(-HX, HX, -0.035, 0.0, 0.22, 0.25, 'cornice', skip=('+y',))                # bed moulding on the brick
    b.box(-HX, HX, -0.60, 0.30, 1.06, H, 'cornice', skip=())                        # cap, walkable
    downspout(b, -0.0, 0.32, head=True)
    return b


# ---- checks ----------------------------------------------------------------------------------

def floating(parts, gap=0.002):
    """Parts whose AABB touches no other part, directly or through others (boxes, so AABB is the
    shape; prisms and bars are close enough at 2 mm)."""
    def touch(p, q):
        return all(p[0][i] - gap <= q[1][i] and q[0][i] - gap <= p[1][i] for i in range(3))
    seen, todo = {0}, [0]
    while todo:
        a = todo.pop()
        for k in range(len(parts)):
            if k not in seen and touch(parts[a], parts[k]):
                seen.add(k)
                todo.append(k)
    return [k for k in range(len(parts)) if k not in seen]


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


# ---- Godot scenes -----------------------------------------------------------------------------

SCENE_DIR = os.path.join(ROOT, 'game', 'scenes', 'buildings')
TEX = {'body': 'brick_red', 'stone': 'cast_stone', 'metal': 'rusted_steel', 'door': 'door_wood',
       'window': 'window_frame', 'cornice': 'metal_cornice'}


def g(x, y, z):
    """Blender (x, y, z) to Godot (x, z, -y)."""
    return (x, z, -y)


def colliders(module):
    """Boxes (centre, size) and convex hulls in Godot space. The facade's own collision only: the
    building mass behind it carries the rest."""
    boxes, hulls = [], []

    def box(x0, x1, y0, y1, z0, z1):
        c = g((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
        boxes.append((c, (x1 - x0, z1 - z0, y1 - y0)))
    if module == 'ground':
        box(-HX, HX, 0.0, 0.3, 0.0, GROUND_H)              # wall
        box(-HX, HX, -0.09, 0.0, 0.0, 0.96)                # stone base and water table
        cx, inner, cheek, land, tread, rise = -2.2, 0.75, 0.2, 1.1, 0.28, 0.18
        box(cx - inner, cx + inner, -land, 0.0, 0.0, 0.9)
        for i in range(1, 5):
            yt = -land - tread * (i - 1)
            box(cx - inner, cx + inner, yt - tread, yt, 0.0, 0.9 - rise * i)
        front = -land - tread * 4
        rail = 0.78 + 0.12
        prof = [(0.0, 0.0), (front - 0.08, 0.0), (front - 0.08, rise + 0.3 + rail),
                (-land, 1.02 + rail), (0.0, 1.02 + rail)]
        for x0 in (cx - inner - cheek, cx + inner):
            hulls.append([g(x, y, z) for x in (x0, x0 + cheek) for y, z in prof])
    elif module == 'upper':
        box(-HX, HX, 0.0, 0.3, 0.0, UPPER_H)
    else:
        box(-HX, HX, 0.0, 0.3, 0.0, CORNICE_H)
        box(-HX, HX, -0.6, 0.0, 0.88, CORNICE_H)          # cornice overhang, walkable cap
    return boxes, hulls


def write_scenes(report):
    os.makedirs(SCENE_DIR, exist_ok=True)
    for module in ('ground', 'upper', 'cornice'):
        name = f'{NAME}_{module}'
        surf = report[name]['surfaces']
        boxes, hulls = colliders(module)
        L = ['[gd_scene format=3]', '',
             f'[ext_resource type="PackedScene" path="res://assets/models/buildings/{name}.glb" id="glb"]']
        for m in surf:
            L.append(f'[ext_resource type="Texture2D" path="res://assets/textures/{TEX[m]}.png" id="t_{m}"]')
        L.append('')
        for m in surf:
            L += [f'[sub_resource type="StandardMaterial3D" id="m_{m}"]', f'resource_name = "{m}"',
                  f'albedo_texture = ExtResource("t_{m}")', 'texture_filter = 2', 'roughness = 1.0',
                  'metallic_specular = 0.0', 'diffuse_mode = 1', '']
        for i, (c, sz) in enumerate(boxes):
            L += [f'[sub_resource type="BoxShape3D" id="b{i}"]', 'size = Vector3(%.3f, %.3f, %.3f)' % sz, '']
        for i, pts in enumerate(hulls):
            flat = ', '.join('%.3f, %.3f, %.3f' % p for p in pts)
            L += [f'[sub_resource type="ConvexPolygonShape3D" id="h{i}"]', f'points = PackedVector3Array({flat})', '']
        L += [f'[node name="{name}" type="Node3D"]', '', '[node name="model" parent="." instance=ExtResource("glb")]', '',
              f'[node name="{name}" parent="model" index="0"]']
        L += [f'surface_material_override/{i} = SubResource("m_{m}")' for i, m in enumerate(surf)]
        L += ['', '[node name="StaticBody3D" type="StaticBody3D" parent="."]', '']
        for i, (c, sz) in enumerate(boxes):
            L += [f'[node name="box{i}" type="CollisionShape3D" parent="StaticBody3D"]',
                  'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)' % c, f'shape = SubResource("b{i}")', '']
        for i in range(len(hulls)):
            L += [f'[node name="hull{i}" type="CollisionShape3D" parent="StaticBody3D"]', f'shape = SubResource("h{i}")', '']
        with open(os.path.join(SCENE_DIR, name + '.tscn'), 'w') as f:
            f.write('\n'.join(L))
    # the whole three-storey front: ground, two upper floors, cornice
    L = ['[gd_scene format=3]', '']
    for m in ('ground', 'upper', 'cornice'):
        L.append(f'[ext_resource type="PackedScene" path="res://scenes/buildings/{NAME}_{m}.tscn" id="{m}"]')
    L += ['', f'[node name="{NAME}" type="Node3D"]', '']
    stack = [('ground', 0.0), ('upper', GROUND_H), ('upper', GROUND_H + UPPER_H), ('cornice', GROUND_H + 2 * UPPER_H)]
    for i, (m, y) in enumerate(stack):
        L += [f'[node name="{m}{i}" parent="." instance=ExtResource("{m}")]',
              'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, %.2f, 0)' % y, '']
    with open(os.path.join(SCENE_DIR, NAME + '.tscn'), 'w') as f:
        f.write('\n'.join(L))


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = {}
    objs = []
    for build in (build_ground, build_upper, build_cornice):
        b = build()
        parts = list(b.parts)
        o = b.mesh()
        me = o.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
        bm.to_mesh(me)
        bm.free()
        lo = [min(v.co[i] for v in me.vertices) for i in range(3)]
        hi = [max(v.co[i] for v in me.vertices) for i in range(3)]
        used = sorted({p.material_index for p in me.polygons})
        report[o.name] = {
            'tris': tris(o), 'floating': len(floating(parts)), 'parts': len(parts),
            'size_m': [round(hi[i] - lo[i], 3) for i in range(3)],
            'min': [round(v, 3) for v in lo], 'max': [round(v, 3) for v in hi],
            'surfaces': [MATS[i] for i in used],
        }
        objs.append(o)
    print(json.dumps(report, indent=1))
    with open(REPORT, 'w') as f:
        json.dump(report, f, indent=1)
    if '--no-export' not in argv:
        os.makedirs(EXPORT_DIR, exist_ok=True)
        for o in objs:
            for x in bpy.context.view_layer.objects:
                x.select_set(False)
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.export_scene.gltf(
                filepath=os.path.join(EXPORT_DIR, o.name + '.glb'), export_format='GLB', use_selection=True,
                export_yup=True, export_apply=True, export_image_format='NONE', export_materials='EXPORT',
                export_animations=False, export_cameras=False, export_lights=False)
        write_scenes(report)
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=BLEND)


if __name__ == '__main__':
    main()
