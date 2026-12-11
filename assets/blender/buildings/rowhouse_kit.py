"""Phase 3B pass 3, facade kit: Mercer Flats rowhouse fronts, 7.0 m wide, in five types taken from
real New York row houses, each in three stackable modules (ground floor, upper floor, cornice):

  a  brick Italianate (Brooklyn and Bronx, 1860-1890): high stoop with stone cheek walls and iron
     railings, a door framed by pilasters, flat stone lintels with keystones, 2-over-2 sashes,
     brick piers at the party walls, bracketed pressed-metal cornice.
  b  brownstone Neo-Grec (Brooklyn, Harlem, 1870-1890): brownstone face with quoined corners, high
     stoop, a heavy door hood on tall consoles over pilasters, projecting window hoods, a deep
     cornice with four big brackets.
  c  brick bay-front (Harlem and the South Bronx, 1890s): a three-sided bay from the sidewalk to
     the roof with colonnettes on its corners, a low three-riser stoop, incised Neo-Grec lintels,
     1-over-1 sashes, the cornice wrapping the bay.
  d  altered 2003 front: the stoop torn off and the entrance moved down to the sidewalk, stucco
     over the ground floor, aluminium 1-over-1 replacement windows, security grilles, a metal
     awning over a glass-and-aluminium door, a plain brick parapet with stepped corbel courses.
  e  frame rowhouse (Queens and the north Bronx): wood siding, painted board casings and corner
     boards, a low concrete stoop under a small portico on two columns, a small wood cornice.

Ground floors also come as `_ground_areaway` (a, d, e): a walk-down areaway in front of the
basement, the kind that leads to a super's flat, laundry or boiler room: a pit 1.5 m deep with
an eight-riser stair along the front, a basement door and window, and an iron fence with a gate
on the sidewalk. The pit is below the sidewalk, so the world builder has to leave the sidewalk out
over its footprint (x -0.6 to 3.2, out to 1.25 m from the building line).

Run headless (Blender 5.1, or the `bpy` 5.1 wheel, which needs Python 3.13):
    blender -b --python assets/blender/buildings/rowhouse_kit.py
    python assets/blender/buildings/rowhouse_kit.py
Flags after `--`: --no-export, --no-save.

Conventions (game/assets/models/README.md): the front faces Blender -Y (Godot +Z). Each module's
origin is the bottom centre of its front wall plane, which sits on the lot's building line; the
stoop, bay and trim project toward -Y. Sizes come from WorldBuildTuning: rowhouse_width_m 7.0,
ground_floor_h 3.5, upper_floor_h 3.2. Brick and stone UVs are a world box projection at 64 px/m
(a 256 px tile per 4 m, as the whitebox walls), so any wall texture and its normal map reskin a
slot; metal and cornice paint 64 px/m on a 128 px tile; the door and window pieces map onto rects
of door_wood.png and window_frame.png. Slots: body (walls), stone (base, trim, stoop), metal
(railings, bars, fences, downspout, awning), door, window (frames, glass, casings), cornice.
"""
import json
import math
import os
import sys

import bpy  # first: the bpy wheel only exposes bmesh/mathutils once bpy is loaded
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
EXPORT_DIR = os.path.join(ROOT, 'game', 'assets', 'models', 'buildings')
SCENE_DIR = os.path.join(ROOT, 'game', 'scenes', 'buildings')
BLEND = os.path.join(HERE, 'rowhouse_kit.blend')
REPORT = os.path.join(HERE, 'rowhouse_kit_report.json')

KIT = 'bld_mercer_rowhouse'
W = 7.0           # WorldBuildTuning.rowhouse_width_m
GROUND_H = 3.5    # ground_floor_h
UPPER_H = 3.2     # upper_floor_h
CORNICE_H = 1.2
HX = W / 2
DOOR_X = -2.2     # door and stoop on the left; the world builder mirrors every other house
WIN_W = 1.0       # window width on the facade
SFX = ''          # module-name suffix of the current width ('' for the 7 m kit)
# Front widths (variety pass, 2026-12-11): the 7 m three-bay front, a wide 8.5 m three-bay front with
# broader windows and a 10 m four-bay double house. Nothing narrower than 7 m: the interior
# templates need about 6.7 m inside the party walls for their two-by-two rooms (developer,
# 2026-12-11: "these buildings need to be big enough to have interiors"). Suffix, width, window
# width, the types built at it, and whether it gets a walk-down areaway.
WIDTHS = [('', 7.0, 1.0, 'abcde', True), ('_w85', 8.5, 1.15, 'abcde', True), ('_w100', 10.0, 1.05, 'abcde', True)]

# Areaway pit: x0, x1, depth out from the building line, floor below the sidewalk
AREA = (-1.1, 3.2, 1.25, 2.0)  # deep enough for a full-height basement door with its head at grade (set_width)
AREA_LANDING = 0.9  # at grade, inside the gate, before the first riser
AREA_RISERS = 10

MATS = ['body', 'stone', 'metal', 'door', 'window', 'cornice', 'roof']
TILE_M = {'body': 4.0, 'stone': 4.0, 'metal': 2.0, 'cornice': 2.0, 'roof': 2.0}  # metres per texture tile (64 px/m)
MANSARD_H = 2.82   # the mansard top: a half storey of slate with dormers
MANSARD_DEPTH = 6.0

# Rects in the 128 px window_frame.png (x0, y0, x1, y1 in px, y down): two glass panes with their
# glare stroke, a flat run of the cream frame paint, and the grey-white mullion (aluminium).
GLASS_PX = [(12, 12, 60, 102), (69, 12, 116, 102)]
CREAM_PX = (24, 110, 104, 124)
ALU_PX = (62, 20, 66, 96)

# The five types. bay: plan outline of a three-sided bay (wall x0, x1, depth, front x0, x1).
STYLES = {
    'a': dict(stoop='high', base='stone', window='sash22', head='key', door='panel', hood='consoles',
              cornice='bracket', bay=None, grille=False, belt=True, piers='brick', door_cols=True, areaway=True),
    'b': dict(stoop='high', base='stone', window='sash22', head='hood', door='panel', hood='pediment',
              cornice='heavy', bay=None, grille=False, belt=True, piers='quoins', door_cols=True, areaway=False),
    'c': dict(stoop='low', base='stone', window='sash11', head='incised', door='panel', hood='consoles',
              cornice='bracket', bay=(-0.6, 2.7, 0.7, 0.2, 1.9), grille=False, belt=True, piers='brick',
              door_cols=False, areaway=False),
    'd': dict(stoop='none', base='stucco', window='alu', head='soldier', door='alu', hood='awning',
              cornice='parapet', bay=None, grille=True, belt=False, piers=None, door_cols=False, areaway=True),
    'e': dict(stoop='low', base='block', window='sash11', head='casing', door='panel', hood='portico',
              cornice='wood', bay=None, grille=False, belt=False, piers='boards', door_cols=False, areaway=True),
}
# Default textures per slot and type (the district recipes override body and stone in game).
TEX = {
    'a': dict(body='brick_red', stone='cast_stone'),
    'b': dict(body='sandstone_dark', stone='sandstone_dark'),
    'c': dict(body='brick_buff', stone='cast_stone'),
    'd': dict(body='brick_painted', stone='stucco_rough'),
    'e': dict(body='siding_weathered', stone='concrete_block', cornice='trim_white'),
}
TEX['m'] = dict(body='brick_red', stone='cast_stone')     # mansard top: any flat front can wear one
TEX['roof'] = dict(body='brick_red', stone='cast_stone')  # roof pieces: chimneys take the house's wall
TEX_COMMON = {'metal': 'rusted_steel', 'door': 'door_wood', 'window': 'window_frame', 'cornice': 'metal_cornice',
              'roof': 'slate_roof'}
# Normal maps (tools/texture_bake/author_normals.py) that go with each wall texture.
NORMALS = {'brick_': 'brick_normal', 'cast_stone': 'stone_normal', 'sandstone_dark': 'ashlar_normal',
           'concrete_block': 'block_normal', 'block_painted': 'block_normal'}
# WorldBuildTuning.lit_by_hour, copied into the window material so a loose module lights up too
LIT_BY_HOUR = [0.45, 0.3, 0.2, 0.14, 0.12, 0.22, 0.4, 0.45, 0.3, 0.25, 0.25, 0.25,
               0.25, 0.25, 0.25, 0.25, 0.3, 0.55, 0.75, 0.9, 1.0, 1.0, 0.9, 0.7]
ZF = {'high': 0.9, 'low': 0.54, 'none': 0.15}  # door sill height for each stoop
# Ground module height for each stoop: the parlor floor sits at the door sill, so a raised floor needs
# a taller module to keep at least 3.1 m from that floor to the next (interiors are built at 3.0 m
# floor to floor with 2.9 m walls; InteriorAssembler.WALL_H). Real brownstone parlors are the
# tallest rooms in the house.
GROUND_H_BY = {'high': 4.0, 'low': 3.7, 'none': 3.5}
DOOR_H = 2.55     # door opening: a 2.12 m leaf (US doors are 2.03 m; old rowhouse doors run taller) under a transom
HEAD_TOP = {'key': 0.31, 'hood': 0.36, 'incised': 0.2, 'soldier': 0.22, 'casing': 0.2}
ANCHORS = os.path.join(ROOT, 'game', 'data', 'buildings', 'rowhouse_anchors.json')


def ground_h(st):
    return GROUND_H_BY[st['stoop']]


def set_width(sfx, w, win_w):
    """Point every width-dependent constant at one front width: the door bay stays 1.3 m in from the
    party wall, the right-hand window bay 1.3 m in from the other, the areaway between them, and the
    bay window 0.8 m in from the right party wall."""
    global W, HX, DOOR_X, WIN_W, SFX, AREA
    W, HX, SFX, WIN_W = w, w / 2, sfx, win_w
    DOOR_X = -HX + 1.3
    AREA = (DOOR_X + 1.1, HX - 0.3, 1.25, 2.0)
    bx1 = HX - 0.8
    bx0 = bx1 - 3.3
    STYLES['c']['bay'] = (bx0, bx1, 0.7, bx0 + 0.8, bx1 - 0.8)


def normal_for(tex):
    for k, v in NORMALS.items():
        if tex.startswith(k):
            return v
    return None


