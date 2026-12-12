"""Front dressing kit (Phase 3B, bible 10_art_direction.md pass 5 "Lived in"): small pieces that hang
on any building front that has room for them, placed by FrontDresser
(game/scripts/util/front_dresser.gd) from the openings each facade module exports
(game/data/buildings/rowhouse_anchors.json) and the catalog in game/data/tuning/front_dressing.tres.

Every piece is drawn at its real size, front toward Blender -Y (Godot +Z), with its origin where it
mounts:
  window_head   top centre of a window opening, on the wall face (awnings)
  window_sill   bottom centre of a window opening, on the wall face (planter, AC is the street kit's)
  window_face   bottom centre of a window opening, on the wall face; drawn 1 x 1 m and scaled to the
                opening (grille, board-up)
  in_window     bottom centre of the opening at the outer glass; sits in the reveal (box fan, signs)
  wall          the point on the wall it is screwed to (dish, flag, numbers, mailboxes, buzzer)
Pieces that fit an opening are drawn for a 1.0 m wide window; the dresser stretches them across
0.6 to 1.4 m (catalog fit ranges).

One material, 'dress': window_dress_kit.png (tools/texture_bake/author_dressing.py) times the vertex
colour. Paintable faces carry alpha 1 in the vertex colour and the dresser paints them per house;
everything else stays white (its own colours in the atlas).

Usage: /tmp/bv13/bin/python assets/blender/dressing/front_dressing.py [-- --no-export]
"""
import json
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'texture_bake'))
sys.path.insert(0, os.path.join(ROOT, 'assets', 'blender'))
import topology  # noqa: E402
from author_dressing import REGIONS  # noqa: E402  (atlas regions, px)

EXPORT_DIR = os.path.join(ROOT, 'game', 'assets', 'models', 'dressing')
SCENE_DIR = os.path.join(ROOT, 'game', 'scenes', 'dressing')
BLEND = os.path.join(HERE, 'front_dressing.blend')
REPORT = os.path.join(HERE, 'front_dressing_report.json')
ATLAS = 256


class Piece:
    def __init__(self, name, regions=None, material='dress'):
        self.name = name
        self.regions = regions or REGIONS
        self.material = material
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new('UVMap')
        self.col = self.bm.loops.layers.float_color.new('Col')

    def face(self, pts, region, want, paint=False, sub=None, shade=1.0):
        """sub = (u0, u1): the share of the region across this face takes, so a strip of faces (the
        flag's folds) reads one picture instead of repeating it on every face."""
        vs = [self.bm.verts.new(Vector(p)) for p in pts]
        f = self.bm.faces.new(vs)
        f.normal_update()
        if want is not None and f.normal.dot(Vector(want)) < 0:
            f.normal_flip()
        # fit the face's own extent to the region: measure along two axes in its plane
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[ax]
        cos = [l.vert.co for l in f.loops]
        ua = [c[a] for c in cos]
        vb = [c[b] for c in cos]
        x0, y0, x1, y1 = self.regions[region]
        flip_u = (ax == 1 and n[1] > 0) or (ax == 0 and n[0] < 0)   # read left to right from the front
        for l in f.loops:
            fu = (l.vert.co[a] - min(ua)) / max(max(ua) - min(ua), 1e-6)
            fv = (l.vert.co[b] - min(vb)) / max(max(vb) - min(vb), 1e-6)
            if sub is not None:
                fu = sub[0] + fu * (sub[1] - sub[0])
                if len(sub) == 4:   # (u0, u1, v0, v1): a panel takes its own patch of the region
                    fv = sub[2] + fv * (sub[3] - sub[2])
            if flip_u:
                fu = 1 - fu
            px = x0 + 0.5 + fu * (x1 - x0 - 1)
            py = y1 - 0.5 - fv * (y1 - y0 - 1)
            l[self.uv].uv = (px / ATLAS, 1 - py / ATLAS)
            l[self.col] = (shade, shade, shade, 1.0 if paint else 0.0)   # shade: a baked bevel tone
        return f

    def box(self, x0, x1, y0, y1, z0, z1, region, paint=False, skip=(), sub_y=None):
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
                self.face(pts, region, n, paint, sub=sub_y if k in ('-y', '+y') else None)

    def beam(self, p0, p1, w, region, paint=False):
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
            self.face([c[i], c[j], e[j], e[i]], region, tuple(fc - mid), paint)
        self.face(list(reversed(c)), region, tuple(-d), paint)
        self.face(e, region, tuple(d), paint)

    def prism_x(self, x0, x1, profile, region, paint=False, skip_edges=()):
        a = [(x0, y, z) for y, z in profile]
        b = [(x1, y, z) for y, z in profile]
        self.face(list(reversed(a)), region, (-1, 0, 0), paint)
        self.face(b, region, (1, 0, 0), paint)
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
            self.face([a[i], a[j], b[j], b[i]], region, tuple(out), paint)

    def mesh(self):
        me = bpy.data.meshes.new(self.name + '_mesh')
        self.topology = topology.clean(self.bm, weld=0.0001)   # fine weld: cards are thin   # no T-junction cracks, hidden duplicates or slivers
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(bpy.data.materials.get(self.material) or bpy.data.materials.new(self.material))
        if me.color_attributes:
            me.color_attributes.active_color = me.color_attributes[0]
            me.color_attributes.render_color_index = me.color_attributes.active_color_index
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


