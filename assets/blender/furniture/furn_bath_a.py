"""The walk-up bathroom set, round 2: furn_tub_a, furn_toilet_a, furn_sink_a.

References, listed before the block-out (L-008, L-018, first_pass line 1). A Port Carver walk-up bathroom
in 2003 kept what the 1920s plumber put in and whatever the landlord replaced since:
- furn_tub_a: a 5 ft cast-iron roll-rim clawfoot (60 x 30 in, rim 24 in). One closed shell: the outside
  flares up from a rounded underside to a rolled rim, the glazed basin goes down inside to a floor set
  toward the drain end, the far end sloping for a back. Four claw-and-ball feet (a cast leg ending in a
  paw whose claws hold a ball), a wall-type faucet on the inside of the drain end (a bridge between hot
  and cold valves, cross handles, a spout bent down), the two supply legs going out through the end and
  down to the floor, a rubber plug on a chain lying in the basin. Outside: cream landlord paint over the
  iron. Inside: white glaze with a rust drip from under the spout to the drain.
- furn_toilet_a: a 1960s-70s close-coupled round-front toilet (tank 19.5 in wide, rim 15 in). Foot and
  bowl as one glazed shell, swept from the floor ring over the trapway waist to the rim and down inside
  to the water; the deck behind the bowl that carries the tank; the tank with rounded corners and its lid
  overhanging; a chrome trip lever on a round escutcheon; an ivory plastic seat down on the rim, its lid
  up, leaning on the tank, two hinges; the floor bolt caps; a chrome supply tube up from a stop valve on
  the wall into the tank's bottom.
- furn_sink_a: a 1940s pedestal sink (22 x 18 in, rim 33 in) with separate hot and cold taps. Pedestal
  swept from an oval foot to a flared top under the basin; basin with a straight back to the wall, a flat
  rim and a deck behind the bowl for the taps, a low splash along the wall; two taps (round base, stem,
  cross handle with a red or blue disc, a short spout turned down); the trap arm and its flange at the
  wall behind the pedestal; two supply tubes up from stop valves on the wall.

Detail class (bible 11 "Detail marks importance"): these fill ordinary walk-up flats, so they stay lean
(60 to 90% of the Medium prop budget, 200-800 tris) and repeat across thousands of units.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_bath_a_tex.py first:
    python assets/blender/furniture/furn_bath_a.py [-- --export] [--no-save]
--export writes game/assets/models/furniture/<piece>.glb (no images: the scenes' materials carry the
textures) with LOD0 and the hand-built <piece>_lod1 / _lod2, and the Godot scenes
game/scenes/furniture/<piece>.tscn with their colliders. Prints tris and QC counts as JSON and writes
furn_bath_a_report.json next to itself.

Conventions (game/assets/models/README.md, R2): front faces Blender -Y (Godot +Z), the back (+Y) goes
against the wall, lowest point at z = 0, centred on x. Material slots: 0 'china', 1 'metal'; every LOD
carries both, in that order. Every surface is UV'd at 128 px/m or less (measured again below). Joints
(L-035, first_pass line 5): measured in joints_mm. Material slots are set after every bevel. Mesh quality:
each LOD goes through assets/blender/topology.py clean() (L-033) and is triangulated with beauty.
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402
import furn_bath_a_layout as L  # noqa: E402

TEX = json.load(open(os.path.join(HERE, 'furn_bath_a_tex.json')))
PX_M = TEX['px_per_m']
SLOTS = ['china', 'metal']
CONTACT = 0.0025
MATS = []
PIECES = ['furn_tub_a', 'furn_toilet_a', 'furn_sink_a']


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
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


def sheet_m(slot):
    w, h = TEX[slot]['size_px']
    return w / PX_M, h / PX_M


# ---------------------------------------------------------------- geometry helpers
def se_pts(cx, cy, a, b, n, z, N, n_back=None, k_len=1.5):
    """N points round a superellipse (|x/a|^n + |y/b|^n = 1), starting at +x, counter-clockwise seen from
    above. n_back: another exponent for the back half (y > cy), squarer, so a basin's back meets the wall.
    Spaced by turning angle plus k_len radians per metre of edge, so the tight ends get the points and the
    silhouette stays round where it curves (uniform parameter steps left the tub's ends as big facets)."""
    M = 720
    dense = []
    for k in range(M):
        t = 2 * math.pi * k / M
        c, s = math.cos(t), math.sin(t)
        nn = n_back if (n_back and s > 1e-9) else n
        dense.append(Vector((cx + a * math.copysign(abs(c) ** (2 / nn), c),
                             cy + b * math.copysign(abs(s) ** (2 / nn), s), z)))
    w = [0.0]
    for k in range(M):
        p0, p1, p2 = dense[k - 1], dense[k], dense[(k + 1) % M]
        d0, d1 = (p1 - p0), (p2 - p1)
        turn = abs(math.atan2(d0.x * d1.y - d0.y * d1.x, d0.x * d1.x + d0.y * d1.y)) if d0.length and d1.length else 0.0
        w.append(w[-1] + turn + k_len * d1.length)
    total = w[-1]
    out, j = [], 0
    for k in range(N):
        target = total * k / N
        while w[j + 1] < target:
            j += 1
        f = (target - w[j]) / max(w[j + 1] - w[j], 1e-12)
        out.append(dense[j].lerp(dense[(j + 1) % M], f))
    return out


class Loft:
    """Rings of N points joined band by band, optionally capped at both ends: one closed shell. Keeps
    each vertex's ring and index so the UVs can run round the rings ('cyl') or from above ('top')."""

    def __init__(self, bm, rings, cap0=True, cap1=True, loop=False):
        self.bm = bm
        self.N = len(rings[0])
        self.pts = rings
        self.v = [[bm.verts.new(p) for p in r] for r in rings]
        self.where = {}
        for i, r in enumerate(self.v):
            for k, vv in enumerate(r):
                self.where[vv] = (i, k)
        self.bands = []   # bands[i][j]: between ring i and i+1, column j
        pairs = list(zip(range(len(rings)), range(1, len(rings))))
        if loop:
            pairs.append((len(rings) - 1, 0))
        for a, b in pairs:
            ra, rb = self.v[a], self.v[b]
            self.bands.append([bm.faces.new((ra[j], ra[(j + 1) % self.N], rb[(j + 1) % self.N], rb[j]))
                               for j in range(self.N)])
        self.caps = []
        if cap0 and not loop:
            self.caps.append(bm.faces.new(self.v[0]))
        if cap1 and not loop:
            self.caps.append(bm.faces.new(list(reversed(self.v[-1]))))
        self.col = {f: j for band in self.bands for j, f in enumerate(band)}
        self.lens = []
        for r in rings:
            acc = [0.0]
            for k in range(self.N):
                acc.append(acc[-1] + (r[(k + 1) % self.N] - r[k]).length)
            self.lens.append(acc)

    def faces(self, bands=None):
        idx = range(len(self.bands)) if bands is None else bands
        return [f for i in idx for f in self.bands[i]]

    def uv_cyl(self, faces, slot, u0, u_span, v0, v_h, z0, z1):
        """u round each ring (scaled so no ring is denser than 1 m per m), v up from z0 (squeezed so
        z0..z1 fits v_h, never denser)."""
        uv = self.bm.loops.layers.uv.verify()
        tw, th = sheet_m(slot)
        rings = sorted({self.where[l.vert][0] for f in faces for l in f.loops})
        span = min(u_span, min(self.lens[i][-1] for i in rings))   # every ring maps to this length
        kv = min(1.0, v_h / max(z1 - z0, 1e-6))
        for f in faces:
            j = self.col.get(f, -1)
            for l in f.loops:
                i, k = self.where[l.vert]
                s = self.lens[i][self.N] if (j == self.N - 1 and k == 0) else self.lens[i][k]
                u = u0 + s / self.lens[i][-1] * span
                l[uv].uv = (u / tw, (v0 + (l.vert.co.z - z0) * kv) / th)


def uv_top(bm, faces, slot, origin, uv0):
    """Planar from above: (x, y) - origin lands at uv0 (sheet metres)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    for f in faces:
        for l in f.loops:
            l[uv].uv = ((uv0[0] + l.vert.co.x - origin[0]) / tw, (uv0[1] + l.vert.co.y - origin[1]) / th)


def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_box(bm, faces, slot, rect):
    """Box-project by dominant axis into rect (u0, v0, u1, v1, sheet metres), squeezed to fit, never
    denser than 1 m per m (as furn_fridge_a.py uv_band)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = sheet_m(slot)
    u0, v0, u1, v1 = rect
    groups = {}
    for f in faces:
        ax = dominant(f.normal)
        groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
    for fs in groups.values():
        ax = dominant(fs[0].normal)
        pts = [planar(l.vert.co, ax) for f in fs for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        ku = min(1.0, (u1 - u0 - 0.02) / max(a1 - a0, 1e-6))
        kv = min(1.0, (v1 - v0 - 0.02) / max(b1 - b0, 1e-6))
        for f in fs:
            for l in f.loops:
                a, b = planar(l.vert.co, ax)
                l[uv].uv = ((u0 + 0.01 + (a - a0) * ku) / tw, (v0 + 0.01 + (b - b0) * kv) / th)


def uv_band(bm, faces, slot, band):
    """A whole metal band (v range in metres), box-projected and squeezed into it."""
    uv_box(bm, faces, slot, (0.0, band[0], sheet_m(slot)[0], band[1]))


def set_slot(faces, slot):
    for f in faces:
        f.material_index = SLOTS.index(slot)


def recalc(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()


def smooth_group(faces):
    group = set(faces)
    for f in group:
        f.smooth = True
        for e in f.edges:
            if any(g not in group for g in e.link_faces):
                e.smooth = False


def obj_from(bm, name, shade=None):
    """Material index per face is already set. shade: face -> vertex grey (sRGB bytes, L-032)."""
    recalc(bm)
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


def down_dark(k=0.7, under=-0.5):
    """Faces looking down are darker: the lower bevel reads as shadow (L-027, L-041)."""
    return lambda f: k if f.normal.z < under else 1.0


def box(name, x0, y0, z0, x1, y1, z1, slot, rect=None, band=None, shade=None, rot_z=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    if rot_z:
        c = Vector(((x0 + x1) / 2, (y0 + y1) / 2, 0.0))
        bmesh.ops.rotate(bm, verts=bm.verts, cent=c, matrix=Matrix.Rotation(rot_z, 3, 'Z'))
    recalc(bm)
    set_slot(bm.faces, slot)
    if band:
        uv_band(bm, list(bm.faces), slot, band)
    else:
        uv_box(bm, list(bm.faces), slot, rect or L.TILE)
    return obj_from(bm, name, shade or down_dark())


def cyl(name, x, y, z0, z1, r, seg, slot, band=None, rect=None, r1=None, shade=None):
    """Upright turned part (round hardware is turned, never a box: first_pass line 2)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r1 is None else r1,
                          depth=z1 - z0, matrix=Matrix.Translation((x, y, (z0 + z1) / 2)))
    recalc(bm)
    set_slot(bm.faces, slot)
    smooth_group([f for f in bm.faces if abs(f.normal.z) < 0.9])
    if band:
        uv_band(bm, list(bm.faces), slot, band)
    else:
        uv_box(bm, list(bm.faces), slot, rect or L.TILE)
    return obj_from(bm, name, shade or down_dark())


def tube(name, pts, up, r, sides, slot, band):
    """A pipe along a planar path (the plane square to `up`), mitred at the bends, capped."""
    bm = bmesh.new()
    pts = [Vector(p) for p in pts]
    up = Vector(up).normalized()
    sec = [(r * math.cos(2 * math.pi * (i + 0.5) / sides), r * math.sin(2 * math.pi * (i + 0.5) / sides))
           for i in range(sides)]
    rings = []
    for i, p in enumerate(pts):
        d_in = (pts[i] - pts[i - 1]).normalized() if i > 0 else None
        d_out = (pts[i + 1] - pts[i]).normalized() if i < len(pts) - 1 else None
        t = (d_in + d_out).normalized() if d_in and d_out else (d_in or d_out)
        side = t.cross(up).normalized()
        seg = (d_in or d_out).cross(up).normalized()
        k = 1.0 / max(0.3, side.dot(seg))
        rings.append([bm.verts.new(p + side * (sa * k) + up * sb) for sa, sb in sec])
    walls = []
    for a, b in zip(rings, rings[1:]):
        walls += [bm.faces.new((a[i], a[(i + 1) % sides], b[(i + 1) % sides], b[i])) for i in range(sides)]
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    recalc(bm)
    set_slot(bm.faces, slot)
    smooth_group(walls)
    uv_band(bm, list(bm.faces), slot, band)
    return obj_from(bm, name, down_dark(0.72, -0.4))


def ring_at(rings, z, j_from, j_to):
    """(cx, a) of a ring spec list linearly between rings j_from and j_to at height z."""
    ra, rb = rings[j_from], rings[j_to]
    t = (z - ra[-1]) / (rb[-1] - ra[-1])
    return tuple(ra[i] + (rb[i] - ra[i]) * t for i in range(len(ra)))


# ---------------------------------------------------------------- furn_tub_a
def tub_shell(lod):
    N = {0: 18, 1: 12, 2: 8}[lod]   # round 2: 18 so the rolled ends read round, not as a bow
    specs = L.TUB_RINGS if lod < 2 else [L.TUB_RINGS[i] for i in (0, 2, 3, 5, 7, 9)]
    outer_n = L.TUB_OUTER if lod < 2 else 2
    rings = [se_pts(cx, 0.0, a, b, L.TUB_N, z, N) for (cx, a, b, z) in specs]
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    outer = lf.faces(range(outer_n))
    inner = lf.faces(range(outer_n, len(lf.bands)))
    under_cap, floor_cap = lf.caps
    set_slot(bm.faces, 'china')
    set_slot([under_cap], 'metal')
    lf.uv_cyl(outer, 'china', 0.02, L.TUB_OUT_SPAN, L.TUB_OUT_V[0] + 0.01,
              L.TUB_OUT_V[1] - L.TUB_OUT_V[0] - 0.02, 0.0, L.TUB_RINGS[L.TUB_OUTER][3])
    uv_top(bm, inner + [floor_cap], 'china', (-L.TUB_A, -L.TUB_B), L.TUB_IN_UV0)
    uv_band(bm, [under_cap], 'metal', L.IRON_V)
    smooth_group(outer + inner)
    lower_in = set(lf.faces(range(len(lf.bands) - 2, len(lf.bands))))

    def shade(f):
        if f is under_cap:
            return 0.6
        if f.normal.z < -0.3:
            return 0.8     # the rounded underside and the roll's underside: shadow
        if f in lower_in:
            return 0.9     # the basin's lower wall: a step darker, so its depth reads from the doorway
        return 1.0
    return obj_from(bm, 'shell', shade)


def tub_foot(i, fx, fy, lod):
    sx, sy = math.copysign(1, fx), math.copysign(1, fy)
    d = Vector((sx * 0.8, sy * 0.6, 0.0)).normalized()
    base = Vector((fx, fy, 0.0))
    # leg top (inside the shell), shank, ankle, paw spread over the ball, claw tips round it
    rows = [(0.0, 0.225, 0.027), (0.044, 0.104, 0.015), (0.056, 0.058, 0.03), (0.058, 0.04, 0.022)]
    if lod:
        rows = rows[:3]
    sides = 5 if lod < 2 else 4
    rings = []
    for off, z, r in rows:
        c = base + d * off
        rings.append([Vector((c.x + r * math.cos(2 * math.pi * k / sides + 0.3),
                              c.y + r * math.sin(2 * math.pi * k / sides + 0.3), z)) for k in range(sides)])
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    set_slot(bm.faces, 'china')
    lf.uv_cyl(list(bm.faces), 'china', 0.02 + i * 0.4, 0.3, L.TUB_OUT_V[0] + 0.01,
              L.TUB_OUT_V[1] - L.TUB_OUT_V[0] - 0.02, 0.0, L.TUB_RINGS[L.TUB_OUTER][3])
    smooth_group(lf.faces())
    leg = obj_from(bm, f'leg_{i}', down_dark(0.68, -0.3))
    bc = base + d * L.TUB_FOOT_OUT
    bm = bmesh.new()
    seg, rng = (6, 3) if lod == 0 else (5, 3)
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rng, radius=L.TUB_BALL_R,
                              matrix=Matrix.Translation((bc.x, bc.y, L.TUB_BALL_R)))
    # flatten the lowest pole onto the floor (a ball resting, not balancing on a point)
    for v in bm.verts:
        v.co.z = max(v.co.z, 0.0)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    recalc(bm)
    set_slot(bm.faces, 'china')
    uv_box(bm, list(bm.faces), 'china', (0.02 + i * 0.4, L.TUB_OUT_V[0], 0.3 + i * 0.4, L.TUB_OUT_V[0] + 0.08))
    smooth_group(list(bm.faces))
    ball = obj_from(bm, f'ball_{i}', down_dark(0.66, -0.3))
    return [leg, ball]


def tub_inner_x(z):
    """x of the basin's -x end wall at height z (between the roll's inner lip and the next ring down)."""
    cx, a, _b, _z = ring_at(L.TUB_RINGS, z, 6, 7)
    return cx - a


def tub_faucet(lod):
    xb = tub_inner_x(L.TUB_TAP_Z) + 0.055   # clear of the end wall's facets at the valves
    zt = L.TUB_TAP_Z
    ty = L.TUB_TAP_Y
    parts = [tube('bridge', [(xb, -ty - 0.028, zt), (xb, ty + 0.028, zt)], (0, 0, 1), 0.015,
                  6 if lod == 0 else 4, 'metal', L.CHROME_V)]
    for k, sy in enumerate((-1, 1)):
        y = sy * ty
        parts.append(tube(f'supply_{k}', [(xb, y, zt), (L.TUB_SUPPLY_X, y, zt), (L.TUB_SUPPLY_X, y, 0.0)],
                          (0, 1, 0), 0.0095, 4, 'metal', L.CHROME_V))
        if lod == 0:
            parts.append(box(f'stem_{k}', xb - 0.007, y - 0.007, zt + 0.012, xb + 0.007, y + 0.007, zt + 0.046,
                             'metal', band=L.CHROME_V))
            # the cross turned 45 degrees, as a quarter turn leaves it, so its arms clear the end wall
            for c, (hx, hy) in (('a', (0.028, 0.0055)), ('b', (0.0055, 0.028))):
                parts.append(box(f'cross_{c}_{k}', xb - hx, y - hy, zt + 0.04, xb + hx, y + hy, zt + 0.051,
                                 'metal', band=L.CHROME_V, rot_z=math.radians(45)))
    sx_tip = L.TUB_SPOUT_TIP[0]
    parts.append(tube('spout', [(xb, 0.0, zt), (xb + 0.045, 0.0, zt + 0.012), (sx_tip, 0.0, zt - 0.03)],
                      (0, 1, 0), 0.011, 4, 'metal', L.CHROME_V))
    if lod == 0:
        fz = L.TUB_RINGS[-1][3]
        px, py = L.TUB_DRAIN[0] + 0.09, 0.07
        parts.append(cyl('plug', px, py, fz, fz + 0.013, 0.021, 6, 'metal', band=L.RUBBER_V, r1=0.017))
        a, b = Vector((px - 0.012, py - 0.006, fz + 0.012)), Vector((xb + 0.004, 0.02, zt - 0.014))
        parts.append(tube('chain', [a, b], (b - a).cross(Vector((0, 0, 1))).normalized(), 0.0022, 3, 'metal',
                          L.CHROME_V))
    return parts


def build_tub(lod):
    parts = [tub_shell(lod)]
    for i, (fx, fy) in enumerate(L.TUB_FEET):
        parts += tub_foot(i, fx, fy, lod)
    parts += tub_faucet(lod)
    return parts


# ---------------------------------------------------------------- furn_toilet_a
def toilet_shell(lod):
    N = {0: 14, 1: 10, 2: 8}[lod]
    specs = L.TOI_RINGS if lod < 2 else [L.TOI_RINGS[i] for i in (0, 2, 4, 5, 6, 9)]
    outer_n = L.TOI_OUTER if lod < 2 else 3
    rings = [se_pts(0.0, cy, a, b, L.TOI_N, z, N) for (cy, a, b, z) in specs]
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    outer = lf.faces(range(outer_n))
    inner = lf.faces(range(outer_n, len(lf.bands)))
    foot_cap, water = lf.caps
    set_slot(bm.faces, 'china')
    set_slot([water], 'metal')
    lf.uv_cyl(outer + [], 'china', 0.02, 1.9, L.BASE_V[0] + 0.005, L.BASE_V[1] - L.BASE_V[0] - 0.01,
              0.0, L.TOI_RIM_Z)
    uv_top(bm, inner + [foot_cap], 'china', L.TOI_BOWL_ORIGIN, L.TOI_BOWL_UV0)
    uv_band(bm, [water], 'metal', L.WATER_V)
    smooth_group(outer)
    smooth_group(inner)
    deep = set(lf.faces(range(len(lf.bands) - 1, len(lf.bands))))

    def shade(f):
        if f is foot_cap:
            return 0.5
        if f in deep:
            return 0.72    # down the throat: dark, so the bowl reads as a hole from the doorway
        if f in inner:
            return 0.88
        if f.normal.z < -0.3:
            return 0.7     # under the bowl's belly
        return 1.0
    return obj_from(bm, 'bowl', shade)


def toilet_seat(lod):
    cy, ao, bo, ai, bi, z0, z1 = L.TOI_SEAT
    N = 14 if lod == 0 else 10   # as the bowl's rings, so the seat's edge lies on the rim's points
    # the outer edge 4 mm lower than the inner: it lies over the rim's outward slope (round 1: 3.8 mm gap)
    rings = [se_pts(0.0, cy, ao, bo, L.TOI_N, z0 - 0.004, N), se_pts(0.0, cy, ao - 0.004, bo - 0.004, L.TOI_N, z1, N),
             se_pts(0.0, cy, ai + 0.004, bi + 0.004, L.TOI_N, z1, N), se_pts(0.0, cy, ai, bi, L.TOI_N, z0, N)]
    bm = bmesh.new()
    lf = Loft(bm, rings, loop=True)
    recalc(bm)
    set_slot(bm.faces, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.SEAT_V)
    smooth_group(lf.faces())
    return obj_from(bm, 'seat', down_dark(0.6, -0.5))


def toilet_lid(lod):
    """The lid up, hinged behind the seat, leaning back until its back face rests on the tank lid's front
    edge (solved, not slid: the hinge stays where the hinges are)."""
    cy, ao, bo, _ai, _bi, _z0, z1 = L.TOI_SEAT
    N = 14 if lod == 0 else 10
    t = 0.018
    hy, hz = L.TOI_HINGE_Y - 0.012, z1 + 0.004
    ey, ez = L.TOI_LID[1], L.TOI_LID[5]    # the tank lid's front top edge
    # built flat: hinge end at y = 0, its length along -y, thickness z 0..t (z = t is the lid's top)
    rings = [se_pts(0.0, -bo, ao - 0.004, bo - 0.004, L.TOI_N, 0.0, N),
             se_pts(0.0, -bo, ao - 0.01, bo - 0.01, L.TOI_N, t, N)]
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    # turned up by -(90 deg + a) about x: the length goes up and back by a, the top faces the tank. Its
    # back face passes through (hy + t cos a, hz - t sin a) along (sin a, cos a): solve for the edge.
    lo, hi = -0.3, 0.3
    for _ in range(60):
        a = (lo + hi) / 2
        f = (ey - hy - t * math.cos(a)) * math.cos(a) - (ez - hz + t * math.sin(a)) * math.sin(a)
        if f > 0:
            lo = a
        else:
            hi = a
    rot = Matrix.Rotation(-(math.pi / 2 + a), 4, 'X')
    for v in bm.verts:
        v.co = rot @ v.co + Vector((0, hy, hz))
    recalc(bm)
    set_slot(bm.faces, 'metal')
    uv_band(bm, list(bm.faces), 'metal', L.SEAT_V)
    smooth_group(lf.faces())

    def shade(f):
        return 0.7 if f.normal.y > 0.5 or f.normal.z < -0.5 else 1.0
    return obj_from(bm, 'lid', shade)


def toilet_tank(lod):
    x0, y0, x1, y1, z0, z1 = L.TOI_TANK
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    recalc(bm)
    if lod < 2:
        edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.1]
        res = bmesh.ops.bevel(bm, geom=edges, offset=L.TOI_TANK_R, offset_type='OFFSET',
                              segments=2 if lod == 0 else 1, profile=0.5, affect='EDGES', clamp_overlap=True)
        recalc(bm)
        rnd = list(res['faces'])
    else:
        rnd = []
    set_slot(bm.faces, 'china')   # L-035: bevel faces come out in slot 0; set every time
    uv_box(bm, list(bm.faces), 'china', L.TILE)
    smooth_group(rnd + [f for f in bm.faces if abs(f.normal.z) < 0.2])
    parts = [obj_from(bm, 'tank', down_dark(0.6, -0.5))]
    lx0, ly0, lx1, ly1, lz0, lz1 = L.TOI_LID
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((lx0 if v.co.x < 0 else lx1, ly0 if v.co.y < 0 else ly1, lz0 if v.co.z < 0 else lz1))
    recalc(bm)
    if lod == 0:
        top = [e for e in bm.edges if all(v.co.z > lz1 - 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=top, offset=0.008, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
        recalc(bm)
    set_slot(bm.faces, 'china')
    uv_box(bm, list(bm.faces), 'china', L.TILE)
    parts.append(obj_from(bm, 'tank_lid', down_dark(0.55, -0.5)))
    return parts


def build_toilet(lod):
    parts = [toilet_shell(lod)]
    dx0, dy0, dx1, dy1, dz0, dz1 = L.TOI_DECK
    parts.append(box('deck', dx0, dy0, dz0, dx1, dy1, dz1, 'china'))
    parts += toilet_tank(lod)
    parts.append(toilet_seat(lod))
    parts.append(toilet_lid(lod))
    ty0 = L.TOI_TANK[1]
    if lod == 0:
        # trip lever on the tank's left side near the front (a side-mount: the raised lid covers the front)
        ly, lz = L.TOI_LEVER
        xs = L.TOI_TANK[0]
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.019, radius2=0.016, depth=0.01,
                              matrix=Matrix.Translation((xs - 0.002, ly, lz)) @ Matrix.Rotation(-math.pi / 2, 4, 'Y'))
        recalc(bm)
        set_slot(bm.faces, 'metal')
        uv_band(bm, list(bm.faces), 'metal', L.CHROME_V)
        smooth_group([f for f in bm.faces if abs(f.normal.x) < 0.9])
        parts.append(obj_from(bm, 'escutcheon', down_dark()))
        parts.append(box('lever', xs - 0.019, ly - 0.095, lz - 0.007, xs - 0.007, ly + 0.004, lz + 0.005, 'metal',
                         band=L.CHROME_V))
        for k, sx in enumerate((-1, 1)):
            parts.append(cyl(f'bolt_cap_{k}', sx * 0.112, 0.0, 0.0, 0.032, 0.017, 5, 'china', rect=L.TILE, r1=0.006))
        for k, sx in enumerate((-1, 1)):
            parts.append(box(f'hinge_{k}', sx * 0.06 - 0.02, L.TOI_HINGE_Y - 0.012, L.TOI_RIM_Z,
                             sx * 0.06 + 0.02, L.TOI_HINGE_Y + 0.012, L.TOI_SEAT[6] + 0.012, 'metal', band=L.SEAT_V))
    # the supply: a stop valve on the wall, a chrome tube up into the tank's bottom
    yw = L.TOI_TANK[3]
    sx = -0.16
    parts.append(tube('supply', [(sx, yw, 0.17), (sx, 0.30, 0.17), (sx, 0.30, L.TOI_TANK[4])], (1, 0, 0),
                      0.0065, 4, 'metal', L.CHROME_V))
    if lod == 0:
        parts.append(box('stop_valve', sx - 0.016, 0.315, 0.155, sx + 0.016, yw, 0.185, 'metal', band=L.CHROME_V))
        parts.append(box('stop_handle', sx - 0.005, 0.322, 0.185, sx + 0.005, 0.338, 0.215, 'metal', band=L.CHROME_V))
    return parts


# ---------------------------------------------------------------- furn_sink_a
def sink_basin(lod):
    N = {0: 16, 1: 12, 2: 8}[lod]
    specs = L.SNK_RINGS if lod < 2 else [L.SNK_RINGS[i] for i in (0, 2, 3, 4, 6)]
    outer_n = L.SNK_OUTER if lod < 2 else 1
    rings = [se_pts(0.0, cy, a, b, L.SNK_N_FRONT, z, N, n_back=L.SNK_N_BACK if cy == 0.0 else None)
             for (cy, a, b, z) in specs]
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    outer = lf.faces(range(outer_n))
    top = lf.faces(range(outer_n, len(lf.bands)))
    under, floor = lf.caps
    set_slot(bm.faces, 'china')
    uv_box(bm, outer + [under], 'china', L.TILE)
    uv_top(bm, top + [floor], 'china', (-0.28, -0.21), L.SNK_BASIN_UV0)
    smooth_group(outer)
    smooth_group(lf.faces(range(outer_n + 1, len(lf.bands))))
    low = set(lf.faces(range(len(lf.bands) - 1, len(lf.bands))))

    def shade(f):
        if f is under or f.normal.z < -0.3:
            return 0.62
        if f in low:
            return 0.86
        return 1.0
    return obj_from(bm, 'basin', shade)


def sink_pedestal(lod):
    N = {0: 12, 1: 8, 2: 6}[lod]
    specs = L.SNK_PED if lod < 2 else [L.SNK_PED[i] for i in (0, 3, 4)]
    rings = [se_pts(0.0, cy, a, b, 2.4, z, N) for (cy, a, b, z) in specs]
    bm = bmesh.new()
    lf = Loft(bm, rings)
    recalc(bm)
    set_slot(bm.faces, 'china')
    lf.uv_cyl(lf.faces(), 'china', 0.02, 1.9, L.BASE_V[0] + 0.005, L.BASE_V[1] - L.BASE_V[0] - 0.01, 0.0,
              specs[-1][3])
    uv_box(bm, lf.caps, 'china', L.TILE)
    smooth_group(lf.faces())
    return obj_from(bm, 'pedestal', down_dark(0.62, -0.3))


def sink_tap(k, sx, lod):
    x, y, z = sx * L.SNK_TAP_X, L.SNK_TAP_Y, L.SNK_RIM_Z
    parts = [cyl(f'tap_base_{k}', x, y, z, z + 0.032, 0.021, 6 if lod == 0 else 4, 'metal', band=L.CHROME_V,
                 r1=0.016)]
    parts.append(tube(f'tap_spout_{k}', [(x, y - 0.004, z + 0.022), (x, y - 0.058, z + 0.024),
                                         (x, y - 0.07, z + 0.006)], (1, 0, 0), 0.0075, 4, 'metal', L.CHROME_V))
    if lod == 0:
        parts.append(box(f'tap_stem_{k}', x - 0.006, y - 0.006, z + 0.032, x + 0.006, y + 0.006, z + 0.058,
                         'metal', band=L.CHROME_V))
        parts.append(box(f'tap_cross_a_{k}', x - 0.03, y - 0.0055, z + 0.052, x + 0.03, y + 0.0055, z + 0.062,
                         'metal', band=L.CHROME_V))
        parts.append(box(f'tap_cross_b_{k}', x - 0.0055, y - 0.03, z + 0.052, x + 0.0055, y + 0.03, z + 0.062,
                         'metal', band=L.CHROME_V))
        u0, v0, u1, v1 = L.HOT_UV if sx < 0 else L.COLD_UV   # hot on the left, as plumbers fit them
        parts.append(cyl(f'tap_disc_{k}', x, y, z + 0.0615, z + 0.067, 0.0095, 6, 'metal', rect=(u0, v0, u1, v1)))
    return parts


def build_sink(lod):
    parts = [sink_basin(lod), sink_pedestal(lod)]
    x0, y0, x1, y1, z0, z1 = L.SNK_SPLASH
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    recalc(bm)
    if lod == 0:
        e = [e for e in bm.edges if all(v.co.z > z1 - 1e-5 and v.co.y < y0 + 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=e, offset=0.018, offset_type='OFFSET', segments=2, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
        recalc(bm)
    set_slot(bm.faces, 'china')
    uv_box(bm, list(bm.faces), 'china', L.TILE)
    smooth_group([f for f in bm.faces if f.normal.y < -0.1 and f.normal.z > 0.1])
    parts.append(obj_from(bm, 'splash', down_dark(0.6, -0.5)))
    for k, sx in enumerate((-1, 1)):
        parts += sink_tap(k, sx, lod)
    if lod < 2:
        yw = L.SNK_SPLASH[3]
        pz = 0.5
        parts.append(tube('trap_arm', [(0.0, 0.03, pz), (0.0, yw, pz)], (1, 0, 0), 0.016, 6 if lod == 0 else 4,
                          'metal', L.CHROME_V))
        if lod == 0:
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.036, radius2=0.03, depth=0.008,
                                  matrix=Matrix.Translation((0.0, yw - 0.004, pz)) @ Matrix.Rotation(-math.pi / 2, 4, 'X'))
            recalc(bm)
            set_slot(bm.faces, 'metal')
            uv_band(bm, list(bm.faces), 'metal', L.CHROME_V)
            parts.append(obj_from(bm, 'trap_flange', down_dark()))
        for k, sx in enumerate((-1, 1)):
            x = sx * 0.125
            under_z = 0.79   # into the basin's underside behind the bowl
            parts.append(tube(f'supply_{k}', [(x, yw, 0.47), (x, 0.17, 0.47), (x, 0.17, under_z)], (1, 0, 0),
                              0.0055, 4, 'metal', L.CHROME_V))
            if lod == 0:
                parts.append(box(f'stop_valve_{k}', x - 0.014, 0.182, 0.455, x + 0.014, yw, 0.485, 'metal',
                                 band=L.CHROME_V))
    return parts


BUILDERS = {'furn_tub_a': build_tub, 'furn_toilet_a': build_toilet, 'furn_sink_a': build_sink}


# ---------------------------------------------------------------- QC (as furn_fridge_a.py)
def bvh(o):
    me = o.data
    vs = [o.matrix_world @ v.co for v in me.vertices]
    return vs, BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), me


def floating(parts, gap=CONTACT):
    t = [bvh(o) for o in parts]

    def touch(a, b):
        return bool(t[a][1].overlap(t[b][1])) or any(
            t[y][1].find_nearest(v, gap)[0] is not None for x, y in ((a, b), (b, a)) for v in t[x][0])
    seen, todo = {0}, [0]
    # parts standing on the floor or the wall count as held (the wall and floor are not in the model)
    for i, o in enumerate(parts):
        if min(v[2] for v in t[i][0]) < 1e-4:
            seen.add(i)
            todo.append(i)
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
    t = [bvh(o) for o in parts]
    shut = [closed(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b or not shut[b]:
                continue
            worst = 0.0
            for v in t[a][0]:
                if inside(t[b][1], v):
                    worst = max(worst, t[b][1].find_nearest(v)[3])
            if worst > depth:
                bad.append((parts[a].name, parts[b].name, round(worst * 1000, 1)))
    return bad


def joint_report(name, parts):
    """Each resting part's worst distance to what holds it (L-035), in mm: 0 means seated. 'floor' is
    z = 0; 'wall' is the piece's back plane."""
    by = {}
    for o in parts:
        by.setdefault(o.name.split('.')[0], []).append(o)
    trees = {k: [bvh(o) for o in v] for k, v in by.items()}
    y_wall = max((o.matrix_world @ v.co).y for o in parts for v in o.data.vertices)

    def worst(part, pick, onto):
        w = 0.0
        for o in by.get(part, []):
            vs = pick([o.matrix_world @ v.co for v in o.data.vertices])
            for v in vs:
                if onto == 'floor':
                    d = abs(v.z)
                elif onto == 'wall':
                    d = abs(y_wall - v.y)
                elif any(inside(t[1], v) for k in onto for t in trees.get(k, [])):
                    d = 0.0   # seated into what holds it
                else:
                    d = min(t[1].find_nearest(v)[3] for k in onto for t in trees.get(k, []))
                w = max(w, d)
        return round(w * 1000, 2)

    def lowest(vs):
        z = min(v.z for v in vs)
        return [v for v in vs if v.z < z + 1e-5]

    def highest(vs):
        z = max(v.z for v in vs)
        return [v for v in vs if v.z > z - 1e-5]

    def rear(vs):
        y = max(v.y for v in vs)
        return [v for v in vs if v.y > y - 1e-5]
    r = {}
    if name == 'furn_tub_a':
        for i in range(4):
            r[f'ball_{i}_on_floor'] = worst(f'ball_{i}', lowest, 'floor')
            r[f'paw_{i}_claws_on_ball'] = worst(f'leg_{i}', lowest, [f'ball_{i}'])
        for k in range(2):
            r[f'supply_{k}_on_floor'] = worst(f'supply_{k}', lowest, 'floor')
            r[f'stem_{k}_on_bridge'] = worst(f'stem_{k}', lowest, ['bridge'])
            r[f'stem_{k}_into_cross'] = worst(f'stem_{k}', highest, [f'cross_a_{k}', f'cross_b_{k}'])
        r['plug_on_basin_floor'] = worst('plug', lowest, ['shell'])
    elif name == 'furn_toilet_a':
        r['bowl_on_floor'] = worst('bowl', lowest, 'floor')
        r['tank_on_deck'] = worst('tank', lambda vs: [v for v in lowest(vs) if abs(v.x) < 0.1 and v.y < 0.32], ['deck'])
        r['tank_back_on_wall'] = worst('tank', rear, 'wall')
        r['tank_lid_on_tank'] = worst('tank_lid', lambda vs: [v for v in lowest(vs) if abs(v.x) < 0.24 and 0.175 < v.y < 0.345], ['tank'])
        cy, ao = L.TOI_SEAT[0], L.TOI_SEAT[1]
        r['seat_outer_edge_on_rim'] = worst('seat', lambda vs: [v for v in lowest(vs) if abs(v.x) > ao - 0.01 or
                                                                 abs(v.y - cy) > L.TOI_SEAT[2] - 0.01], ['bowl'])
        edge = Vector((0.0, L.TOI_LID[1], L.TOI_LID[5]))
        r['lid_on_tank_lid_edge'] = round(min(t[1].find_nearest(edge)[3] for t in trees['lid']) * 1000, 2)
        r['hinges_on_deck'] = max(worst(f'hinge_{k}', lowest, ['deck', 'bowl']) for k in range(2))
        r['escutcheon_on_tank_side'] = worst('escutcheon', lambda vs: [v for v in vs if v.x > max(w.x for w in vs) - 1e-5], ['tank'])
        r['bolt_caps_on_floor'] = max(worst(f'bolt_cap_{k}', lowest, 'floor') for k in range(2))
        r['stop_valve_on_wall'] = worst('stop_valve', rear, 'wall')
    else:
        r['pedestal_on_floor'] = worst('pedestal', lowest, 'floor')
        r['splash_on_rim'] = worst('splash', lambda vs: [v for v in lowest(vs) if abs(v.x) < 0.22], ['basin'])
        r['splash_back_on_wall'] = worst('splash', rear, 'wall')
        for k in range(2):
            r[f'tap_base_{k}_on_deck'] = worst(f'tap_base_{k}', lowest, ['basin'])
            r[f'tap_stem_{k}_on_base'] = worst(f'tap_stem_{k}', lowest, [f'tap_base_{k}'])
            r[f'tap_disc_{k}_on_cross'] = worst(f'tap_disc_{k}', lowest, [f'tap_cross_a_{k}', f'tap_cross_b_{k}'])
            r[f'stop_valve_{k}_on_wall'] = worst(f'stop_valve_{k}', rear, 'wall')
        r['trap_flange_on_wall'] = worst('trap_flange', rear, 'wall')
    return r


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


def finish_lod(piece, parts, name, with_joints=False):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    joints = joint_report(piece, parts) if with_joints else None
    shut = {o.name: closed(o) for o in parts}
    o = join(parts, name)
    bm = _bm_of(o)
    clean = topology.clean(bm)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    bm.to_mesh(o.data)
    bm.free()
    o.data.color_attributes.active_color = o.data.color_attributes[0]
    o.data.color_attributes.render_color_index = 0   # L-032
    vs = [v.co for v in o.data.vertices]
    lo = [round(min(v[i] for v in vs), 4) for i in range(3)]
    hi = [round(max(v[i] for v in vs), 4) for i in range(3)]
    r = {'tris': tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
         'sunk_into_mm': hits, 'open_parts': [k for k, v in shut.items() if not v],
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
    return {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
            'centre': [round((a.x + b.x) / 2, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]}


# colliders (R3: within 2 cm of the mesh, none bigger than what is seen): groups of parts by name prefix
COLLIDERS = {
    'furn_tub_a': {'tub': ['shell', 'leg', 'ball', 'bridge', 'spout', 'stem', 'cross', 'plug', 'chain'],
                   'supplies': ['supply']},
    'furn_toilet_a': {'bowl': ['bowl', 'deck', 'seat', 'hinge', 'bolt_cap'], 'tank': ['tank', 'escutcheon', 'lever'],
                      'lid': ['lid'], 'supply': ['supply', 'stop_']},
    'furn_sink_a': {'basin': ['basin', 'splash', 'tap_'], 'pedestal': ['pedestal'],
                    'plumbing': ['trap_', 'supply', 'stop_valve']},
}


def scene_text(piece, colliders):
    """The Godot scene: FurniturePiece root, the glb with both shared materials on every LOD, LODs by
    distance (10 m, 20 m, margins 0: L-034), box colliders."""
    china, metal = TEX['china']['texture'], TEX['metal']['texture']
    n = 5 + len(colliders)
    s = [f'[gd_scene load_steps={n} format=3]', '',
         '[ext_resource type="Script" path="res://scripts/props/furniture_piece.gd" id="1"]',
         f'[ext_resource type="PackedScene" path="res://assets/models/furniture/{piece}.glb" id="2"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{china}" id="3"]',
         f'[ext_resource type="Texture2D" path="res://assets/textures/props/{metal}" id="4"]', '']
    for mid, slot, tex in (('mat_china', 'china', '3'), ('mat_metal', 'metal', '4')):
        s += [f'[sub_resource type="StandardMaterial3D" id="{mid}"]', f'resource_name = "{slot}"',
              'vertex_color_use_as_albedo = true', f'albedo_texture = ExtResource("{tex}")', 'texture_filter = 2',
              'roughness = 1.0', 'metallic_specular = 0.0', 'diffuse_mode = 1', '']
    for k, b in colliders.items():
        s += [f'[sub_resource type="BoxShape3D" id="col_{k}"]', 'size = Vector3(%s, %s, %s)' % tuple(b['size']), '']
    s += [f'[node name="{piece}" type="Node3D"]', 'script = ExtResource("1")', 'tint_surface = &"china"', '',
          '[node name="model" parent="." instance=ExtResource("2")]', '']
    ranges = [('', 0, 10.0), ('_lod1', 10.0, 20.0), ('_lod2', 20.0, 0)]
    for i, (suf, b, e) in enumerate(ranges):
        s += [f'[node name="{piece}{suf}" parent="model" index="{i}"]',
              'surface_material_override/0 = SubResource("mat_china")',
              'surface_material_override/1 = SubResource("mat_metal")']
        if b:
            s.append(f'visibility_range_begin = {b}')
        if e:
            s.append(f'visibility_range_end = {e}')
        s.append('')
    s += ['[node name="StaticBody3D" type="StaticBody3D" parent="."]', '']
    for k, b in colliders.items():
        s += [f'[node name="{k}" type="CollisionShape3D" parent="StaticBody3D"]',
              'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)' % tuple(b['centre']),
              f'shape = SubResource("col_{k}")', '']
    return '\n'.join(s)


def main(argv):
    global MATS
    clean_scene()
    MATS = [mat(s, os.path.join(ROOT, 'game', 'assets', 'textures', 'props', TEX[s]['texture'])) for s in SLOTS]
    report = {}
    only = argv[argv.index('--piece') + 1] if '--piece' in argv else None
    for pi, piece in enumerate(PIECES):
        if only and piece != only:
            continue
        coll = bpy.data.collections.new(piece)
        bpy.context.scene.collection.children.link(coll)
        layer = bpy.context.view_layer.layer_collection.children[piece]
        bpy.context.view_layer.active_layer_collection = layer
        parts = BUILDERS[piece](0)
        lo, hi = aabb(parts)
        cols = {}
        for k, prefixes in COLLIDERS[piece].items():
            grp = [o for o in parts if any(o.name.startswith(p) for p in prefixes)]
            if grp:
                a, b = aabb(grp)
                cols[k] = godot_box(a, b)
        o0, r = finish_lod(piece, parts, piece, with_joints=True)
        r = {'asset': piece, 'budget': '200-800 (Medium prop)', **r, 'colliders': cols,
             'mesh_aabb_godot': godot_box(lo, hi), 'lods': {}}
        objs = [o0]
        for lvl in (1, 2):
            o, rl = finish_lod(piece, BUILDERS[piece](lvl), f'{piece}_lod{lvl}')
            r['lods'][f'lod{lvl}'] = rl
            objs.append(o)
        if '--export' in argv:
            glb = os.path.join(ROOT, 'game', 'assets', 'models', 'furniture', piece + '.glb')
            bpy.ops.object.select_all(action='DESELECT')
            for o in objs:
                o.select_set(True)
            bpy.ops.export_scene.gltf(filepath=os.path.abspath(glb), export_format='GLB', use_selection=True,
                                      export_yup=True, export_apply=True, export_vertex_color='ACTIVE',
                                      export_image_format='NONE')
            r['glb'] = os.path.relpath(os.path.abspath(glb), os.path.abspath(ROOT))
            with open(os.path.join(ROOT, 'game', 'scenes', 'furniture', piece + '.tscn'), 'w') as f:
                f.write(scene_text(piece, cols) + '\n')
        for o in objs:   # side by side in the saved .blend; the export above is at the origin
            o.location.x = pi * 2.0
        report[piece] = r
    if '--no-save' not in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, 'furn_bath_a.blend'))
    with open(os.path.join(HERE, 'furn_bath_a_report.json'), 'w') as f:
        json.dump(report, f, indent=1)
    summary = {p: {'tris': r['tris'], 'lod1': r['lods']['lod1']['tris'], 'lod2': r['lods']['lod2']['tris'],
                   'loose': r['loose_parts'], 'open': r['open_parts'], 'sunk': r['sunk_into_mm'],
                   'joints': r['joints_mm'], 'size': r['size_m'], 'px': r['px_per_m']} for p, r in report.items()}
    print(json.dumps(summary, indent=1))


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