class Builder:
    """One module: a bmesh, the AABB of every part (for the floating-part count), and a placement
    frame so the same pieces can be laid on the bay's angled faces."""

    def __init__(self, name):
        self.name = name + SFX
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new('UVMap')
        # vertex colour for the window shader (facade_window.gdshader): r is the window's own random
        # place in the lighting-up order, g marks glass (1) against frames and everything else (0)
        self.col = self.bm.loops.layers.float_color.new('Col')
        # second UV: where a glass face sits inside its whole window (0..1 across, 0..1 up), so the
        # window shader can draw a covering that fits any window; (-1, -1) on everything else
        self.uv2 = self.bm.loops.layers.uv.new('UV2')
        self.cover = None
        self.anchors = []
        self.ground = '_ground' in name
        self.win_n = 0
        self.win_r = 0.0
        self.parts = []
        self.xf = Matrix.Identity(4)

    def frame(self, x, y, angle):
        """Pieces drawn after this sit on a wall whose local x runs along the face from (x, y) at
        angle (radians about z); local -y is still outward."""
        self.xf = Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(angle, 4, 'Z')

    def reset(self):
        self.xf = Matrix.Identity(4)

    def anchor(self, kind, cx, z0, w, h, depth, **extra):
        """Records an opening for the front dresser (FrontDresser): bottom centre on the wall face,
        the wall's right and outward directions, in Godot module space."""
        m = self.xf.to_3x3()
        o = self.xf @ Vector((cx, 0.0, z0))
        r = (m @ Vector((1, 0, 0))).normalized()
        out = (m @ Vector((0, -1, 0))).normalized()
        a = {'kind': kind, 'o': [round(x, 4) for x in g(*o)], 'right': [round(x, 4) for x in g(*r)],
             'out': [round(x, 4) for x in g(*out)], 'w': round(w, 4), 'h': round(h, 4), 'depth': round(depth, 4),
             'r': round(self.win_r, 5)}
        a.update(extra)
        self.anchors.append(a)

    def next_window(self):
        self.win_n += 1
        self.win_r = (math.sin(self.win_n * 78.233 + len(self.name) * 3.1) * 43758.5453) % 1.0
        # on a 1/255 step: glTF stores vertex colour in 8 bits, and FrontDresser finds a window's
        # glass by this value (HouseAssembler: floor and round(r * 255))
        self.win_r = round(self.win_r * 255) / 255

    def _face(self, pts, mat, mode, want=None):
        vs = [self.bm.verts.new(self.xf @ Vector(p)) for p in pts]
        f = self.bm.faces.new(vs)
        f.normal_update()
        if want is not None and f.normal.dot(self.xf.to_3x3() @ Vector(want)) < 0:
            f.normal_flip()
        f.material_index = MATS.index(mat)
        self._uv(f, mat, mode)
        glass = mode in ('glass0', 'glass1')
        for l, p in zip(f.loops, pts):
            l[self.col] = (self.win_r, 1.0 if glass else 0.0, 0.0, 1.0)
            if glass and self.cover:
                x0, x1, z0, z1 = self.cover
                l[self.uv2].uv = ((p[0] - x0) / (x1 - x0), (p[2] - z0) / (z1 - z0))
            else:
                l[self.uv2].uv = (-1.0, -1.0)
        return f

    def _part(self, lo, hi):
        cs = [self.xf @ Vector((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
        self.parts.append((tuple(min(c[i] for c in cs) for i in range(3)), tuple(max(c[i] for c in cs) for i in range(3))))

    def _uv(self, f, mat, mode):
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]
        cos = [l.vert.co for l in f.loops]
        if mode == 'box' and mat not in TILE_M:
            mode = 'cream'     # trim boards and the like on the window sheet: its flat cream paint
        if mode == 'box':
            s = TILE_M[mat]
            for l in f.loops:
                l[self.uv].uv = (l.vert.co[a] / s, l.vert.co[b] / s)
        elif mode in ('glass0', 'glass1', 'door'):
            r = (0, 0, 128, 256, 128, 256) if mode == 'door' else (*GLASS_PX[int(mode[-1])], 128, 128)
            # measure along the face itself, so a pane on an angled bay face maps the whole rect
            t = (self.xf.to_3x3() @ Vector((1, 0, 0))).normalized()
            us = [c.dot(t) for c in cos]
            vs = [c.z for c in cos]
            u0, u1, v0, v1 = min(us), max(us), min(vs), max(vs)
            for l, u in zip(f.loops, us):
                fu = (u - u0) / max(u1 - u0, 1e-6)
                fv = (l.vert.co.z - v0) / max(v1 - v0, 1e-6)
                px = r[0] + fu * (r[2] - r[0])
                py = r[3] - fv * (r[3] - r[1])
                l[self.uv].uv = (px / r[4], 1 - py / r[5])
        elif mode in ('cream', 'alu'):
            x0, y0, x1, y1 = CREAM_PX if mode == 'cream' else ALU_PX
            for l in f.loops:
                l[self.uv].uv = ((x0 + (x1 - x0) * (0.2 + 0.6 * ((l.vert.co[a] * 0.37) % 1.0))) / 128,
                                 1 - (y0 + (y1 - y0) * (0.3 + 0.4 * ((l.vert.co[b] * 0.37) % 1.0))) / 128)

    def quad(self, pts, mat, want, mode='box'):
        self._face(pts, mat, mode, want)

    def box(self, x0, x1, y0, y1, z0, z1, mat, mode='box', skip=(), part=True):
        """Box in the current frame. skip: hidden faces ('-x' '+x' '-y' '+y' '-z' '+z')."""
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
                self._face(pts, mat, mode, n)
        if part:
            self._part((x0, y0, z0), (x1, y1, z1))

    def prism_x(self, x0, x1, profile, mat, mode='box', skip_edges=()):
        """Extrude a (y, z) profile polygon from x0 to x1. skip_edges: profile edges whose side face
        is hidden (against the wall)."""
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
            if out.dot(Vector((0, (y0 + y1) / 2 - cy, (z0 + z1) / 2 - cz))) < 0:
                out = -out
            self._face([a[i], a[j], b[j], b[i]], mat, mode, tuple(out))
        ys = [p[0] for p in profile]
        zs = [p[1] for p in profile]
        self._part((x0, min(ys), min(zs)), (x1, max(ys), max(zs)))

    def column(self, x, y, r, z0, z1, mat, sides=8, mode='box'):
        """Round column (an n-sided prism, no caps: base and capital blocks cover the ends)."""
        pts = [(x + r * math.cos(2 * math.pi * (i + 0.5) / sides), y + r * math.sin(2 * math.pi * (i + 0.5) / sides))
               for i in range(sides)]
        for i in range(sides):
            p, q = pts[i], pts[(i + 1) % sides]
            mx, my = (p[0] + q[0]) / 2 - x, (p[1] + q[1]) / 2 - y
            self._face([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)], mat, mode, (mx, my, 0))
        self._part((x - r, y - r, z0), (x + r, y + r, z1))

    def beam(self, p0, p1, w, mat, mode='box'):
        """Square bar of side w from p0 to p1."""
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
        self._part([min(p0[i], p1[i]) - w / 2 for i in range(3)], [max(p0[i], p1[i]) + w / 2 for i in range(3)])

    def wall(self, x0, x1, z0, z1, y, holes, mat='body'):
        """Flat wall face at depth y with rectangular holes (x0, x1, z0, z1), cut on a grid."""
        xs = sorted({x0, x1, *[min(max(h[0], x0), x1) for h in holes], *[min(max(h[1], x0), x1) for h in holes]})
        zs = sorted({z0, z1, *[min(max(h[2], z0), z1) for h in holes], *[min(max(h[3], z0), z1) for h in holes]})
        for i in range(len(xs) - 1):
            for k in range(len(zs) - 1):
                cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[k] + zs[k + 1]) / 2
                if any(h[0] < cx < h[1] and h[2] < cz < h[3] for h in holes):
                    continue
                self.quad([(xs[i], y, zs[k]), (xs[i + 1], y, zs[k]), (xs[i + 1], y, zs[k + 1]),
                           (xs[i], y, zs[k + 1])], mat, (0, -1, 0))
        self._part((x0, y, z0), (x1, y, z1))

    def reveal(self, x0, x1, z0, z1, y0, y1, mat='body', bottom=True):
        """The four inner faces of an opening, from the wall face y0 back to y1."""
        self.quad([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], mat, (1, 0, 0))
        self.quad([(x1, y1, z0), (x1, y0, z0), (x1, y0, z1), (x1, y1, z1)], mat, (-1, 0, 0))
        self.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], mat, (0, 0, -1))
        if bottom:
            self.quad([(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], mat, (0, 0, 1))
        self._part((x0, y0, z0), (x1, y1, z1))

    def band(self, poly, d0, d1, z0, z1, mat, back=False, ends=True):
        """A moulding run along the plan outline poly [(x, y), ...] (left to right, front is -y),
        from offset d0 to d1 outward, z0 to z1: front, top, bottom, end caps, and the back face
        when back (a cap seen from the roof). Corners are mitred."""
        o0, o1 = offset(poly, d0), offset(poly, d1)
        for i in range(len(poly) - 1):
            a0, b0, a1, b1 = o0[i], o0[i + 1], o1[i], o1[i + 1]
            n = seg_normal(poly[i], poly[i + 1])
            self._face([(a1[0], a1[1], z0), (b1[0], b1[1], z0), (b1[0], b1[1], z1), (a1[0], a1[1], z1)], mat, 'box', (n[0], n[1], 0))
            self._face([(a0[0], a0[1], z1), (b0[0], b0[1], z1), (b1[0], b1[1], z1), (a1[0], a1[1], z1)], mat, 'box', (0, 0, 1))
            self._face([(a0[0], a0[1], z0), (b0[0], b0[1], z0), (b1[0], b1[1], z0), (a1[0], a1[1], z0)], mat, 'box', (0, 0, -1))
            if back:
                self._face([(a0[0], a0[1], z0), (b0[0], b0[1], z0), (b0[0], b0[1], z1), (a0[0], a0[1], z1)], mat, 'box', (-n[0], -n[1], 0))
        if ends:
            for i, s in ((0, -1), (-1, 1)):
                p, q = o0[i], o1[i]
                self._face([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)], mat, 'box', (s, 0, 0))
        xs = [p[0] for p in o0 + o1]
        ys = [p[1] for p in o0 + o1]
        self.parts.append(((min(xs), min(ys), z0), (max(xs), max(ys), z1)))

    def mesh(self):
        me = bpy.data.meshes.new(self.name + '_mesh')
        self.bm.to_mesh(me)
        self.bm.free()
        for m in MATS:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        if me.color_attributes:
            me.color_attributes.active_color = me.color_attributes[0]
            me.color_attributes.render_color_index = me.color_attributes.active_color_index
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


# ---- plan outline ----------------------------------------------------------------------------

def outline(st):
    """The front's plan, left to right: a straight wall, or a wall with a three-sided bay."""
    if not st['bay']:
        return [(-HX, 0.0), (HX, 0.0)]
    x0, x1, d, f0, f1 = st['bay']
    return [(-HX, 0.0), (x0, 0.0), (f0, -d), (f1, -d), (x1, 0.0), (HX, 0.0)]