# ---- pieces --------------------------------------------------------------------------------------
# Real sizes: aluminium window awnings stand 0.6 m and project 0.75 m; a 20-inch box fan is 0.52 m
# square and 0.12 m deep; an 18-inch DBS dish is 0.46 x 0.5 m; a house flag is 0.9 x 1.5 m on a
# 1.5 m pole; wall mailboxes are about 0.3 x 0.36 m; a card sign 0.5 x 0.25 m.

def awning_alu():
    """Aluminium window awning, the 1960s kind on half the rowhouses in the city: a ribbed sloped
    sheet, two solid cheeks, a scalloped valance, two struts back to the wall."""
    p = Piece('dress_awning_alu')
    hw, pr, top, bot = 0.6, 0.75, 0.55, 0.05
    prof = [(0.0, top), (0.0, top - 0.04), (-pr, bot - 0.04), (-pr, bot)]
    p.prism_x(-hw, hw, prof, 'awning_alu', True, skip_edges=(0,))
    for k in range(5):   # ribs standing proud of the sheet
        x = -hw + 0.1 + k * (2 * hw - 0.2) / 4
        p.prism_x(x - 0.015, x + 0.015, [(0.0, top), (-pr, bot), (-pr, bot + 0.025), (0.0, top + 0.025)],
                  'awning_alu', True, skip_edges=(3,))
    for sx in (-hw, hw):   # cheeks
        p.face([(sx, 0.0, top), (sx, 0.0, bot - 0.2), (sx, -pr, bot - 0.15), (sx, -pr, bot)], 'awning_alu',
               (1 if sx > 0 else -1, 0, 0), True)
        p.face([(sx, 0.0, top), (sx, 0.0, bot - 0.2), (sx, -pr, bot - 0.15), (sx, -pr, bot)], 'awning_alu',
               (-1 if sx > 0 else 1, 0, 0), True)
    # valance: a strip of scallops along the front edge
    n = 8
    for i in range(n):
        x0 = -hw + 2 * hw * i / n
        x1 = x0 + 2 * hw / n
        pts = [(x0, -pr - 0.005, bot), (x1, -pr - 0.005, bot), (x1, -pr - 0.005, bot - 0.1),
               ((x0 + x1) / 2, -pr - 0.005, bot - 0.15), (x0, -pr - 0.005, bot - 0.1)]
        p.face(pts, 'awning_alu', (0, -1, 0), True)
        p.face(list(reversed(pts)), 'awning_alu', (0, 1, 0), True)
    for sx in (-hw + 0.08, hw - 0.08):
        p.beam((sx, 0.0, -0.35), (sx, -pr + 0.05, bot + 0.02), 0.02, 'steel', True)
    return p, 'window_head'


def awning_canvas():
    """Canvas awning on a pipe frame, the corner-store kind shrunk to a window: the slope bellies
    a little between the wall bar and the front bar, a scalloped valance hangs off the front, the
    cheeks are canvas too, and the pipe frame shows under it."""
    p = Piece('dress_awning_canvas')
    hw, pr, top, bot = 0.62, 0.7, 0.5, 0.0
    mid = (-pr * 0.5, (top + bot) * 0.5 - 0.04)           # the belly
    p.prism_x(-hw, hw, [(0.0, top), (0.0, top - 0.02), (mid[0], mid[1] - 0.02), mid], 'awning_canvas', True,
              skip_edges=(0, 2))
    p.prism_x(-hw, hw, [mid, (mid[0], mid[1] - 0.02), (-pr, bot - 0.02), (-pr, bot)], 'awning_canvas', True,
              skip_edges=(0,))
    # valance: scallops along the front, both sides drawn
    n = 7
    for i in range(n):
        x0 = -hw + 2 * hw * i / n
        x1 = x0 + 2 * hw / n
        pts = [(x0, -pr - 0.005, bot), (x1, -pr - 0.005, bot), (x1, -pr - 0.005, bot - 0.14),
               ((x0 + x1) / 2, -pr - 0.005, bot - 0.2), (x0, -pr - 0.005, bot - 0.14)]
        p.face(pts, 'awning_canvas', (0, -1, 0), True, sub=(i / n, (i + 1) / n))
        p.face(list(reversed(pts)), 'awning_canvas', (0, 1, 0), True, sub=(i / n, (i + 1) / n))
    for sx in (-hw, hw):
        tri = [(sx, 0.0, top), (sx, mid[0], mid[1]), (sx, -pr, bot), (sx, 0.0, top - 0.3)]
        p.face(tri, 'awning_canvas', (1 if sx > 0 else -1, 0, 0), True)
        p.face(list(reversed(tri)), 'awning_canvas', (-1 if sx > 0 else 1, 0, 0), True)
        p.beam((sx, 0.0, top - 0.55), (sx, -pr + 0.02, bot - 0.02), 0.022, 'paint_flat')   # side struts
    p.beam((-hw, -pr + 0.01, bot - 0.02), (hw, -pr + 0.01, bot - 0.02), 0.025, 'paint_flat')  # front bar
    return p, 'window_head'


def planter():
    """Window box on two steel brackets in front of the sill: painted planks, geraniums and ivy
    spilling over the front."""
    p = Piece('dress_planter')
    hw, y0, y1, z0, z1 = 0.5, -0.09, -0.3, -0.3, -0.1
    p.box(-hw, hw, y1, y0, z0, z1, 'planter_box', True, skip=('+y',))
    # the plants: leaf clumps of different heights and depths so the top line breaks up, a few
    # taller stems poking above, and ivy trailing over the front at different lengths
    clumps = [(-0.4, 0.18, 0.16, 0.0), (-0.22, 0.24, 0.26, 0.03), (-0.04, 0.2, 0.18, -0.02),
              (0.13, 0.26, 0.3, 0.02), (0.33, 0.22, 0.2, -0.01), (0.44, 0.12, 0.12, 0.02)]
    for x, w, h, dy in clumps:
        p.box(x - w / 2, x + w / 2, y1 + 0.02 + dy, y0 - 0.03 + dy, z1, z1 + h, 'planter_plants', skip=('-z',))
        p.box(x - w / 2 + 0.05, x + w / 2 - 0.05, y1 + 0.06 + dy, y0 - 0.07 + dy, z1 + h, z1 + h + 0.06,
              'planter_plants', skip=('-z',))
    for x, h in ((-0.3, 0.42), (0.05, 0.38), (0.24, 0.46)):
        p.box(x - 0.04, x + 0.04, (y0 + y1) / 2 - 0.03, (y0 + y1) / 2 + 0.03, z1 + h - 0.1, z1 + h,
              'planter_plants', skip=('-z',))
    for x, ln in ((-0.36, 0.08), (-0.18, 0.18), (0.02, 0.12), (0.2, 0.18), (0.4, 0.1)):   # no deeper than the old ivy (room_below 0.45)
        p.face([(x - 0.05, y1 - 0.01, z1), (x + 0.05, y1 - 0.01, z1), (x + 0.03, y1 - 0.01, z0 - ln),
                (x - 0.03, y1 - 0.01, z0 - ln + 0.05)], 'planter_plants', (0, -1, 0))
    for x in (-hw + 0.1, hw - 0.1):
        p.beam((x, 0.0, z0 - 0.12), (x, y1 + 0.04, z0), 0.02, 'steel', True)
    return p, 'window_sill'