def seg_normal(p, q):
    dx, dy = q[0] - p[0], q[1] - p[1]
    l = math.hypot(dx, dy)
    return (dy / l, -dx / l)


def offset(poly, d):
    out = []
    for i, p in enumerate(poly):
        ns = []
        if i > 0:
            ns.append(seg_normal(poly[i - 1], p))
        if i < len(poly) - 1:
            ns.append(seg_normal(p, poly[i + 1]))
        nx, ny = sum(n[0] for n in ns), sum(n[1] for n in ns)
        l = math.hypot(nx, ny)
        nx, ny = nx / l, ny / l
        k = d / max(nx * ns[0][0] + ny * ns[0][1], 0.3)
        out.append((p[0] + nx * k, p[1] + ny * k))
    return out


def segments(st):
    """(x, y, angle, length) of each face of the outline."""
    poly = outline(st)
    return [(p[0], p[1], math.atan2(q[1] - p[1], q[0] - p[0]), math.hypot(q[0] - p[0], q[1] - p[1]))
            for p, q in zip(poly, poly[1:])]


def window_slots(st, ground):
    """(segment index, local centre x, width) for every window on a floor. The ground floor leaves
    the door bay (x = DOOR_X) to the door."""
    if not st['bay']:
        x1 = HX - 1.3
        bays = 4 if W > 9.5 else 3   # a double house is four bays
        xs = [DOOR_X + (x1 - DOOR_X) * i / (bays - 1) for i in range(bays)]
        return [(0, x + HX, WIN_W) for x in xs if not (ground and x == DOOR_X)]
    segs = segments(st)
    slots = [] if ground else [(0, DOOR_X + HX, WIN_W)]
    if W > 9.5:   # a double house has a flat bay between the door and the bay window
        slots.append((0, (DOOR_X + HX + segs[0][3]) / 2, WIN_W))
    for i in (1, 2, 3):
        slots.append((i, segs[i][3] / 2, WIN_W if i == 2 else 0.62))
    return slots


# ---- pieces ----------------------------------------------------------------------------------

def window(b, st, cx, z0, w, h, pane=0, sill=True, head=True, shade=0.0):
    """A window in a brick reveal, of the type's kind: double-hung wood sash (2-over-2 or 1-over-1)
    or an aluminium replacement; with the type's head and a stone sill."""
    b.next_window()
    kind = st['window']
    x0, x1, z1 = cx - w / 2, cx + w / 2, z0 + h
    depth = 0.16
    b.reveal(x0, x1, z0, z1, 0.0, depth, bottom=not sill)
    paint = 'alu' if kind == 'alu' else 'cream'
    fw, fd = (0.035, 0.06) if kind == 'alu' else (0.06, 0.10)
    yb = depth
    b.box(x0, x0 + fw, yb - fd, yb, z0, z1, 'window', paint, skip=('+y', '-x', '-z', '+z'))
    b.box(x1 - fw, x1, yb - fd, yb, z0, z1, 'window', paint, skip=('+y', '+x', '-z', '+z'))
    b.box(x0 + fw, x1 - fw, yb - fd, yb, z1 - fw, z1, 'window', paint, skip=('+y', '+z', '-x', '+x'))
    b.box(x0 + fw, x1 - fw, yb - fd, yb, z0, z0 + 0.05, 'window', paint, skip=('+y', '-z', '-x', '+x'))
    ix0, ix1, iz0, iz1 = x0 + fw, x1 - fw, z0 + 0.05, z1 - fw
    b.cover = (ix0, ix1, iz0, iz1)
    # head_top: how far the window's head moulding stands above the opening (window_head), so a
    # dresser piece hung above it clears the stone
    b.anchor('window', cx, z0, w, h, depth, sill=bool(sill and st['head'] != 'casing'), frame=kind,
             glass_y=round(yb - fd + 0.005, 4), shutters=st['head'] == 'casing',
             head_top=HEAD_TOP[st['head']] if head else 0.0, grille=bool(st['grille'] and b.ground))
    mid = (iz0 + iz1) / 2
    sw, rw = (0.03, 0.025) if kind == 'alu' else (0.045, 0.04)
    muntin = kind == 'sash22'
    for outer, (sz0, sz1) in ((True, (mid - rw, iz1)), (False, (iz0, mid + rw))):
        ya, yb2 = (yb - fd + 0.005, yb - fd + 0.025) if outer else (yb - fd + 0.025, yb - fd + 0.045)
        bot = (0.07 if kind != 'alu' else 0.04) if not outer else rw * 2
        top = rw * 2 if not outer else 0.05
        sk = ('+y',)
        b.box(ix0, ix0 + sw, ya, yb2, sz0, sz1, 'window', paint, skip=sk + ('-x',))
        b.box(ix1 - sw, ix1, ya, yb2, sz0, sz1, 'window', paint, skip=sk + ('+x',))
        b.box(ix0 + sw, ix1 - sw, ya, yb2, sz1 - top, sz1, 'window', paint, skip=sk + ('-x', '+x'))
        b.box(ix0 + sw, ix1 - sw, ya, yb2, sz0, sz0 + bot, 'window', paint, skip=sk + ('-x', '+x'))
        gz0, gz1 = sz0 + bot, sz1 - top
        gy = (ya + yb2) / 2
        if muntin:
            b.box(cx - 0.0125, cx + 0.0125, ya + 0.004, yb2 - 0.004, gz0, gz1, 'window', paint, skip=sk + ('-z', '+z'))
            panes = ((ix0 + sw, cx - 0.0125), (cx + 0.0125, ix1 - sw))
        else:
            panes = ((ix0 + sw, ix1 - sw),)
        for k, (gx0, gx1) in enumerate(panes):
            b.quad([(gx0, gy, gz0), (gx1, gy, gz0), (gx1, gy, gz1), (gx0, gy, gz1)], 'window', (0, -1, 0),
                   'glass%d' % ((pane + k + (0 if outer else 1)) % 2))
        if outer and shade > 0:
            sz = gz1 - (gz1 - gz0) * shade
            b.quad([(ix0 + sw, ya - 0.002, sz), (ix1 - sw, ya - 0.002, sz), (ix1 - sw, ya - 0.002, gz1),
                    (ix0 + sw, ya - 0.002, gz1)], 'window', (0, -1, 0), 'cream')
    b.cover = None
    if head:
        window_head(b, st['head'], cx, w, z0, z1)
    if sill and st['head'] != 'casing':
        b.box(x0 - 0.07, x1 + 0.07, -0.07, yb - fd, z0 - 0.08, z0, 'stone', skip=('+y',))


def window_head(b, head, cx, w, z0, z1):
    x0, x1 = cx - w / 2, cx + w / 2
    if head == 'key':
        b.box(x0 - 0.1, x1 + 0.1, -0.035, 0.0, z1, z1 + 0.26, 'stone', skip=('+y',))
        b.box(cx - 0.09, cx + 0.09, -0.06, -0.035, z1 - 0.02, z1 + 0.30, 'stone', skip=('+y',))
    elif head == 'hood':
        # brownstone hood: a frieze, a projecting cornice slab, and a small console each side
        b.box(x0 - 0.08, x1 + 0.08, -0.05, 0.0, z1, z1 + 0.22, 'stone', skip=('+y',))
        b.box(x0 - 0.16, x1 + 0.16, -0.16, 0.0, z1 + 0.22, z1 + 0.32, 'stone', skip=('+y',))
        b.box(x0 - 0.12, x1 + 0.12, -0.12, 0.0, z1 + 0.32, z1 + 0.36, 'stone', skip=('+y',))
        for x in (x0 - 0.08, x1 + 0.08):
            b.prism_x(x - 0.05, x + 0.05, [(0.0, z1 - 0.18), (0.0, z1 + 0.22), (-0.14, z1 + 0.22), (-0.06, z1 - 0.18)],
                      'stone', skip_edges=(0,))
        for x in (x0 + 0.02, x1 - 0.02):
            b.box(x - 0.05, x + 0.05, -0.05, 0.0, z0 - 0.2, z0 - 0.08, 'stone', skip=('+y', '+z'))
    elif head == 'incised':
        # Neo-Grec: flat lintel with a narrower stepped cap and two ears dropping past the jambs
        b.box(x0 - 0.12, x1 + 0.12, -0.04, 0.0, z1, z1 + 0.2, 'stone', skip=('+y',))
        b.box(x0 - 0.04, x1 + 0.04, -0.07, -0.04, z1 + 0.1, z1 + 0.18, 'stone', skip=('+y',))
        for x in (x0 - 0.12, x1 + 0.04):
            b.box(x, x + 0.08, -0.04, 0.0, z1 - 0.12, z1, 'stone', skip=('+y', '+z'))
    elif head == 'soldier':
        # brick header course stood on end over the opening, a hair proud, like most plain fronts
        b.box(x0 - 0.06, x1 + 0.06, -0.02, 0.0, z1, z1 + 0.22, 'body', skip=('+y',))
    elif head == 'casing':
        # painted board casings on siding: side boards, a head board with a drip cap, a sill board
        t = 0.025
        b.box(x0 - 0.1, x0, -t, 0.0, z0 - 0.04, z1, 'window', 'cream', skip=('+y',))
        b.box(x1, x1 + 0.1, -t, 0.0, z0 - 0.04, z1, 'window', 'cream', skip=('+y',))
        b.box(x0 - 0.12, x1 + 0.12, -t, 0.0, z1, z1 + 0.16, 'window', 'cream', skip=('+y',))
        b.box(x0 - 0.15, x1 + 0.15, -0.07, 0.0, z1 + 0.16, z1 + 0.2, 'window', 'cream', skip=('+y',))
        b.box(x0 - 0.12, x1 + 0.12, -0.06, 0.06, z0 - 0.08, z0 - 0.02, 'window', 'cream', skip=('+y',))


def grille(b, cx, z0, w, h):
    """Security grille bolted over a ground-floor window: a frame and vertical bars."""
    x0, x1, z1 = cx - w / 2 - 0.05, cx + w / 2 + 0.05, z0 + h + 0.05
    y0, y1 = -0.06, -0.035
    b.box(x0, x1, y0, y1, z0 - 0.05, z0 - 0.02, 'metal', skip=('+y',))
    b.box(x0, x1, y0, y1, z1 - 0.03, z1, 'metal', skip=('+y',))
    b.box(x0, x1, y0, y1, (z0 + z1) / 2 - 0.015, (z0 + z1) / 2 + 0.015, 'metal', skip=('+y',))
    n = 7
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        b.box(x - 0.012, x + 0.012, y0 - 0.005, y1 + 0.035, z0 - 0.05, z1, 'metal', skip=('+y', '-z', '+z'))