def grille():
    """Scissor-pattern security grille over a ground-floor window, drawn 1 x 1 m: top and bottom
    tracks, side bars, crossing diagonal straps."""
    p = Piece('dress_grille')
    y0, y1 = -0.06, -0.035
    p.box(-0.5, 0.5, y0, y1, 0.97, 1.0, 'steel', True, skip=('+y',))
    p.box(-0.5, 0.5, y0, y1, 0.0, 0.03, 'steel', True, skip=('+y',))
    p.box(-0.5, -0.48, y0, y1, 0.0, 1.0, 'steel', True, skip=('+y',))
    p.box(0.48, 0.5, y0, y1, 0.0, 1.0, 'steel', True, skip=('+y',))
    n = 5
    for i in range(n + 1):
        x = -0.5 + i / n
        for d in (-1, 1):
            xe = x + d * 0.2
            if -0.5 <= xe <= 0.5:
                p.beam((x, (y0 + y1) / 2, 0.03), (xe, (y0 + y1) / 2, 0.97), 0.014, 'steel', True)
        p.box(x - 0.008, x + 0.008, y0 - 0.006, y1, 0.0, 1.0, 'steel', True, skip=('+y',))
    return p, 'window_face'


def board_up():
    """Plywood screwed over an empty unit's window, drawn 1 x 1 m: the sheet and two 2x4 battens."""
    p = Piece('dress_board_up')
    p.box(-0.5, 0.5, -0.022, 0.0, 0.0, 1.0, 'plywood', skip=('+y',))
    for z in (0.18, 0.78):
        p.box(-0.5, 0.5, -0.06, -0.022, z, z + 0.09, 'plywood', skip=('+y',))
    return p, 'window_face'


def box_fan():
    """A 20-inch box fan standing in the lower sash: grey plastic box, the guard on the front,
    the carry handle on top."""
    p = Piece('dress_box_fan')
    s, d = 0.52, 0.12
    p.box(-s / 2, s / 2, -d, -d + 0.005, 0.0, s, 'fan_face', skip=('+y',))
    p.box(-s / 2, s / 2, -d + 0.005, 0.0, 0.0, s, 'fan_body', skip=('+y', '-y'))
    p.box(-0.1, 0.1, -d / 2 - 0.02, -d / 2 + 0.02, s, s + 0.04, 'fan_body', skip=('-z',))
    return p, 'in_window'


def sat_dish():
    """An 18-inch satellite dish on a wall bracket: plate, arm out from the wall, an oval reflector
    tipped up toward the southern sky, the feed arm and LNB. Every other house had one by 2003."""
    p = Piece('dress_sat_dish')
    p.box(-0.06, 0.06, -0.02, 0.0, -0.09, 0.09, 'dish_arm', skip=('+y',))
    p.beam((0.0, -0.01, 0.0), (0.0, -0.32, 0.05), 0.035, 'dish_arm')
    p.beam((0.0, -0.32, 0.05), (0.0, -0.34, 0.18), 0.03, 'dish_arm')
    # reflector: a shallow oval cone, its rim tipped 30 degrees up, facing -y
    cx, cy, cz = 0.0, -0.38, 0.32
    n, rx, rz, depth = 12, 0.23, 0.25, 0.06
    tilt = math.radians(30)

    def at(u, v, w):   # local (across, up, out) on the dish to piece space
        y = -w * math.cos(tilt) + v * math.sin(tilt)
        z = w * math.sin(tilt) + v * math.cos(tilt)
        return (cx + u, cy + y, cz + z)
    rim = [at(rx * math.cos(2 * math.pi * i / n), rz * math.sin(2 * math.pi * i / n), 0.0) for i in range(n)]
    centre = at(0.0, 0.0, -depth)
    for i in range(n):
        a, b = rim[i], rim[(i + 1) % n]
        p.face([centre, a, b], 'dish_face', tuple(Vector(at(0, 0, 1)) - Vector(at(0, 0, 0))))
        p.face([centre, b, a], 'dish_arm', tuple(Vector(at(0, 0, -1)) - Vector(at(0, 0, 0))))
    lnb = at(0.0, -0.16, 0.34)
    p.beam(at(0.0, -0.24, 0.0), lnb, 0.02, 'dish_arm')
    p.box(lnb[0] - 0.035, lnb[0] + 0.035, lnb[1] - 0.05, lnb[1] + 0.03, lnb[2] - 0.035, lnb[2] + 0.035, 'fan_body')
    return p, 'wall'