def basement_window(b, cx, z0, w, h):
    b.next_window()
    x0, x1, z1 = cx - w / 2, cx + w / 2, z0 + h
    b.reveal(x0, x1, z0, z1, 0.0, 0.14, 'stone')
    b.anchor('basement', cx, z0, w, h, 0.14, glass_y=0.14)
    b.cover = (x0, x1, z0, z1)
    b.quad([(x0, 0.14, z0), (x1, 0.14, z0), (x1, 0.14, z1), (x0, 0.14, z1)], 'window', (0, -1, 0), 'glass1')
    b.cover = None
    yb0, yb1 = 0.03, 0.055
    b.box(x0, x1, yb0, yb1, z0 + 0.02, z0 + 0.05, 'metal', skip=('+y', '-x', '+x'))
    b.box(x0, x1, yb0, yb1, z1 - 0.05, z1 - 0.02, 'metal', skip=('+y', '-x', '+x'))
    n = 5
    for i in range(n):
        x = x0 + w * (i + 1) / (n + 1)
        b.box(x - 0.011, x + 0.011, yb0, yb1, z0, z1, 'metal', skip=('+y', '-z', '+z'))


def downspout(b, z0, z1, x=None, kick=False, head=False):
    """Painted steel leader on the party wall line, with straps; a kick-out shoe at the ground."""
    x = HX - 0.12 if x is None else x
    b.box(x - 0.045, x + 0.045, -0.13, -0.04, z0 + (0.25 if kick else 0.0), z1, 'metal', skip=('+y', '-z', '+z'))
    zz = z0 + 0.9
    while zz < z1 - 0.1:
        b.box(x - 0.06, x + 0.06, -0.14, 0.0, zz, zz + 0.04, 'metal', skip=('+y',))
        zz += 1.6
    if kick:
        b.box(x - 0.045, x + 0.045, -0.33, -0.04, 0.0, 0.25, 'metal', skip=('+y', '-z'))
    if head:
        b.box(x - 0.12, x + 0.12, -0.2, 0.0, z1 - 0.3, z1, 'metal', skip=('+y',))


def stoop(b, cx, risers, rail=True):
    """risers x 0.18 m up to the door sill: a landing, 0.28 m treads, stone cheek walls each side
    with an iron railing on top (a high stoop) or a pipe rail (a low one)."""
    rise, tread = 0.18, 0.28
    land = 1.1 if risers >= 5 else 0.9
    inner, cheek = 0.75, 0.2
    zl = risers * rise
    xa, xb = cx - inner, cx + inner
    b.box(xa, xb, -land, 0.0, 0.0, zl, 'stone', skip=('+y', '-z', '-x', '+x'))
    b.box(xa, xb, -land - 0.03, -land, zl - 0.05, zl, 'stone', skip=('+y', '-x', '+x'))
    for i in range(1, risers):
        ytop = -land - tread * (i - 1)
        b.box(xa, xb, ytop - tread, ytop, 0.0, zl - rise * i, 'stone', skip=('+y', '-z', '-x', '+x'))
        b.box(xa, xb, ytop - tread - 0.03, ytop - tread, zl - rise * i - 0.05, zl - rise * i, 'stone',
              skip=('+y', '-x', '+x'))
    front = -land - tread * (risers - 1)
    top_land = zl + 0.12
    top_foot = rise + 0.3 if risers >= 5 else zl * 0.5 + 0.12
    prof = list(reversed([(0.0, 0.0), (front - 0.08, 0.0), (front - 0.08, top_foot), (front + 0.2, top_foot),
                          (-land, top_land), (0.0, top_land)]))
    for side in (-1, 1):
        x0 = cx + inner if side > 0 else cx - inner - cheek
        x1 = x0 + cheek
        b.prism_x(x0, x1, prof, 'stone', skip_edges=(len(prof) - 1,))
        if not rail:
            continue
        rx = (x0 + x1) / 2
        hrail = 0.78 if risers >= 5 else 0.85
        foot = Vector((rx, front + 0.06, top_foot))
        knee = Vector((rx, -land, top_land))
        back = Vector((rx, -0.05, top_land))
        b.beam(foot, foot + Vector((0, 0, hrail + 0.12)), 0.05, 'metal')
        b.beam(foot + Vector((0, 0, hrail)), knee + Vector((0, 0, hrail)), 0.04, 'metal')
        b.beam(knee + Vector((0, 0, hrail)), back + Vector((0, 0, hrail)), 0.04, 'metal')
        b.beam(knee, knee + Vector((0, 0, hrail)), 0.035, 'metal')
        if risers >= 5:
            b.box(rx - 0.04, rx + 0.04, front + 0.02, front + 0.10, top_foot + hrail + 0.12, top_foot + hrail + 0.18, 'metal')
            b.beam(foot + Vector((0, 0, 0.1)), knee + Vector((0, 0, 0.1)), 0.025, 'metal')
            b.beam(knee + Vector((0, 0, 0.1)), back + Vector((0, 0, 0.1)), 0.025, 'metal')
            for i in range(1, 5):
                p = foot.lerp(knee, i / 5)
                b.beam(p + Vector((0, 0, 0.1)), p + Vector((0, 0, hrail)), 0.018, 'metal')
            for i in range(1, 5):
                p = knee.lerp(back, i / 5)
                b.beam(p + Vector((0, 0, 0.1)), p + Vector((0, 0, hrail)), 0.018, 'metal')


def front_door(b, st, cx, zf):
    b.next_window()   # the transom and door lights: the hall light
    """Recessed entry with a frame and transom, a panelled wood door (or, on an altered front, an
    aluminium door with a glass light), knob, mail slot, and a lamp beside it."""
    w, h = 1.1, DOOR_H
    x0, x1, z1 = cx - w / 2, cx + w / 2, zf + h
    d = 0.30 if st['door'] == 'panel' else 0.12
    lx = x1 + (0.28 if not st['door_cols'] else 0.5)
    b.anchor('door', cx, zf, w, h, d, lamp_x=round(lx - cx, 3), cols=bool(st['door_cols']))
    b.reveal(x0, x1, zf, z1, 0.0, d, 'stone', bottom=True)
    paint = 'cream' if st['door'] == 'panel' else 'alu'
    fw = 0.07 if st['door'] == 'panel' else 0.05
    b.box(x0, x0 + fw, d - 0.06, d, zf, z1, 'window', paint, skip=('+y', '-x', '-z', '+z'))
    b.box(x1 - fw, x1, d - 0.06, d, zf, z1, 'window', paint, skip=('+y', '+x', '-z', '+z'))
    b.box(x0 + fw, x1 - fw, d - 0.06, d, z1 - fw, z1, 'window', paint, skip=('+y', '-x', '+x', '+z'))
    zt = z1 - fw - 0.3
    b.box(x0 + fw, x1 - fw, d - 0.06, d, zt - 0.06, zt, 'window', paint, skip=('+y', '-x', '+x'))
    b.quad([(x0 + fw, d - 0.03, zt), (x1 - fw, d - 0.03, zt), (x1 - fw, d - 0.03, z1 - fw), (x0 + fw, d - 0.03, z1 - fw)],
           'window', (0, -1, 0), 'glass0')
    if st['door'] == 'panel':
        b.quad([(x0 + fw, d - 0.02, zf), (x1 - fw, d - 0.02, zf), (x1 - fw, d - 0.02, zt - 0.06), (x0 + fw, d - 0.02, zt - 0.06)],
               'door', (0, -1, 0), 'door')
        b.box(cx - 0.15, cx + 0.15, d - 0.035, d - 0.02, zf + 1.25, zf + 1.3, 'metal', skip=('+y',))
    else:
        dz = zt - 0.06
        b.box(x0 + fw, x1 - fw, d - 0.05, d - 0.02, zf, zf + 0.9, 'window', 'alu', skip=('+y',))
        b.box(x0 + fw, x0 + fw + 0.12, d - 0.05, d - 0.02, zf + 0.9, dz, 'window', 'alu', skip=('+y',))
        b.box(x1 - fw - 0.12, x1 - fw, d - 0.05, d - 0.02, zf + 0.9, dz, 'window', 'alu', skip=('+y',))
        b.quad([(x0 + fw + 0.12, d - 0.035, zf + 0.9), (x1 - fw - 0.12, d - 0.035, zf + 0.9),
                (x1 - fw - 0.12, d - 0.035, dz), (x0 + fw + 0.12, d - 0.035, dz)], 'window', (0, -1, 0), 'glass1')
        b.box(x0 + fw + 0.1, x1 - fw - 0.1, d - 0.09, d - 0.05, zf + 1.0, zf + 1.04, 'metal', skip=('+y',))
    b.box(x1 - fw - 0.16, x1 - fw - 0.11, d - 0.08, d - 0.02, zf + 1.0, zf + 1.05, 'metal', skip=('+y',))
    b.box(lx - 0.06, lx + 0.06, -0.03, 0.0, zf + 1.95, zf + 2.15, 'metal', skip=('+y',))
    b.box(lx - 0.05, lx + 0.05, -0.17, -0.03, zf + 1.95, zf + 2.12, 'window', 'cream', skip=('+y',))
    if st['door_cols']:
        # pilasters flanking the door: plinth, shaft standing 7 cm proud, capital
        for px in (x0 - 0.14, x1 + 0.14):
            b.box(px - 0.13, px + 0.13, -0.1, 0.0, zf, zf + 0.3, 'stone', skip=('+y', '-z'))
            b.box(px - 0.1, px + 0.1, -0.07, 0.0, zf + 0.3, zf + 2.25, 'stone', skip=('+y', '-z', '+z'))
            b.box(px - 0.14, px + 0.14, -0.12, 0.0, zf + 2.25, zf + 2.42, 'stone', skip=('+y',))


def door_hood(b, st, cx, zf):
    kind = st['hood']
    H = zf + DOOR_H   # the door head: every hood is drawn from it
    if kind == 'consoles':
        b.box(cx - 0.82, cx + 0.82, -0.32, -0.08, H + 0.10, H + 0.26, 'stone', skip=('+y',))
        for sx in (-0.72, 0.72):
            x = cx + sx
            b.prism_x(x - 0.07, x + 0.07, [(0.0, H - 0.35), (0.0, H + 0.10), (-0.30, H + 0.10), (-0.30, H),
                                          (-0.1, H - 0.25)], 'stone', skip_edges=(0,))
    elif kind == 'pediment':
        # brownstone entrance: tall consoles carry a deep hood and its cap
        b.box(cx - 0.95, cx + 0.95, -0.45, 0.0, H + 0.06, H + 0.24, 'stone', skip=('+y',))
        b.box(cx - 0.88, cx + 0.88, -0.38, 0.0, H + 0.24, H + 0.30, 'stone', skip=('+y',))
        for sx in (-0.78, 0.78):
            x = cx + sx
            b.prism_x(x - 0.09, x + 0.09, [(0.0, H - 0.6), (0.0, H + 0.06), (-0.42, H + 0.06), (-0.42, H - 0.08),
                                          (-0.2, H - 0.3), (-0.12, H - 0.6)], 'stone', skip_edges=(0,))
    elif kind == 'awning':
        # aluminium awning over the sidewalk door: sloped sheet, a valance and two tie rods
        z = H + 0.15
        b.prism_x(cx - 0.8, cx + 0.8, [(0.0, z + 0.35), (0.0, z + 0.25), (-0.95, z - 0.05), (-0.95, z + 0.05)], 'metal',
                  skip_edges=(0,))
        b.box(cx - 0.8, cx + 0.8, -0.97, -0.93, z - 0.2, z + 0.05, 'metal')
        for sx in (-0.7, 0.7):
            b.beam((cx + sx, -0.02, z + 0.6), (cx + sx, -0.9, z + 0.05), 0.02, 'metal')
    elif kind == 'portico':
        # frame house entry: two turned wood columns on the stoop cheeks carry a flat roof
        zc = zf + 0.12
        top = H + 0.3
        for sx in (-0.85, 0.85):
            x = cx + sx
            b.box(x - 0.1, x + 0.1, -0.88, -0.68, zc, zc + 0.12, 'window', 'cream', skip=('-z',))
            b.column(x, -0.78, 0.07, zc + 0.12, top - 0.1, 'window', mode='cream')
            b.box(x - 0.1, x + 0.1, -0.88, -0.68, top - 0.1, top, 'window', 'cream', skip=())
        # beams from the column heads back to the wall, so the soffit reads as framed, not a slab
        for x in (cx - 0.85, cx, cx + 0.85):
            b.box(x - 0.06, x + 0.06, -0.9, 0.0, top - 0.12, top, 'window', 'cream', skip=('+y', '+z'))
        b.box(cx - 1.0, cx + 1.0, -1.0, 0.0, top, top + 0.16, 'window', 'cream', skip=('+y',))   # frieze
        b.box(cx - 1.05, cx + 1.05, -1.05, 0.0, top + 0.16, top + 0.21, 'window', 'cream', skip=('+y', '-z'))  # crown
        b.box(cx - 1.05, cx + 1.05, -1.05, -1.0, top + 0.12, top + 0.16, 'window', 'cream', skip=('+y',))   # bed moulding
        # shed roof of painted tin falling to the street, and a gutter along its edge
        za, zr = top + 0.21, top + 0.5
        b.quad([(cx - 1.05, -1.05, za), (cx + 1.05, -1.05, za), (cx + 1.05, 0.0, zr), (cx - 1.05, 0.0, zr)],
               'cornice', (0, -0.3, 1))
        for sx, nx in ((-1.05, -1), (1.05, 1)):
            b.quad([(cx + sx, -1.05, za), (cx + sx, 0.0, za), (cx + sx, 0.0, zr)], 'cornice', (nx, 0, 0))
        b.box(cx - 1.08, cx + 1.08, -1.14, -1.05, za - 0.06, za + 0.03, 'metal', skip=('+y',))


def areaway(b):
    """Walk-down areaway: a pit in front of the basement with a stair along its front edge, a
    basement door and window, and an iron fence with a gate on the sidewalk. Returns the holes the
    ground floor's base wall needs."""
    x0, x1, d, depth = AREA
    zb = -depth
    door_x, win_x = x0 + 0.6, x1 - 1.0
    # pit walls (concrete, facing in), floor
    b.quad([(x0, -d, zb), (x0, 0.0, zb), (x0, 0.0, 0.0), (x0, -d, 0.0)], 'stone', (1, 0, 0))
    b.quad([(x1, 0.0, zb), (x1, -d, zb), (x1, -d, 0.0), (x1, 0.0, 0.0)], 'stone', (-1, 0, 0))
    b.quad([(x1, -d, zb), (x0, -d, zb), (x0, -d, 0.0), (x1, -d, 0.0)], 'stone', (0, 1, 0))
    b.quad([(x0, -d, zb), (x1, -d, zb), (x1, 0.0, zb), (x0, 0.0, zb)], 'stone', (0, 0, 1))
    b.parts.append(((x0, -d, zb), (x1, 0.0, 0.0)))
    # the house wall below the sidewalk, cut for the basement door and window
    hole_door = (door_x - 0.5, door_x + 0.5, zb, zb + 2.0)   # head at grade: 1.95 m clear under the frame
    hole_win = (win_x - 0.45, win_x + 0.45, zb + 1.1, zb + 1.8)
    b.wall(x0, x1, zb, 0.0, 0.0, [hole_door, hole_win], 'stone')
    b.reveal(*hole_door, 0.0, 0.12, 'stone')
    b.quad([(hole_door[0] + 0.05, 0.1, zb), (hole_door[1] - 0.05, 0.1, zb), (hole_door[1] - 0.05, 0.1, zb + 1.95),
            (hole_door[0] + 0.05, 0.1, zb + 1.95)], 'door', (0, -1, 0), 'door')
    b.box(hole_door[0], hole_door[0] + 0.05, 0.06, 0.12, zb, zb + 2.0, 'window', 'cream', skip=('+y', '-z', '+z', '-x'))
    b.box(hole_door[1] - 0.05, hole_door[1], 0.06, 0.12, zb, zb + 2.0, 'window', 'cream', skip=('+y', '-z', '+z', '+x'))
    b.box(hole_door[0] + 0.05, hole_door[1] - 0.05, 0.06, 0.12, zb + 1.95, zb + 2.0, 'window', 'cream', skip=('+y', '+z'))
    basement_window(b, win_x, zb + 1.1, 0.9, 0.7)
    # a landing at grade inside the gate, then the flight along the front edge down toward the door
    n, rise, tread, sw = AREA_RISERS, depth / AREA_RISERS, 0.25, 0.85
    sy0, sy1 = -d, -d + sw
    xl = x1 - AREA_LANDING
    b.box(xl, x1, sy0, sy1, -0.2, 0.0, 'stone', skip=('-z', '+x', '-y'))
    for i in range(n - 1):
        xa = xl - tread * (i + 1)
        b.box(xa, xa + tread, sy0, sy1, zb, -rise * (i + 1), 'stone', skip=('-z', '-y'))
        # dark steel nosing on each tread, so the flight reads as steps from above and at night
        b.box(xa - 0.02, xa + 0.04, sy0, sy1, -rise * (i + 1), -rise * (i + 1) + 0.025, 'metal', skip=('-z', '-y'))
    # pipe handrail on the open side of the flight, two posts
    top, bot = (xl, sy1 + 0.04), (xl - tread * (n - 1), sy1 + 0.04)
    b.beam((top[0], top[1], 0.9), (bot[0], bot[1], -rise * (n - 1) + 0.9), 0.025, 'metal')
    for px, pz in ((top[0], 0.0), (bot[0], -rise * (n - 1))):
        b.beam((px, top[1], pz), (px, top[1], pz + 0.9), 0.025, 'metal')
    # fence on the sidewalk: posts, top and bottom rails, pickets with points, a gate gap at the stair
    zt = 1.0
    gate = (x1 - AREA_LANDING + 0.02, x1 - 0.06)   # opens onto the landing
    runs = [((x0, -d), (gate[0], -d)), ((gate[1], -d), (x1, -d)), ((x0, -d), (x0, 0.0)), ((x1, -d), (x1, 0.0))]
    for p, q in runs:
        L = math.hypot(q[0] - p[0], q[1] - p[1])
        if L < 0.05:
            continue
        for z in (0.12, zt - 0.06):
            b.beam((p[0], p[1], z), (q[0], q[1], z), 0.03, 'metal')
        k = max(1, int(L / 0.13))
        for i in range(k + 1):
            t = i / k
            x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            b.beam((x, y, 0.0), (x, y, zt + 0.08), 0.018, 'metal')
    for x in (x0, gate[0], gate[1], x1):
        b.beam((x, -d, 0.0), (x, -d, zt + 0.15), 0.05, 'metal')
        b.box(x - 0.04, x + 0.04, -d - 0.04, -d + 0.04, zt + 0.15, zt + 0.2, 'metal')
    # the gate itself, standing half open into the pit
    gx = gate[0]
    b.beam((gx, -d, 0.15), (gx + 0.55, -d + 0.45, 0.15), 0.03, 'metal')
    b.beam((gx, -d, zt - 0.08), (gx + 0.55, -d + 0.45, zt - 0.08), 0.03, 'metal')
    for i in range(1, 5):
        t = i / 5
        x, y = gx + 0.55 * t, -d + 0.45 * t
        b.beam((x, y, 0.1), (x, y, zt), 0.018, 'metal')
    return [(x0, x1, -0.01, 0.94)]