def flag():
    """A house flag on a 1.5 m pole out of a wall bracket at 45 degrees, hanging in three folds."""
    p = Piece('dress_flag')
    p.box(-0.05, 0.05, -0.02, 0.0, -0.08, 0.08, 'flag_pole', skip=('+y',))
    a = math.radians(45)
    L = 1.5
    tip = (0.0, -L * math.cos(a), L * math.sin(a))
    p.beam((0.0, -0.02, 0.0), tip, 0.025, 'flag_pole')
    # the fly hangs from the pole between 0.35 and 1.4 m along it, 0.9 m deep, in six folds that
    # swing out and back so each catches the light differently; the hem droops toward the fly end
    s0, s1, drop, n = 0.35, 1.4, 0.9, 6
    pts = []
    for k in range(n + 1):
        t = s0 + (s1 - s0) * k / n
        x = 0.07 * (1 if k % 2 else -1) * (0.6 + 0.4 * k / n)
        pts.append((x, -t * math.cos(a), t * math.sin(a), drop + 0.06 * k / n))
    for k in range(n):
        (x0, y0, z0, d0), (x1, y1, z1, d1) = pts[k], pts[k + 1]
        quad = [(x0, y0, z0 - d0), (x1, y1, z1 - d1), (x1, y1, z1), (x0, y0, z0)]
        sub = (1 - (k + 1) / n, 1 - k / n)    # hoist (the canton) at the pole end
        p.face(quad, 'flag', (1, 0, 0), sub=sub)
        p.face(list(reversed(quad)), 'flag', (-1, 0, 0), sub=sub)
    return p, 'wall'


def numbers(k):
    """Brass house numbers on a black plate, 0.25 m square."""
    p = Piece('dress_numbers_%d' % k)
    p.box(-0.125, 0.125, -0.02, 0.0, 0.0, 0.25, 'numbers_%d' % k, skip=('+y',))
    return p, 'wall'


def mailbox(count):
    """Wall mailboxes beside a door, one per apartment, stacked: black-painted steel with a hinged
    lid and a name card, 0.3 x 0.36 m each."""
    p = Piece('dress_mailbox_%d' % count)
    w, h, gap = 0.3, 0.36, 0.04
    for i in range(count):
        z = i * (h + gap)
        p.box(-w / 2, w / 2, -0.1, 0.0, z, z + 0.3, 'mailbox', True, skip=('+y',))
        p.prism_x(-w / 2 - 0.01, w / 2 + 0.01, [(0.0, z + 0.3), (0.0, z + h), (-0.12, z + 0.31), (-0.12, z + 0.28)],
                  'paint_flat', True, skip_edges=(0,))
    return p, 'wall'


def buzzer():
    """Intercom panel for a house split into apartments: speaker and three buttons."""
    p = Piece('dress_buzzer')
    p.box(-0.07, 0.07, -0.03, 0.0, 0.0, 0.22, 'buzzer', skip=('+y',))
    p.box(-0.08, 0.08, -0.01, 0.0, -0.01, 0.23, 'steel', skip=('+y', '-y'))
    return p, 'wall'