def build_ground(v, with_area=False):
    st = STYLES[v]
    b = Builder(f'{KIT}_{v}_ground' + ('_areaway' if with_area else ''))
    segs = segments(st)
    poly = outline(st)
    zf = ZF[st['stoop']]
    slots = window_slots(st, ground=True)
    gh = ground_h(st)
    # parlor windows sit 0.75 m above the floor inside (the door sill), never below the water table
    sill_z, win_h = max(zf + 0.75, 1.0), 1.8
    door_local = DOOR_X + HX
    door_hole = (door_local - 0.55, door_local + 0.55, zf, zf + DOOR_H)
    base_top = 0.94
    area_holes = areaway(b) if with_area else []
    # walls: the base (stone, stucco or block) to base_top, the body above to the belt line
    base_mat = 'stone' if st['base'] in ('stone', 'stucco', 'block') else 'body'
    for i, (x, y, ang, L) in enumerate(segs):
        b.frame(x, y, ang)
        holes = [] if with_area else [(c - 0.45 * w, c + 0.45 * w, 0.2, 0.7) for s, c, w in slots if s == i]
        if i == 0:
            holes.append(door_hole)
            holes += [(h[0] + HX, h[1] + HX, h[2], h[3]) for h in area_holes]
        b.wall(0.0, L, 0.0, base_top, 0.0, holes, base_mat)
        if not with_area:
            for s, c, w in slots:
                if s == i:
                    basement_window(b, c, 0.2, 0.9 * w, 0.5)
    b.reset()
    if with_area:
        # inside the pit's outline the base wall rises from the sidewalk to the water table
        b.wall(AREA[0], AREA[1], 0.0, base_top, 0.0, [], base_mat)
    top = gh - 0.18 if st['belt'] else gh
    upper_mat = 'stone' if st['base'] == 'stucco' else 'body'   # an altered front is stuccoed to the belt line
    for i, (x, y, ang, L) in enumerate(segs):
        b.frame(x, y, ang)
        holes = [(c - w / 2, c + w / 2, sill_z, sill_z + win_h) for s, c, w in slots if s == i]
        if i == 0:
            holes.append(door_hole)
        b.wall(0.0, L, base_top, top, 0.0, holes, upper_mat)
        for k, (s, c, w) in enumerate(slots):
            if s == i:
                # no baked shades: coverings are per window now (facade_window.gdshader, FrontDresser)
                window(b, st, c, sill_z, w, win_h, pane=k, head=st['head'] in ('casing', 'incised', 'hood'))
                if st['grille']:
                    grille(b, c, sill_z, w, win_h)
    b.reset()
    # water table on the base, broken at a door that comes down to the sidewalk
    if zf < base_top:
        x, y, ang, L = segs[0]
        b.frame(x, y, ang)
        b.box(0.0, door_local - 0.55, -0.09, 0.0, 0.86, 0.96, 'stone', skip=('+y', '-z'))
        b.box(door_local + 0.55, L, -0.09, 0.0, 0.86, 0.96, 'stone', skip=('+y', '-z'))
        b.reset()
        if len(segs) > 1:
            b.band(poly[1:], 0.0, 0.09, 0.86, 0.96, 'stone')
    else:
        b.band(poly, 0.0, 0.09, 0.86, 0.96, 'stone')
    b.frame(segs[0][0], segs[0][1], segs[0][2])
    front_door(b, st, door_local, zf)
    b.reset()
    if st['stoop'] == 'high':
        stoop(b, DOOR_X, 5)
    elif st['stoop'] == 'low':
        stoop(b, DOOR_X, 3)
    else:
        b.box(DOOR_X - 0.65, DOOR_X + 0.65, -0.3, 0.0, 0.0, zf, 'stone', skip=('+y', '-z'))   # one step up
    if st['belt']:
        b.band(poly, 0.0, 0.08, gh - 0.18, gh, 'stone')
        b.band(poly, 0.0, 0.12, gh - 0.06, gh, 'stone')
    else:
        b.band(poly, 0.0, 0.04, gh - 0.1, gh, 'stone' if st['base'] != 'block' else 'window')
    door_hood(b, st, DOOR_X, zf)
    piers(b, st, 0.96, gh if not st['belt'] else gh - 0.18)
    if st['bay']:
        colonnettes(b, st, 0.96, gh - 0.18)
    downspout(b, 0.0, gh, kick=True)
    b.height = gh
    return b


def piers(b, st, z0, z1):
    """What marks the party walls: brick piers (a, c), quoined stone corners (b), corner boards (e)."""
    kind = st['piers']
    if kind == 'brick':
        for sx in (-1, 1):
            x0, x1 = (-HX, -HX + 0.22) if sx < 0 else (HX - 0.22, HX)
            b.box(x0, x1, -0.03, 0.0, z0, z1, 'body', skip=('+y', '-z', '+z', '-x' if sx < 0 else '+x'))
    elif kind == 'quoins':
        for sx in (-1, 1):
            z, k = z0, 0
            while z < z1 - 0.05:
                zz = min(z + 0.36, z1)
                w = 0.42 if k % 2 == 0 else 0.28
                x0, x1 = (-HX, -HX + w) if sx < 0 else (HX - w, HX)
                b.box(x0, x1, -0.05, 0.0, z + 0.015, zz - 0.015, 'stone', skip=('+y', '-x' if sx < 0 else '+x'))
                z, k = zz, k + 1
    elif kind == 'boards':
        for x in (-HX, HX - 0.12):
            b.box(x, x + 0.12, -0.03, 0.0, z0, z1, 'window', 'cream', skip=('+y', '-z', '+z'))


def colonnettes(b, st, z0, z1):
    """Thin round columns on the bay's two front corners, with a base and a capital each."""
    o = offset(outline(st), 0.05)
    for p in (o[2], o[3]):
        b.box(p[0] - 0.09, p[0] + 0.09, p[1] - 0.09, p[1] + 0.09, z0, z0 + 0.16, 'stone', skip=('-z',))
        b.column(p[0], p[1], 0.06, z0 + 0.16, z1 - 0.16, 'stone')
        b.box(p[0] - 0.1, p[0] + 0.1, p[1] - 0.1, p[1] + 0.1, z1 - 0.16, z1, 'stone')


def build_upper(v):
    st = STYLES[v]
    b = Builder(f'{KIT}_{v}_upper')
    segs = segments(st)
    poly = outline(st)
    slots = window_slots(st, ground=False)
    z0, h = 0.85, 1.75
    for i, (x, y, ang, L) in enumerate(segs):
        b.frame(x, y, ang)
        b.wall(0.0, L, 0.0, UPPER_H, 0.0, [(c - w / 2, c + w / 2, z0, z0 + h) for s, c, w in slots if s == i])
    shades = {'a': (0.45, 0.0, 0.8), 'b': (0.0, 0.3, 0.0, 0.6), 'c': (0.2, 0.0, 0.6, 0.0), 'd': (0.9, 0.5, 0.0),
              'e': (0.0, 0.7, 0.3)}[v]
    for k, (s, c, w) in enumerate(slots):
        x, y, ang, L = segs[s]
        b.frame(x, y, ang)
        window(b, st, c, z0, w, h, pane=k)
        if st['head'] == 'key':
            b.box(c - w / 2 - 0.14, c + w / 2 + 0.14, -0.06, 0.0, z0 + h + 0.26, z0 + h + 0.31, 'stone', skip=('+y',))
            for sx in (-1, 1):
                cx = c + sx * (w / 2 - 0.02)
                b.box(cx - 0.05, cx + 0.05, -0.05, 0.0, z0 - 0.2, z0 - 0.08, 'stone', skip=('+y', '+z'))
    b.reset()
    if st['bay']:
        b.band(poly, 0.0, 0.05, 0.0, 0.14, 'stone')            # floor line round the bay
        colonnettes(b, st, 0.14, UPPER_H)
    if st['head'] == 'soldier':
        b.band(poly, 0.0, 0.03, 0.0, 0.08, 'body')               # a plain brick string course
        b.band(poly, 0.0, 0.05, 0.08, 0.14, 'body')
    if st['head'] == 'casing':
        b.band(poly, 0.0, 0.03, 0.0, 0.14, 'window')             # floor-line board on the siding
        for s, c, w in slots:
            x, y, ang, L = segs[s]
            b.frame(x, y, ang)
            shutters(b, c, w, z0, h)
        b.reset()
    if st['window'] == 'alu':
        for s, c, w in slots[::2]:
            x, y, ang, L = segs[s]
            b.frame(x, y, ang)
            ac_sleeve(b, c, z0 - 0.62)
        b.reset()
    piers(b, st, 0.0, UPPER_H)
    downspout(b, 0.0, UPPER_H)
    return b


def ac_sleeve(b, cx, z):
    """Through-wall air conditioner sleeve under a window: a steel box standing out of the brick
    with a louvred face and a drip tray, the 1990s fix on altered fronts."""
    x0, x1 = cx - 0.33, cx + 0.33
    b.box(x0, x1, -0.12, 0.0, z, z + 0.42, 'metal', skip=('+y',))
    for i in range(6):
        zz = z + 0.06 + i * 0.06
        b.box(x0 + 0.04, x1 - 0.04, -0.14, -0.12, zz, zz + 0.025, 'metal', skip=('+y', '-x', '+x'))
    b.box(x0 + 0.05, x1 - 0.05, -0.16, 0.0, z - 0.03, z, 'metal', skip=('+y',))


def shutters(b, cx, w, z0, h):
    """Louvred wood shutters folded back beside a window on a frame house, painted like the door."""
    for x in (cx - w / 2 - 0.12 - 0.42, cx + w / 2 + 0.12):
        b.box(x, x + 0.42, -0.05, -0.025, z0, z0 + h, 'door', skip=('+y',))
        n = 7
        for i in range(n):
            z = z0 + 0.12 + (h - 0.24) * i / (n - 1)
            b.box(x + 0.05, x + 0.37, -0.065, -0.05, z - 0.03, z + 0.01, 'door', skip=('+y', '-x', '+x'))


def build_cornice(v):
    """Bracketed pressed metal (a, c), a deep brownstone cornice (b), a brick parapet with corbel
    courses (d), or a small wood cornice (e), each following the outline round a bay. The cap's
    top and back stay closed because the roofs are walkable."""
    st = STYLES[v]
    kind = st['cornice']
    b = Builder(f'{KIT}_{v}_cornice')
    poly = outline(st)
    segs = segments(st)
    H = CORNICE_H
    for (x, y, ang, L) in segs:
        b.frame(x, y, ang)
        b.wall(0.0, L, 0.0, 0.25 if kind != 'parapet' else H - 0.12, 0.0, [], 'body')
    b.reset()
    b.box(-HX, HX, 0.0, 0.3, 0.0, H - 0.1, 'body', skip=('-y', '-z', '+z', '-x', '+x'), part=False)
    if kind == 'parapet':
        b.band(poly, 0.0, 0.04, 0.2, 0.28, 'body')
        b.band(poly, 0.0, 0.08, 0.28, 0.36, 'body')
        b.band(poly, 0.0, 0.04, 0.36, 0.42, 'body')
        for p, q in zip(poly, poly[1:]):                                    # corbel table
            L = math.hypot(q[0] - p[0], q[1] - p[1])
            b.frame(p[0], p[1], math.atan2(q[1] - p[1], q[0] - p[0]))
            step = 0.2 * min(1.0, W / 7.0)
            k = int(L / step)
            for j in range(k):
                x = (L - k * step) / 2 + j * step + step * 0.25
                b.box(x, x + step * 0.5, -0.1, -0.04, 0.12, 0.2, 'body', skip=('+y', '+z'))
                if j < k - 1:                                                # second, staggered row
                    b.box(x + step * 0.5, x + step, -0.06, -0.0, 0.04, 0.12, 'body', skip=('+y', '+z'))
        b.reset()
        b.band(poly, -0.3, 0.07, H - 0.12, H, 'stone', back=True)        # coping
        downspout(b, 0.0, 0.32, head=True)
        return b
    scale = {'bracket': 1.0, 'heavy': 1.35, 'wood': 0.7}[kind]
    mat = 'cornice'
    top = 0.85 if kind != 'wood' else 0.7
    b.band(poly, 0.0, 0.08, 0.25, top, mat)                            # frieze
    b.band(poly, 0.0, 0.10, 0.25, 0.31, mat)                           # foot moulding
    b.band(poly, 0.0, 0.035, 0.22, 0.25, mat)                          # bed moulding
    proj = 0.46 * scale
    prof = [(0.0, 0.32), (0.0, top + 0.07), (-proj, top + 0.07), (-proj, top - 0.01),
            (-proj * 0.52, top - 0.19), (-0.12, 0.42), (-0.08, 0.32)]
    bw = 0.11 * scale
    spacing = {'bracket': 1.3, 'heavy': 1.5, 'wood': 1.6}[kind]
    for p, q in zip(poly, poly[1:]):
        L = math.hypot(q[0] - p[0], q[1] - p[1])
        b.frame(p[0], p[1], math.atan2(q[1] - p[1], q[0] - p[0]))
        n = max(1, round(L / spacing))
        xs = [L / 2] if L < 0.9 else [0.18 + (L - 0.36) * i / n for i in range(n + 1)]
        for x in xs:
            b.prism_x(x - bw, x + bw, list(reversed(prof)), mat, skip_edges=(len(prof) - 2,))
        if True:
            for xa, xb in zip(xs, xs[1:]):
                a0, a1 = xa + bw + 0.03, xb - bw - 0.03
                k = max(1, int((a1 - a0) / (0.16 * min(1.0, W / 7.0))))
                step = (a1 - a0) / k
                for j in range(k):
                    x = a0 + step * (j + 0.25)
                    b.box(x, x + step * 0.5, -0.17, -0.08, top - 0.09, top, mat, skip=('+y', '+z'))
                if a1 - a0 > 0.7 * min(1.0, W / 7.0):
                    b.box(a0 + 0.06, a1 - 0.06, -0.11, -0.08, 0.40, top - 0.15, mat, skip=('+y',))
        if len(poly) == 2:   # a flat front: a deep end console at each party wall closes the cornice
            for xa in (0.0, L - 0.16):
                b.box(xa, xa + 0.16, -0.12, 0.0, 0.32, top - 0.22, mat, skip=('+y',))
                b.box(xa, xa + 0.16, -0.2, 0.0, top - 0.22, top, mat, skip=('+y',))
    b.reset()
    if kind != 'wood':
        b.band(poly, 0.0, 0.17, top, top + 0.03, mat)
    b.band(poly, 0.0, proj + 0.04, top + 0.03, top + 0.11, mat)        # soffit
    b.band(poly, 0.0, proj + 0.10, top + 0.11, top + 0.21, mat)        # crown
    b.band(poly, -0.3, proj + 0.14, top + 0.21, max(H, top + 0.27), mat, back=True)  # cap, walkable
    downspout(b, 0.0, 0.32, head=True)
    return b


def build_mansard():
    """A Second Empire mansard top for any flat front (variety pass, 2026-12-11): a short bracketed
    cornice, then a steep slate slope with a dormer over each window bay, a crest, and the attic
    block behind it back to MANSARD_DEPTH, its party-wall sides closed for when a neighbour is lower."""
    st = STYLES['a']
    b = Builder(f'{KIT}_m_cornice')
    z_eave, z_top, y_top = 0.6, 2.7, 0.85
    ys = lambda z: (z - z_eave) / (z_top - z_eave) * y_top   # the slope's depth at height z
    b.wall(-HX, HX, 0.0, 0.3, 0.0, [], 'body')
    b.box(-HX, HX, -0.10, 0.0, 0.22, 0.32, 'cornice', skip=('+y',))
    n = 8   # brackets: the same count at every width
    for i in range(n + 1):
        x = -HX + 0.15 + (W - 0.3) * i / n
        b.prism_x(x - 0.06, x + 0.06, [(0.0, 0.32), (-0.08, 0.32), (-0.26, 0.48), (-0.26, 0.5), (0.0, 0.5)],
                  'cornice', skip_edges=(4,))
    b.box(-HX, HX, -0.32, 0.0, 0.5, z_eave, 'cornice', skip=('+y',))
    # dormers over the upper floors' window bays
    slots = window_slots(STYLES['a'], ground=False)
    zd0, zd1, yf = 0.9, 2.25, 0.05
    dormers = []
    for s_, c, w in slots:
        cx, hw = c - HX, w / 2 + 0.18
        dormers.append((cx - hw, cx + hw))
        b.frame(0.0, yf, 0.0)
        win = (cx - w * 0.42, cx + w * 0.42, zd0 + 0.18, zd1 - 0.12)
        b.wall(cx - hw, cx + hw, zd0, zd1, 0.0, [win], 'cornice')
        window(b, st, cx, win[2], win[1] - win[0], win[3] - win[2], head=False, sill=False)
        b.reset()
        for sx, nx in ((-hw, -1), (hw, 1)):     # cheeks back to the slope
            x = cx + sx
            b.quad([(x, yf, zd0), (x, ys(zd0), zd0), (x, ys(zd1), zd1), (x, yf, zd1)], 'cornice', (nx, 0, 0))
        b.box(cx - hw - 0.08, cx + hw + 0.08, yf - 0.12, ys(zd1 + 0.16), zd1, zd1 + 0.16, 'cornice')  # cap
        b.quad([(cx - hw - 0.08, yf - 0.12, zd1 + 0.16), (cx + hw + 0.08, yf - 0.12, zd1 + 0.16),
                (cx, ys(zd1 + 0.5), zd1 + 0.5)], 'cornice', (0, -1, 0.6))    # little pediment
        b.quad([(cx + hw + 0.08, yf - 0.12, zd1 + 0.16), (cx + hw + 0.08, ys(zd1 + 0.16), zd1 + 0.16),
                (cx, ys(zd1 + 0.5), zd1 + 0.5)], 'roof', (1, 0, 0.5))
        b.quad([(cx - hw - 0.08, ys(zd1 + 0.16), zd1 + 0.16), (cx - hw - 0.08, yf - 0.12, zd1 + 0.16),
                (cx, ys(zd1 + 0.5), zd1 + 0.5)], 'roof', (-1, 0, 0.5))
    # the slope, cut round each dormer
    xs = sorted({-HX, HX, *[d for pr in dormers for d in pr]})
    for xa, xb in zip(xs, xs[1:]):
        mid = (xa + xb) / 2
        inside = any(d0 < mid < d1 for d0, d1 in dormers)
        bands = [(z_eave, zd0), (zd1 + 0.16, z_top)] if inside else [(z_eave, z_top)]
        for za, zb in bands:
            b.quad([(xa, ys(za), za), (xb, ys(za), za), (xb, ys(zb), zb), (xa, ys(zb), zb)], 'roof', (0, -1, 0.45))
    b._part((-HX, 0.0, z_eave), (HX, y_top, z_top))
    # crest and the attic block behind
    b.box(-HX, HX, y_top - 0.06, y_top + 0.14, z_top, MANSARD_H, 'cornice', skip=('-x', '+x'))
    b.quad([(-HX, y_top + 0.14, MANSARD_H), (HX, y_top + 0.14, MANSARD_H), (HX, MANSARD_DEPTH, MANSARD_H),
            (-HX, MANSARD_DEPTH, MANSARD_H)], 'roof', (0, 0, 1))
    prof = [(0.0, 0.0), (0.0, z_eave), (y_top, z_top), (y_top + 0.14, MANSARD_H), (MANSARD_DEPTH, MANSARD_H), (MANSARD_DEPTH, 0.0)]
    b.quad([(-HX, y, z) for y, z in reversed(prof)], 'body', (-1, 0, 0))
    b.quad([(HX, y, z) for y, z in prof], 'body', (1, 0, 0))
    b.quad([(-HX, MANSARD_DEPTH, 0.0), (HX, MANSARD_DEPTH, 0.0), (HX, MANSARD_DEPTH, MANSARD_H),
            (-HX, MANSARD_DEPTH, MANSARD_H)], 'body', (0, 1, 0))
    b._part((-HX, 0.0, 0.0), (HX, MANSARD_DEPTH, MANSARD_H))
    return b


def build_roof(k):
    """What stands on a flat roof behind the front, for the skyline (variety pass, 2026-12-11).
    1: two chimney stacks on the party walls and a soil vent; 2: a stair bulkhead and one stack;
    3: no masonry (frame houses): vent pipes and a TV antenna. Origin on the roof deck at the front."""
    b = Builder(f'{KIT}_roof_{k}')
    b.parts.append(((-HX, -0.3, -0.01), (HX, 10.0, 0.0)))     # the deck they stand on (the mass behind)

    def stack(x0, x1, y0, y1, h):
        b.box(x0, x1, y0, y1, 0.0, h, 'body', skip=('-z',))
        b.box(x0 - 0.05, x1 + 0.05, y0 - 0.05, y1 + 0.05, h, h + 0.1, 'stone', skip=())
        for i, x in enumerate((x0 + 0.12, x1 - 0.32)):
            b.column(x + 0.1, (y0 + y1) / 2, 0.08, h + 0.1, h + 0.38 - 0.08 * i, 'metal', sides=6)

    def vent(x, y, h):
        b.column(x, y, 0.05, 0.0, h, 'metal', sides=6)
        b.box(x - 0.08, x + 0.08, y - 0.08, y + 0.08, h, h + 0.06, 'metal')

    if k == 1:
        stack(-HX + 0.05, -HX + 0.85, 3.2, 3.75, 2.5)
        stack(HX - 0.75, HX - 0.05, 6.0, 6.5, 2.2)
        vent(0.6, 4.5, 1.4)
    elif k == 2:
        x0, x1, y0, y1, h = -0.4, 1.6, 4.5, 7.0, 2.5
        b.box(x0, x1, y0, y1, 0.0, h, 'body', skip=('-z',))
        b.box(x0 - 0.12, x1 + 0.12, y0 - 0.12, y1 + 0.12, h, h + 0.14, 'cornice')
        b.quad([(x0 + 0.3, y0 - 0.01, 0.05), (x0 + 1.2, y0 - 0.01, 0.05), (x0 + 1.2, y0 - 0.01, 2.1),
                (x0 + 0.3, y0 - 0.01, 2.1)], 'door', (0, -1, 0), 'door')
        stack(-HX + 0.05, -HX + 0.85, 3.4, 3.95, 2.3)
        vent(2.4, 3.0, 1.2)
    else:
        vent(-1.2, 3.5, 1.3)
        vent(1.5, 5.0, 1.0)
        mx, my = HX - 1.0, 4.0
        b.beam((mx, my, 0.0), (mx, my, 3.4), 0.05, 'metal')
        b.box(mx - 0.25, mx + 0.25, my - 0.25, my + 0.25, 0.0, 0.05, 'metal')
        for z, half in ((2.6, 0.9), (2.95, 0.7), (3.25, 0.5)):
            b.beam((mx - half, my, z), (mx + half, my, z), 0.03, 'metal')
            for sx in (-1, 1):
                b.beam((mx + sx * half, my - 0.25, z), (mx + sx * half, my + 0.25, z), 0.02, 'metal')
    return b