def sign(k):
    """A hardware-store card sign taped inside the glass, 0.5 x 0.25 m."""
    p = Piece('dress_sign_%d' % k)
    p.box(-0.25, 0.25, -0.004, 0.0, 0.0, 0.25, 'sign_%d' % k, skip=('+y',))
    for x in (-0.22, 0.22):
        p.box(x - 0.03, x + 0.03, -0.006, -0.004, 0.22, 0.26, 'tape', skip=('+y',))
    return p, 'in_window'


# ---- the openable blind (game/scripts/interaction/blind.gd lays these out per window) --------------
# A 2-inch aluminium venetian blind, the cheap kind in every rental: 50 mm slats on a 42 mm pitch
# so they overlap when shut, a 25 mm head rail with a valance, a weighted bottom rail, a tilt wand
# and a lift cord. Parts are drawn 1.0 m wide and stretched across the window by the script; the
# slat stays a single crowned strip (4 tris) because a window holds about 40 of them.

def blind_rail():
    """Head rail: a 1 in. steel channel, 60 mm deep, with end caps and the tilter housing at the wand
    end; its underside is baked dark so it reads as a box, not a strip. Origin at its top centre."""
    p = Piece('dress_blind_rail')
    p.box(-0.5, 0.5, -0.03, 0.03, -0.028, 0.0, 'paint_flat', True, skip=('-z',))
    p.face([(-0.5, -0.03, -0.028), (0.5, -0.03, -0.028), (0.5, 0.03, -0.028), (-0.5, 0.03, -0.028)],
           'paint_flat', (0, 0, -1), True, shade=0.55)
    for x0, x1 in ((-0.5, -0.49), (0.49, 0.5)):                                    # end caps
        p.box(x0, x1, -0.033, 0.033, -0.031, 0.003, 'paint_flat', True, )
    return p, 'blind_part'


def blind_slat():
    """One slat, 50 mm deep and 1 mm thick, crowned 5 mm, centred on its own tilt axis. The top is
    lit and the underside baked dark, so a hanging blind reads as a stack of curved slats with a
    shadow line under each, not a flat striped card."""
    p = Piece('dress_blind_slat')
    w, d, c, t = 0.5, 0.025, 0.005, 0.0012
    p.face([(-w, -d, 0.0), (w, -d, 0.0), (w, 0.0, c), (-w, 0.0, c)], 'paint_flat', (0, 0, 1), True)
    p.face([(-w, 0.0, c), (w, 0.0, c), (w, d, 0.0), (-w, d, 0.0)], 'paint_flat', (0, 0, 1), True)
    p.face([(-w, -d, -t), (w, -d, -t), (w, 0.0, c - t), (-w, 0.0, c - t)], 'paint_flat', (0, 0, -1), True, shade=0.62)
    p.face([(-w, 0.0, c - t), (w, 0.0, c - t), (w, d, -t), (-w, d, -t)], 'paint_flat', (0, 0, -1), True, shade=0.62)
    p.face([(-w, -d, -t), (w, -d, -t), (w, -d, 0.0), (-w, -d, 0.0)], 'paint_flat', (0, -1, 0), True, shade=0.8)
    p.face([(-w, d, -t), (w, d, -t), (w, d, 0.0), (-w, d, 0.0)], 'paint_flat', (0, 1, 0), True, shade=0.8)
    for x, n in ((-w, -1), (w, 1)):                                                 # closed ends
        p.face([(x, -d, -t), (x, 0.0, c - t), (x, 0.0, c), (x, -d, 0.0)], 'paint_flat', (n, 0, 0), True, shade=0.8)
        p.face([(x, 0.0, c - t), (x, d, -t), (x, d, 0.0), (x, 0.0, c)], 'paint_flat', (n, 0, 0), True, shade=0.8)
    return p, 'blind_part'


def blind_bottom():
    """Bottom rail: a heavier rolled channel than a slat so it hangs straight, with end caps.
    Origin at its centre."""
    p = Piece('dress_blind_bottom')
    p.box(-0.5, 0.5, -0.028, 0.028, -0.01, 0.01, 'paint_flat', True, skip=('-z',))
    p.face([(-0.5, -0.028, -0.01), (0.5, -0.028, -0.01), (0.5, 0.028, -0.01), (-0.5, 0.028, -0.01)],
           'paint_flat', (0, 0, -1), True, shade=0.6)
    for x0, x1 in ((-0.5, -0.492), (0.492, 0.5)):
        p.box(x0, x1, -0.03, 0.03, -0.012, 0.012, 'paint_flat', True)
    return p, 'blind_part'