# ---- checks ----------------------------------------------------------------------------------

def floating(parts, gap=0.002):
    """Parts whose AABB touches no other part, directly or through others."""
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


# ---- Godot scenes ----------------------------------------------------------------------------

def g(x, y, z):
    """Blender (x, y, z) to Godot (x, z, -y)."""
    return (x, z, -y)


def colliders(v, module):
    """Boxes (centre, size) and convex hulls in Godot space. The facade's own collision only: the
    building mass behind it carries the rest."""
    boxes, hulls = [], []
    if v == 'm':
        hulls.append([g(x, y, z) for x in (-HX, HX) for y, z in
                      [(0.0, 0.0), (0.0, 0.6), (0.85, 2.7), (0.85, MANSARD_H), (MANSARD_DEPTH, MANSARD_H), (MANSARD_DEPTH, 0.0)]])
        return boxes, hulls
    if v == 'roof':
        def rbox(x0, x1, y0, y1, z0, z1):
            boxes.append((g((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, z1 - z0, y1 - y0)))
        if module == '1':
            rbox(-HX + 0.05, -HX + 0.85, 3.2, 3.75, 0.0, 2.6)
            rbox(HX - 0.75, HX - 0.05, 6.0, 6.5, 0.0, 2.3)
        elif module == '2':
            rbox(-0.4, 1.6, 4.5, 7.0, 0.0, 2.64)
            rbox(-HX + 0.05, -HX + 0.85, 3.4, 3.95, 0.0, 2.4)
        return boxes, hulls
    st = STYLES[v]

    def box(x0, x1, y0, y1, z0, z1):
        boxes.append((g((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, z1 - z0, y1 - y0)))

    def bay_hull(z0, z1):
        if st['bay']:
            o = outline(st)[1:-1]
            hulls.append([g(p[0], p[1], z) for p in o for z in (z0, z1)])
    h = {'ground': ground_h(st), 'ground_areaway': ground_h(st), 'upper': UPPER_H, 'cornice': CORNICE_H}[module]
    box(-HX, HX, 0.0, 0.3, 0.0, h)
    if module.startswith('ground'):
        bay_hull(0.0, h)
        zf = ZF[st['stoop']]
        risers = {'high': 5, 'low': 3, 'none': 0}[st['stoop']]
        if risers:
            cx, inner, cheek, tread, rise = DOOR_X, 0.75, 0.2, 0.28, 0.18
            land = 1.1 if risers >= 5 else 0.9
            box(cx - inner, cx + inner, -land, 0.0, 0.0, zf)
            for i in range(1, risers):
                yt = -land - tread * (i - 1)
                box(cx - inner, cx + inner, yt - tread, yt, 0.0, zf - rise * i)
            front = -land - tread * (risers - 1)
            rail = (0.78 if risers >= 5 else 0.85) + 0.12
            foot = (rise + 0.3) if risers >= 5 else zf * 0.5 + 0.12
            prof = [(0.0, 0.0), (front - 0.08, 0.0), (front - 0.08, foot + rail), (-land, zf + 0.12 + rail), (0.0, zf + 0.12 + rail)]
            for x0 in (cx - inner - cheek, cx + inner):
                hulls.append([g(x, y, z) for x in (x0, x0 + cheek) for y, z in prof])
        else:
            box(DOOR_X - 0.65, DOOR_X + 0.65, -0.3, 0.0, 0.0, zf)
        if module == 'ground_areaway':
            x0, x1, d, depth = AREA
            box(x0, x1, -d, 0.0, -depth - 0.2, -depth)                 # pit floor
            box(x0 - 0.2, x0, -d, 0.0, -depth, 0.0)                    # pit side walls and front
            box(x1, x1 + 0.2, -d, 0.0, -depth, 0.0)
            box(x0, x1, -d - 0.2, -d, -depth, 0.0)
            n, rise, tread = AREA_RISERS, depth / AREA_RISERS, 0.25
            xl = x1 - AREA_LANDING
            box(xl, x1, -d, -d + 0.85, -0.2, 0.0)                       # landing at grade
            for i in range(n - 1):
                xa = xl - tread * (i + 1)
                box(xa, xa + tread, -d, -d + 0.85, -depth, -rise * (i + 1))
            box(x0, xl + 0.02, -d - 0.03, -d + 0.03, 0.0, 1.1)          # fence, sidewalk side; gate open
            box(x1 - 0.06, x1, -d - 0.03, -d + 0.03, 0.0, 1.1)
            box(x0 - 0.03, x0 + 0.03, -d, 0.0, 0.0, 1.1)
            box(x1 - 0.03, x1 + 0.03, -d, 0.0, 0.0, 1.1)
    elif module == 'upper':
        bay_hull(0.0, UPPER_H)
    else:
        bay_hull(0.0, 0.3)
        if st['cornice'] == 'parapet':
            box(-HX, HX, -0.07, 0.3, h - 0.12, h)
        else:
            proj = 0.46 * {'bracket': 1.0, 'heavy': 1.35, 'wood': 0.7}[st['cornice']]
            top = 0.85 if st['cornice'] != 'wood' else 0.7
            ys = [p[1] for p in offset(outline(st), proj + 0.14)]
            box(-HX, HX, min(ys), 0.0, top + 0.03, max(h, top + 0.27))
    return boxes, hulls


AREAWAY_OK = True   # set per width in main()


def modules_of(v):
    if v == 'm':
        return ['cornice']
    if v == 'roof':
        return ['1', '2', '3']
    return ['ground', 'upper', 'cornice'] + (['ground_areaway'] if STYLES[v]['areaway'] and AREAWAY_OK else [])


def write_scenes(v, report):
    os.makedirs(SCENE_DIR, exist_ok=True)
    tex = dict(TEX_COMMON, **TEX[v])
    for module in modules_of(v):
        name = f'{KIT}_{v}_{module}{SFX}'
        surf = report[name]['surfaces']
        boxes, hulls = colliders(v, module)
        L = ['[gd_scene format=3]', '',
             f'[ext_resource type="PackedScene" path="res://assets/models/buildings/{name}.glb" id="glb"]']
        for m in surf:
            L.append(f'[ext_resource type="Texture2D" path="res://assets/textures/{tex[m]}.png" id="t_{m}"]')
            nm = normal_for(tex[m])
            if nm:
                L.append(f'[ext_resource type="Texture2D" path="res://assets/textures/normals/{nm}.png" id="n_{m}"]')
                sh = nm.replace('_normal', '_shade')
                L.append(f'[ext_resource type="Texture2D" path="res://assets/textures/normals/{sh}.png" id="s_{m}"]')
        if 'window' in surf:
            L.append('[ext_resource type="Shader" path="res://shaders/facade_window.gdshader" id="sh_win"]')
        L.append('')
        for m in surf:
            if m == 'window':   # lit at night by the window shader, like the whitebox walls
                L += [f'[sub_resource type="ShaderMaterial" id="m_{m}"]', f'resource_name = "{m}"',
                      'shader = ExtResource("sh_win")', f'shader_parameter/albedo_tex = ExtResource("t_{m}")',
                      'shader_parameter/lit_by_hour = PackedFloat32Array(%s)' % ', '.join(str(x) for x in LIT_BY_HOUR), '']
                continue
            L += [f'[sub_resource type="StandardMaterial3D" id="m_{m}"]', f'resource_name = "{m}"',
                  f'albedo_texture = ExtResource("t_{m}")']
            if normal_for(tex[m]):
                L += ['normal_enabled = true', f'normal_texture = ExtResource("n_{m}")',
                      # painted bevel: joints in shadow, dark lower lip (multiply, UV1)
                      'detail_enabled = true', 'detail_blend_mode = 3', f'detail_albedo = ExtResource("s_{m}")']
            L += ['texture_filter = 2', 'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '']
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


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = {}
    anchors = {}   # module -> width, height and its openings, for HouseAssembler and FrontDresser
    objs = []
    global AREAWAY_OK
    jobs = []   # (sfx, width, window width, areaway ok, builder)
    for sfx, w, ww, types, area_ok in WIDTHS:
        set_width(sfx, w, ww)
        AREAWAY_OK = area_ok
        for v in types:
            jobs += [(sfx, w, ww, area_ok, lambda v=v: build_ground(v)), (sfx, w, ww, area_ok, lambda v=v: build_upper(v)),
                     (sfx, w, ww, area_ok, lambda v=v: build_cornice(v))]
            if STYLES[v]['areaway'] and area_ok:
                jobs.append((sfx, w, ww, area_ok, lambda v=v: build_ground(v, with_area=True)))
        jobs.append((sfx, w, ww, area_ok, build_mansard))
        for k in (1, 2, 3):
            jobs.append((sfx, w, ww, area_ok, lambda k=k: build_roof(k)))
    for sfx, w, ww, area_ok, build in jobs:
            set_width(sfx, w, ww)
            AREAWAY_OK = area_ok
            b = build()
            if b.anchors or getattr(b, 'height', None):
                anchors[b.name] = {'width': W, 'height': getattr(b, 'height', None) or UPPER_H, 'anchors': b.anchors}
            parts = list(b.parts)
            o = b.mesh()
            me = o.data
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
            bm.to_mesh(me)
            bm.free()
            lo = [min(x.co[i] for x in me.vertices) for i in range(3)]
            hi = [max(x.co[i] for x in me.vertices) for i in range(3)]
            used = sorted({p.material_index for p in me.polygons})
            report[o.name] = {
                'tris': tris(o), 'floating': len(floating(parts)), 'parts': len(parts),
                'size_m': [round(hi[i] - lo[i], 3) for i in range(3)],
                'min': [round(x, 3) for x in lo], 'max': [round(x, 3) for x in hi],
                'surfaces': [MATS[i] for i in used],
            }
            objs.append(o)
    for k, r in report.items():
        print(f"{k:40s} {r['tris']:5d} tris  floating {r['floating']}  size {r['size_m']}")
    with open(REPORT, 'w') as f:
        json.dump(report, f, indent=1, sort_keys=True)
    os.makedirs(os.path.dirname(ANCHORS), exist_ok=True)
    with open(ANCHORS, 'w') as f:
        json.dump(anchors, f, indent=1, sort_keys=True)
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
                export_vertex_color='ACTIVE', export_all_vertex_colors=False,
                export_animations=False, export_cameras=False, export_lights=False)
        for sfx, w, ww, types, area_ok in WIDTHS:
            set_width(sfx, w, ww)
            AREAWAY_OK = area_ok
            for v in list(types) + ['m', 'roof']:
                write_scenes(v, report)
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=BLEND)


if __name__ == '__main__':
    main()