def blind_wand():
    """Tilt wand hanging from the rail's +X end, 0.6 m, with a hook at the top. Origin at its top."""
    p = Piece('dress_blind_wand')
    p.box(-0.005, 0.005, -0.005, 0.005, -0.6, -0.03, 'paint_flat', True)
    p.box(-0.003, 0.003, -0.003, 0.003, -0.03, 0.0, 'paint_flat', True, )
    return p, 'blind_part'


def blind_cord():
    """A ladder or lift cord: 3 mm square, 1 m down from its origin; the blind stretches it to the
    bottom rail. Four of them hold the slats, at the slats' front and back edges."""
    p = Piece('dress_blind_cord')
    p.box(-0.0015, 0.0015, -0.0015, 0.0015, -1.0, 0.0, 'paint_flat', True, skip=('+z', '-z'))
    return p, 'blind_part'


def blind_pull():
    """The lift cord's pull at the rail's left end: a doubled cord 0.5 m down to a plastic tassel."""
    p = Piece('dress_blind_pull')
    for x in (-0.004, 0.004):
        p.box(x - 0.0012, x + 0.0012, -0.0012, 0.0012, -0.5, 0.0, 'paint_flat', True, skip=('+z', '-z'))
    p.box(-0.009, 0.009, -0.009, 0.009, -0.545, -0.5, 'paint_flat', True, )
    return p, 'blind_part'


PIECES = [awning_alu, awning_canvas, planter, grille, board_up, box_fan, sat_dish, flag,
          lambda: numbers(0), lambda: numbers(1), lambda: numbers(2), lambda: numbers(3),
          lambda: mailbox(1), lambda: mailbox(2), lambda: mailbox(3), buzzer,
          lambda: sign(0), lambda: sign(1), lambda: sign(2), lambda: sign(3),
          blind_rail, blind_slat, blind_bottom, blind_wand, blind_cord, blind_pull]


def write_scene(name):
    L = ['[gd_scene format=3]', '',
         f'[ext_resource type="PackedScene" path="res://assets/models/dressing/{name}.glb" id="glb"]',
         '[ext_resource type="Texture2D" path="res://assets/textures/window_dress_kit.png" id="t"]', '',
         '[sub_resource type="StandardMaterial3D" id="m"]', 'resource_name = "dress"',
         'vertex_color_use_as_albedo = true', 'albedo_texture = ExtResource("t")', 'texture_filter = 2',
         'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', 'cull_mode = 0', '',
         f'[node name="{name}" type="Node3D"]', '', '[node name="model" parent="." instance=ExtResource("glb")]', '',
         f'[node name="{name}" parent="model" index="0"]', 'surface_material_override/0 = SubResource("m")', '']
    with open(os.path.join(SCENE_DIR, name + '.tscn'), 'w') as f:
        f.write('\n'.join(L))


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    report = {}
    objs = []
    for fn in PIECES:
        p, mount = fn()
        o = p.mesh()
        me = o.data
        lo = [min(v.co[i] for v in me.vertices) for i in range(3)]
        hi = [max(v.co[i] for v in me.vertices) for i in range(3)]
        tris = sum(len(f.vertices) - 2 for f in me.polygons)
        # Godot space (x, z, -y): what the dresser needs to fit a piece
        report[o.name] = {'tris': tris, 'mount': mount,
                          'size_m': [round(hi[0] - lo[0], 3), round(hi[2] - lo[2], 3), round(hi[1] - lo[1], 3)],
                          'min': [round(lo[0], 3), round(lo[2], 3), round(-hi[1], 3)],
                          'max': [round(hi[0], 3), round(hi[2], 3), round(-lo[1], 3)]}
        objs.append(o)
        print(f"{o.name:26s} {tris:4d} tris  {mount:12s} size {report[o.name]['size_m']}")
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
