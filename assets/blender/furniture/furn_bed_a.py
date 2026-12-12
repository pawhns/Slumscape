"""furn_bed_a: the walk-up bedroom's double bed, round 1 (textured first pass, lessons R6).

Reference: a US full bed as a 2003 rent-to-own or Sears catalogue sold it to a walk-up flat: a 54 x 75 in
(1.37 x 1.905 m) mattress, 8 in deep, on a 8 in box spring in striped ticking, on a black steel
Hollywood rail frame on glides (two side rails, a foot cross rail, two foot legs; the headboard's posts
carry the head end). Headboard: bolt-on painted steel tube, cream enamel, square posts with knob
finials, an arched top rail, a straight lower rail and five spindles, 0.95 m high. Bedding: a
channel-quilted polyester spread (the household colour), turned back at the head under a fold of the
top sheet, pulled a little to the left so it hangs longer on the right, rumpled on top; two standard
pillows (20 x 26 in) in white cases, one pushed askew.

Run with Blender 5.1 or the bpy 5.1 wheel (paths are relative to this file); run furn_bed_a_tex.py first:
    python assets/blender/furniture/furn_bed_a.py [-- --glb <path>] [--export] [--no-save]
--export writes the game's glb (game/assets/models/furniture/furn_bed_a.glb, no images: the scene's
materials carry the textures) with LOD0 and the hand-built furn_bed_a_lod1 / _lod2 beside it.
Prints tris and QC counts as JSON, writes furn_bed_a_report.json next to itself.

Conventions (game/assets/models/README.md, lessons R2): front (the foot) faces Blender -Y (Godot +Z),
the headboard is the back (+Y, Godot -Z) and goes against the wall, lowest point at z = 0, centred on
x/y, metres. Material slots: 0 'fabric' (the spread, tinted per household), 1 'linen' (sheets, pillow
cases, mattress, box spring; never tinted), 2 'metal' (headboard and frame; never tinted).
Every surface is UV'd at 128 px/m (measured again below). Every LOD carries all three slots, in that
order, so the scene's surface overrides line up.
Mesh quality: each LOD goes through assets/blender/topology.py clean() before export (weld, crack
fix, slivers; lessons L-033); tools/modelling/mesh_audit.py runs on the glb.
"""
import json
import math
import os
import sys

import bpy  # first: the wheel exposes bmesh/mathutils only after bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import topology  # noqa: E402  assets/blender/topology.py

NAME = 'furn_bed_a'
TEX = json.load(open(os.path.join(HERE, 'furn_bed_a_tex.json')))
PX_M = TEX['px_per_m']

# ---- measurements (m). x = width, y = length (foot at -y, head at +y), z = up
MW = 0.685                   # mattress and box spring half width (1.37 m)
FOOT = -0.965                # mattress foot face
HEAD = 0.94                  # mattress head face (1.905 m long)
CH = 0.03                    # round on the mattress's top edges (the spread drapes over this radius)
CH_V = 0.045                 # chamfer on its vertical corners: deeper, so the spread's corner clears it
CH_V_HEAD = 0.0              # ... at the head end none: the corners sit square into the headboard posts
BOX_Z0, BOX_Z1 = 0.15, 0.35  # box spring on the frame
MAT_Z1 = 0.55                # mattress top
GROOVE = 0.012               # where the mattress sits on the box spring, the sides pull in
POST = 0.035                 # headboard post, square
HB_W = 0.72                  # headboard half width (posts' outer faces)
HB_Y = 0.9575                # headboard centre line (y): posts span HEAD .. HEAD + POST
POST_TOP = 0.92
KNOB_TOP = 0.95
RAIL = 0.03                  # headboard rails, square
ARC_END, ARC_MID = 0.85, 0.90  # top rail's top at the posts and in the middle
LOW_RAIL = 0.56              # lower rail's bottom, just above the mattress top
SPINDLE = 0.018
FR = 0.03                    # frame steel, square
FR_Z0, FR_Z1 = 0.12, 0.15
FR_X0, FR_X1 = 0.665, 0.695  # side rails, overlapping the posts by a centimetre
LEG = 0.025

# Spread: draped over the mattress as cloth over a rounded box (see drape()), EPS off the mattress so it
# never z-fights the sheet under it (mesh_audit: 0.8 mm), which is why contact is tested at 2.5 mm.
EPS = 0.002
FOLD_Y = 0.40                # where the spread is turned back at the head
TURN = 0.22                  # the turned-back sheet's depth
ROLL_R = 0.005               # half the fold's thickness: the turned sheet lies 2*ROLL_R over the spread
STAND = 0.002                # hang: how far the cloth stands off the bed's side at the top of the hang
FLARE = 0.008                # ... and how much more per metre of hang (kept small: the cloth hugs the bed)
PLEAT = 0.010                # pleat depth, outward only
HANG_L, HANG_R, HANG_F = 0.20, 0.26, 0.22   # hang below the round: left, right, foot (pulled left)
HEM = 0.012                  # hem band: visible thickness of the spread's edge
CONTACT = 0.0025

WELT = 0.62                  # vertex shade on hem bands (the spread's underside), written as sRGB bytes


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
    tex.interpolation = 'Closest'  # glTF sampler NEAREST: PS2 texels
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


SLOTS = ('fabric', 'linen', 'metal')


def tex_m(slot):
    w, h = TEX[slot]['size_px']
    return w / PX_M, h / PX_M


# ---- UVs
def dominant(n):
    a = [abs(n.x), abs(n.y), abs(n.z)]
    return a.index(max(a))


def planar(co, axis):
    return {0: (co.y, co.z), 1: (co.x, co.z), 2: (co.x, co.y)}[axis]


def uv_box(bm, slot, band, offset):
    """Box-project each face by its dominant axis, one island per axis and side, 1 m of texture per
    metre. The long side runs along u (every texture wraps along u); the short side lands inside
    `band` (v range in metres). An island whose short side does not fit is squeezed to fit (lower
    density, never higher: texel.py caps at 128 px/m)."""
    uv = bm.loops.layers.uv.verify()
    tw, th = tex_m(slot)
    groups = {}
    for f in bm.faces:
        ax = dominant(f.normal)
        groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
    for (axis, _s), faces in groups.items():
        pts = [planar(l.vert.co, axis) for f in faces for l in f.loops]
        a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
        b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
        swap = (b1 - b0) > (a1 - a0)
        short = (a1 - a0) if swap else (b1 - b0)
        room = band[1] - band[0] - 0.02
        k = min(1.0, room / max(short, 1e-6))
        v_lo = band[0] + 0.01
        for f in faces:
            for l in f.loops:
                a, b = planar(l.vert.co, axis)
                u, v = (b - b0 + offset, (a - a0) * k + v_lo) if swap else (a - a0 + offset, (b - b0) * k + v_lo)
                l[uv].uv = (u / tw, v / th)


def set_uv(bm, fn, slot):
    """fn(loop) -> (u, v) in metres of texture."""
    uv = bm.loops.layers.uv.verify()
    tw, th = tex_m(slot)
    for f in bm.faces:
        for l in f.loops:
            u, v = fn(l)
            l[uv].uv = (u / tw, v / th)


def obj_from(bm, name, shade=None, flip=None):
    """Material index per face is already set (0 fabric, 1 linen, 2 metal). shade: face -> vertex grey.
    flip: face -> bool, faces to turn over after the normals are made consistent."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if flip:
        bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if flip(f)])
    bm.normal_update()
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


def box_bm(x0, y0, z0, x1, y1, z1, slot):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((x0 if v.co.x < 0 else x1, y0 if v.co.y < 0 else y1, z0 if v.co.z < 0 else z1))
    for f in bm.faces:
        f.material_index = SLOTS.index(slot)
    return bm


def steel(bm, which='steel', offset=0.0):
    bm.normal_update()
    band = TEX['metal']['enamel_v' if which == 'enamel' else 'steel_v']
    uv_box(bm, 'metal', band, offset)
    return bm


# ---- parts
def headboard(arc_x, spindles, knobs=True):
    """Posts, knob finials, an arched top rail (swept through stations arc_x, sheared so every station
    is a vertical square and the rail ends sit flat on the posts), a straight lower rail, spindles
    centred in the arc's segments so each spindle's top meets one flat rail face."""
    parts = []
    yb, yf = HB_Y - RAIL / 2, HB_Y + RAIL / 2
    for s in (-1, 1):
        x0, x1 = sorted((s * HB_W, s * (HB_W - POST)))
        parts.append(obj_from(steel(box_bm(x0, HEAD, 0.0, x1, HEAD + POST, POST_TOP if knobs else KNOB_TOP, 'metal'),
                                    'enamel', 0.1), 'post'))
        if knobs:   # frustum knob: 4.5 cm base on the post top, 3 cm flat top
            bm = box_bm(-0.0225, -0.0225, POST_TOP, 0.0225, 0.0225, KNOB_TOP, 'metal')
            for v in bm.verts:
                if v.co.z > POST_TOP + 1e-4:
                    v.co.x *= 0.65
                    v.co.y *= 0.65
                v.co.x += s * (HB_W - POST / 2)
                v.co.y += HEAD + POST / 2
            parts.append(obj_from(steel(bm, 'enamel', 0.3), 'knob'))
    inner = HB_W - POST

    def arc_top(x):
        t = x / inner
        return ARC_END + (ARC_MID - ARC_END) * (1.0 - t * t)
    # top rail: square section swept along x, sheared (vertical stations)
    bm = bmesh.new()
    rows = []
    for x in arc_x:
        zt = arc_top(x)
        rows.append([bm.verts.new((x, y, z)) for y, z in ((yb, zt - RAIL), (yf, zt - RAIL), (yf, zt), (yb, zt))])
    for a, b in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rows[0])
    bm.faces.new(list(reversed(rows[-1])))
    for f in bm.faces:
        f.material_index = 2
    parts.append(obj_from(steel(bm, 'enamel', 0.5), 'top_rail'))
    # lower rail
    parts.append(obj_from(steel(box_bm(-inner, yb, LOW_RAIL, inner, yf, LOW_RAIL + RAIL, 'metal'), 'enamel', 0.7), 'low_rail'))
    # spindles: tops follow the straight bottom line of the rail segment they sit under
    for xc in spindles:
        i = max(k for k in range(len(arc_x) - 1) if arc_x[k] <= xc)
        xa, xb = arc_x[i], arc_x[i + 1]

        def under(x, xa=xa, xb=xb):
            t = (x - xa) / (xb - xa)
            return (arc_top(xa) + (arc_top(xb) - arc_top(xa)) * t) - RAIL
        h = SPINDLE / 2
        bm = box_bm(xc - h, HB_Y - h, LOW_RAIL + RAIL, xc + h, HB_Y + h, 1.0, 'metal')
        for v in bm.verts:
            if v.co.z > 0.99:
                v.co.z = under(v.co.x)
        parts.append(obj_from(steel(bm, 'enamel', 0.2 + xc), 'spindle'))
    return parts


def frame(cross=True):
    parts = []
    for s in (-1, 1):
        x0, x1 = sorted((s * FR_X0, s * FR_X1))
        parts.append(obj_from(steel(box_bm(x0, -0.93, FR_Z0, x1, HEAD, FR_Z1, 'metal'), 'steel', 0.1), 'side_rail'))
        lx = s * (FR_X0 + FR_X1) / 2
        parts.append(obj_from(steel(box_bm(lx - LEG / 2, -0.9275, 0.0, lx + LEG / 2, -0.9025, FR_Z0, 'metal'), 'steel', 0.4), 'leg'))
    if cross:   # foot cross rail, 5 mm below the side rails' tops so no corner lands on their edges
        parts.append(obj_from(steel(box_bm(-FR_X0, -0.93, FR_Z0 - 0.005, FR_X0, -0.93 + FR, FR_Z1 - 0.005, 'metal'), 'steel', 0.6),
                              'cross_rail'))
    return parts


def mattress(top_round=True, groove=True):
    """Box spring and mattress as one closed block (their shared faces are hidden): vertical corners
    chamfered, the mattress's top edges rounded, the sides pulled in where the two meet. Faces below the
    meeting line are box spring ticking, above it the fitted sheet."""
    bm = box_bm(-MW, FOOT, BOX_Z0, MW, HEAD, MAT_Z1, 'linen')
    vert_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.1]
    # the foot corners are chamfered deep so the spread's corner clears them; the head corners only a
    # little, so the block sits square into the headboard posts with no daylight between
    for edges, off in (([e for e in vert_edges if e.verts[0].co.y < 0], CH_V),
                       ([e for e in vert_edges if e.verts[0].co.y > 0], CH_V_HEAD)):
        if off <= 0.0:
            continue
        bmesh.ops.bevel(bm, geom=edges, offset=off, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
    if groove:
        res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6,
                                     plane_co=(0, 0, BOX_Z1), plane_no=(0, 0, 1))
        cut = [v for v in res['geom_cut'] if isinstance(v, bmesh.types.BMVert)]
        for v in cut:   # pull the meeting line in, toward the block's centre line, along its own side
            d = Vector((v.co.x, v.co.y - (FOOT + HEAD) / 2, 0))
            # move inward perpendicular to the face it sits on: by the larger coordinate
            if abs(abs(v.co.x) - MW) < 1e-4 and abs(v.co.y - FOOT) > CH_V - 1e-4 and abs(v.co.y - HEAD) > CH_V_HEAD - 1e-4:
                v.co.x -= math.copysign(GROOVE, v.co.x)
            elif abs(v.co.y - FOOT) < 1e-4 or abs(v.co.y - HEAD) < 1e-4:
                v.co.y -= math.copysign(GROOVE, d.y)
            else:   # a chamfer corner: in along the chamfer's normal
                v.co.x -= math.copysign(GROOVE * 0.7071, v.co.x)
                v.co.y -= math.copysign(GROOVE * 0.7071, d.y)
    if top_round:
        top = [e for e in bm.edges if all(v.co.z > MAT_Z1 - 1e-4 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=top, offset=CH, offset_type='OFFSET', segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
    bm.normal_update()
    bm.faces.ensure_lookup_table()
    for f in bm.faces:   # bevel faces come out as slot 0 (the spread's fabric): the whole block is linen
        f.material_index = SLOTS.index('linen')
    ticking = bmesh.new()   # UV the two zones separately: ticking band below, percale above
    lo = [f for f in bm.faces if f.calc_center_median().z < BOX_Z1]
    hi = [f for f in bm.faces if f.calc_center_median().z >= BOX_Z1]
    ticking.free()
    for faces, band in ((lo, TEX['linen']['ticking_v']), (hi, TEX['linen']['percale_v'])):
        sub = set(faces)
        uv = bm.loops.layers.uv.verify()
        tw, th = tex_m('linen')
        groups = {}
        for f in sub:
            ax = dominant(f.normal)
            groups.setdefault((ax, f.normal[ax] > 0), []).append(f)
        for (axis, _s), fs in groups.items():
            pts = [planar(l.vert.co, axis) for f in fs for l in f.loops]
            a0, a1 = min(p[0] for p in pts), max(p[0] for p in pts)
            b0, b1 = min(p[1] for p in pts), max(p[1] for p in pts)
            swap = (b1 - b0) > (a1 - a0)
            short = (a1 - a0) if swap else (b1 - b0)
            k = min(1.0, (band[1] - band[0] - 0.02) / max(short, 1e-6))
            for f in fs:
                for l in f.loops:
                    a, b = planar(l.vert.co, axis)
                    if axis != 2:   # sides: v is height above the floor, so stripes run level round the block
                        u = a
                        v = l.vert.co.z - (BOX_Z0 if band is TEX['linen']['ticking_v'] else BOX_Z1 - 0.02)
                        l[uv].uv = (u / tw, (band[0] + 0.01 + v) / th)
                    else:
                        u, v = (b - b0, (a - a0) * k) if swap else (a - a0, (b - b0) * k)
                        l[uv].uv = (u / tw, (band[0] + 0.01 + v) / th)
    return [obj_from(bm, 'mattress')]


# ---- spread
def drape(a, b, core, rumple=None):
    """Cloth over a rounded box. (a, b): unfolded position on the spread in metres (a across, b along,
    both measured as if it lay flat on the top). core: dict(zt, x, yf, r): top height, half width, foot
    face and the round radius of the box the cloth lies on. Inside the top's flat part a point stays where
    it is; past it the cloth wraps the round (arc length kept) and then hangs straight down, flaring out a
    little toward the hem and gathering into pleats (always outward, never into the bed).
    Returns (position, outward normal, hang length)."""
    xr = core['x'] - core['r']
    yr = core['yf'] + core['r']
    q = Vector((max(-xr, min(xr, a)), max(yr, b)))
    d = Vector((a, b)) - q
    L = d.length
    r = core['r']
    if L < 1e-9:
        z = core['zt'] + (rumple(q.x, q.y) if rumple else 0.0)
        return Vector((a, b, z)), Vector((0, 0, 1)), 0.0
    n = d / L
    arc = math.pi * r / 2
    if L <= arc + 1e-9:
        th = L / r
        p = q + n * (r * math.sin(th))
        return Vector((p.x, p.y, core['zt'] - r * (1 - math.cos(th)))), Vector((n.x * math.sin(th), n.y * math.sin(th), math.cos(th))), 0.0
    hl = L - arc
    s = q.y * abs(n.x) + q.x * abs(n.y)              # position along the edge, for the pleats
    pleat = PLEAT * min(1.0, hl / 0.22) * (0.5 + 0.5 * math.sin(s * 2 * math.pi / 0.42 + 1.3))
    out = r + STAND * min(1.0, hl / 0.05) + FLARE * hl + pleat
    p = q + n * out
    return Vector((p.x, p.y, core['zt'] - r - hl)), Vector((n.x, n.y, 0.0)), hl


def rumple(x, y):
    """Lumps on the spread's top: two crossing sets of soft ridges and one long diagonal ridge where it
    was kicked down, faded to nothing at the edges of the top and near the turn-down. Always up."""
    xr = MW - CH
    fade_x = max(0.0, min(1.0, (xr - abs(x)) / 0.18))
    fade_y = max(0.0, min(1.0, (FOLD_Y - TURN - 0.05 - y) / 0.25))   # flat under the turned sheet, so it lies on it * max(0.0, min(1.0, (y - (FOOT + CH)) / 0.15))
    h = 0.018 * max(0.0, math.sin(4.1 * x + 2.7 * y + 0.4)) + 0.012 * max(0.0, math.sin(-3.3 * x + 4.6 * y + 2.2))
    ridge = 0.03 * max(0.0, 1.0 - abs((x * 0.8 - y * 0.6) - 0.05) / 0.16)
    return (h + ridge) * fade_x * fade_y


def spread(cols, rows_top, roll_steps, hems):
    """The spread with the turned-back sheet, one sheet of quads. cols: unfolded a positions (left hang
    to right hang); rows_top: unfolded b positions from the foot hem to FOLD_Y. After the fold the surface
    rolls over (roll_steps segments) and comes back TURN metres on an inflated core (the sheet lying on
    the spread). hems: add the hem bands (visible thickness) round the free edges."""
    core = dict(zt=MAT_Z1 + EPS, x=MW + EPS, yf=FOOT - EPS, r=CH + EPS)
    bm = bmesh.new()
    grid = []      # rows of (vert, normal, hang, u_m, v_m, slot)
    for b in rows_top:
        grid.append([(*drape(a, b, core, rumple), a, b, 0) for a in cols])
    # the roll: between the last lower row and the first upper row, bulging toward the head
    low = [drape(a, FOLD_Y, core) for a in cols]
    def over(a, b):
        # the turned sheet: the spread's own surface pushed out along its normal, so the two layers
        # stay 2*ROLL_R apart everywhere (pleats included) and the spread never pokes through
        p, n, hl = drape(a, b, core)
        return p + n * (2 * ROLL_R), n, hl
    upp = [over(a, FOLD_Y) for a in cols]
    turn_len = math.pi * ROLL_R + TURN
    for k in range(1, roll_steps):
        ph = math.pi * k / roll_steps
        t = (1 - math.cos(ph)) / 2
        row = []
        for j, a in enumerate(cols):
            p = low[j][0].lerp(upp[j][0], t) + Vector((0, ROLL_R * math.sin(ph), 0))
            row.append((p, low[j][1], low[j][2], a, turn_len - ROLL_R * ph, 1))
        grid.append(row)
    for k, b in enumerate((FOLD_Y, FOLD_Y - TURN)):
        dist = turn_len - math.pi * ROLL_R - (FOLD_Y - b)
        grid.append([(*over(a, b), a, dist, 1) for a in cols])
    vs = [[bm.verts.new(c[0]) for c in row] for row in grid]
    uvl = bm.loops.layers.uv.verify()
    hem_faces = set()

    def uvm(row, slot):
        if slot == 0:
            tw, th = tex_m('fabric')
            return [(sq_a(c[3]) / tw, sq_b(c[4]) / th) for c in row]
        tw, th = tex_m('linen')
        v0 = TEX['linen']['percale_v'][0] + 0.03
        return [(sq_a(c[3]) / tw, (v0 + c[4]) / th) for c in row]
    nr = len(grid)
    for i in range(nr - 1):
        slot = 1 if grid[i + 1][0][5] == 1 and grid[i][0][5] == 1 else (1 if grid[i + 1][0][5] == 1 else 0)
        ua, ub = uvm(grid[i], slot), uvm(grid[i + 1], slot)
        if slot == 1 and grid[i][0][5] == 0:   # the first roll faces: carry the lower row into the sheet's UVs
            v0 = TEX['linen']['percale_v'][0] + 0.03
            tw, th = tex_m('linen')
            ua = [(sq_a(c[3]) / tw, (v0 + turn_len) / th) for c in grid[i]]
        for j in range(len(cols) - 1):
            f = bm.faces.new((vs[i][j], vs[i][j + 1], vs[i + 1][j + 1], vs[i + 1][j]))
            f.material_index = SLOTS.index('fabric') if slot == 0 else SLOTS.index('linen')
            cell = [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
            if slot == 0 and corner_cell(cell):
                side = sum(abs(c[3]) for c in cell) / 4 - XR > YR - sum(c[4] for c in cell) / 4
                tw, th = tex_m('fabric')
                uvs = [tuple(m / d for m, d in zip(corner_uv(c[3], c[4], side), (tw, th))) for c in cell]
            else:
                uvs = (ua[j], ua[j + 1], ub[j + 1], ub[j])
            for l, uvv in zip(f.loops, uvs):
                l[uvl].uv = uvv
    if hems:
        # free edges: the foot (row 0), the turned-back edge (last row), both sides (first and last
        # column). Each gets a band folded in toward the bed, HEM wide, as the spread's thickness.
        def band(edge, inward_fn, slot_of, duv):
            """duv: (du, dv) in metres: which way the unfolded coordinate runs on past this edge."""
            new = [bm.verts.new(v.co + inward_fn(c)) for (v, c) in edge]
            for k in range(len(edge) - 1):
                v0, v1 = edge[k][0], edge[k + 1][0]
                f = bm.faces.new((v1, v0, new[k], new[k + 1]))
                f.material_index = slot_of(edge[k][1], edge[k + 1][1])
                hem_faces.add(f)
                tw, th = tex_m(SLOTS[f.material_index])
                vb = 0.0 if f.material_index == 0 else TEX['linen']['percale_v'][0] + 0.03
                c0, c1 = edge[k][1], edge[k + 1][1]
                for l, c, m in zip(f.loops, (c1, c0, c0, c1), (0, 0, 1, 1)):
                    if f.material_index == 0 and abs(c[3]) > XR + 1e-6 and c[4] < YR - 1e-6:
                        u, v = corner_uv(c[3], c[4], duv[0] != 0)    # a corner vertex: its half's layout
                    elif f.material_index == 0:
                        u, v = sq_a(c[3]), sq_b(c[4])
                    else:   # the sheet; a lower-layer corner of the first roll face sits at the fold
                        u, v = sq_a(c[3]), (c[4] if c[5] == 1 else turn_len)
                    l[uvl].uv = ((u + m * duv[0]) / tw, (vb + v + m * duv[1]) / th)
            return new

        def inward_hang(c):
            n = c[1]
            hl = c[2]
            if hl > 0:     # hanging: in to the layer under it (bed side, or the spread under the turned
                # sheet), so the edge closes against it with no daylight under the hem, and up
                w = 2 * ROLL_R if c[5] == 1 else drape_room(c)   # the sheet's hem lands on the spread
                return Vector((-n.x * w, -n.y * w, HEM * 0.55))
            return Vector((0, 0, -min(HEM * 0.8, 2 * ROLL_R - EPS)))     # lying on top: down to the layer under it

        def drape_room(c):
            # distance from the cloth to the bed's side under it, less a millimetre
            p = c[0]
            dx = abs(p.x) - MW if abs(n_of(c).x) > 0.3 else 1.0
            dy = (FOOT - p.y) if n_of(c).y < -0.3 else 1.0
            return max(0.002, min(dx, dy) - 0.002)

        def n_of(c):
            return c[1]
        same = lambda c0, c1: SLOTS.index('fabric') if c0[5] == 0 and c1[5] == 0 else SLOTS.index('linen')
        # foot hem (row 0), left to right; sides, foot to the turned-back edge
        band([(vs[0][j], grid[0][j]) for j in range(len(cols))], inward_hang, same, (0, -HEM))
        band([(vs[i][-1], grid[i][-1]) for i in range(nr)], inward_hang, same, (HEM, 0))
        band([(vs[i][0], grid[i][0]) for i in reversed(range(nr))], inward_hang, same, (-HEM, 0))
        # the turned-back edge: down onto the spread under it
        band([(vs[-1][j], grid[-1][j]) for j in reversed(range(len(cols)))],
             lambda c: -c[1] * (2 * ROLL_R - EPS) + Vector((0, -0.004, 0)),   # onto the spread, never through it
             same, (0, -HEM))
    # Folded back over itself the sheet shows its other side: wound consistently, the roll and the turned
    # sheet would face into the fold and be culled, leaving the spread showing through. Turn them over.
    return obj_from(bm, 'spread', shade=lambda f: WELT if f in hem_faces else 1.0,
                    flip=lambda f: f.material_index == SLOTS.index('linen'))


XR = MW + EPS - (CH + EPS)      # the spread's flat top ends here (|x|) ...
YR = FOOT - EPS + (CH + EPS)    # ... and here (y), where it starts to round over the mattress edge


def corner_cell(cell):
    """A face of the spread past both the side and the foot edge: the corner cone."""
    return all(abs(c[3]) >= XR - 1e-6 and c[4] <= YR + 1e-6 for c in cell) and \
        any(abs(c[3]) > XR + 1e-6 for c in cell) and any(c[4] < YR - 1e-6 for c in cell)


def corner_uv(a, b, side):
    """UV (metres) on the foot corners. The unfolded quarter-plane folds onto a cone there, which would
    squeeze the cloth to 460 px/m; a cone is developable, so each half is laid out by its own arc length
    (down the cloth, and round the corner at its radius), mitred on the diagonal like a sewn corner.
    side: the half that continues the side flap (else the foot flap's half)."""
    r = CH + EPS
    arc = math.pi * r / 2
    sx = 1.0 if a >= 0 else -1.0
    dx, dy = max(0.0, abs(a) - XR), max(0.0, YR - b)
    L = math.hypot(dx, dy)
    phi = math.atan2(dy, dx)
    out = r * math.sin(L / r) if L <= arc else r + STAND * min(1.0, (L - arc) / 0.05) + FLARE * (L - arc)
    if side:
        return sx * (XR + squeeze(L)), YR - phi * out
    return sx * (XR + (math.pi / 2 - phi) * out), YR - squeeze(L)


def squeeze(d):
    """UV distance for d metres of cloth past the flat top: the round over the mattress edge is one
    segment, a chord 10% shorter than its arc, so the arc's metres are scaled to the chord."""
    r = CH + EPS
    arc = math.pi * r / 2
    chord = r * math.sqrt(2)
    return d * chord / arc if d <= arc else d - (arc - chord)


def sq_a(a):
    return math.copysign(XR + squeeze(abs(a) - XR), a) if abs(a) > XR else a


def sq_b(b):
    return YR - squeeze(YR - b) if b < YR else b


def spread_cols(top_segs, hang_segs):
    """Unfolded a positions: the left hang, the left round, the top in top_segs, the right round, the
    right hang. The spread is pulled left: it hangs HANG_L on the left and HANG_R on the right."""
    r = CH + EPS
    xr = MW + EPS - r
    arc = math.pi * r / 2
    left = [-(xr + arc + HANG_L * k / hang_segs) for k in range(hang_segs, 0, -1)]
    right = [xr + arc + HANG_R * k / hang_segs for k in range(1, hang_segs + 1)]
    top = [-xr + 2 * xr * k / top_segs for k in range(top_segs + 1)]
    return left + [-xr - arc] + top + [xr + arc] + right


def spread_rows(top_segs, hang_segs):
    r = CH + EPS
    yr = FOOT - EPS + r
    arc = math.pi * r / 2
    hang = [yr - arc - HANG_F * k / hang_segs for k in range(hang_segs, 0, -1)]
    top = [yr + (FOLD_Y - yr) * k / top_segs for k in range(top_segs + 1)]
    return hang + [yr - arc] + top


# ---- pillows
def pillow(cx, cy, yaw, w, d, h, stations, dent):
    """A soft pillow: a lens section (seam all round its edge) swept across x, flat underneath where it
    lies on the mattress, the ends pinched thin and pulled in at the corners, a dent where the head was."""
    bm = bmesh.new()
    rows = []
    z0 = MAT_Z1 + 0.0004
    for t in stations:
        end = 1.0 - min(1.0, min(t, 1.0 - t) / max(1e-6, stations[1]))
        th = h * (1.0 - 0.72 * end)
        dd = d / 2 - 0.035 * end
        top_d = dent * (1.0 - (2 * t - 1) ** 2)
        x = -w / 2 + w * t + (1 if t < 0.5 else -1) * 0.018 * end
        sec = [(-dd, th * 0.45), (-dd * 0.45, th - top_d * 0.6), (dd * 0.45, th - top_d), (dd, th * 0.45),
               (dd * 0.45, 0.0), (-dd * 0.45, 0.0)]
        rows.append([Vector((x, yy, z0 + zz)) for yy, zz in sec])
    c, s = math.cos(yaw), math.sin(yaw)
    vs = [[bm.verts.new((cx + p.x * c - p.y * s, cy + p.x * s + p.y * c, p.z)) for p in row] for row in rows]
    n = len(vs[0])
    uvl = bm.loops.layers.uv.verify()
    tw, th_m = tex_m('linen')
    v0 = TEX['linen']['percale_v'][0] + 0.05

    def arclen(row):   # u runs round the section (wraps), v across the pillow
        out = [0.0]
        for i in range(1, n + 1):
            out.append(out[-1] + (row[i % n] - row[i - 1]).length)
        return out
    for a, b, ra, rb in zip(vs, vs[1:], rows, rows[1:]):
        la, lb = arclen(ra), arclen(rb)
        for i in range(n):
            j = i + 1
            f = bm.faces.new((a[i], a[j % n], b[j % n], b[i]))
            f.material_index = 1
            for l, (u, v) in zip(f.loops, ((la[i], ra[i].x), (la[j], ra[j % n].x), (lb[j], rb[j % n].x), (lb[i], rb[i].x))):
                l[uvl].uv = (u / tw, (v0 + v + w / 2) / th_m)
    for row, rv, flip in ((vs[0], rows[0], False), (vs[-1], rows[-1], True)):
        f = bm.faces.new(list(reversed(row)) if flip else row)
        f.material_index = 1
        for l in f.loops:
            k = row.index(l.vert)
            l[uvl].uv = ((rv[k].y + 0.5) / tw, (v0 + 0.72 + rv[k].z - z0) / th_m)
    return obj_from(bm, 'pillow')


# ---- builds
ARC0 = [-0.685, -0.571, -0.343, -0.114, 0.114, 0.343, 0.571, 0.685]
SPIN0 = [-0.457, -0.228, 0.0, 0.228, 0.457]


def build():
    parts = mattress()
    parts += frame()
    parts += headboard(ARC0, SPIN0)
    parts.append(spread(spread_cols(5, 2), spread_rows(5, 2), 2, hems=True))
    parts.append(pillow(-0.335, 0.70, math.radians(-2.0), 0.64, 0.44, 0.14, [0.0, 0.13, 0.5, 0.87, 1.0], 0.035))
    parts.append(pillow(0.33, 0.67, math.radians(5.0), 0.62, 0.42, 0.13, [0.0, 0.13, 0.5, 0.87, 1.0], 0.0))
    return parts


def build_lod1():
    """10 to 20 m: no knobs, no groove, three spindles, an arc in three spans, no frame cross rail,
    a coarser spread without hem bands, pillows in two spans."""
    parts = mattress(groove=False)
    parts += frame(cross=False)
    inner = HB_W - POST
    parts += headboard([-inner, -0.23, 0.23, inner], [-0.4575, 0.0, 0.4575], knobs=False)
    parts.append(spread(spread_cols(3, 1), spread_rows(3, 1), 2, hems=True))   # hems close the layers' edges here too
    parts.append(pillow(-0.335, 0.70, math.radians(-2.0), 0.64, 0.44, 0.14, [0.0, 0.5, 1.0], 0.0))
    parts.append(pillow(0.33, 0.67, math.radians(5.0), 0.62, 0.42, 0.13, [0.0, 0.5, 1.0], 0.0))
    return parts


def build_lod2(ext):
    """20 m and beyond: the silhouette. A bed block (spread colour above the hem line, shadowed ticking
    below it, sheet at the head), a pillow slab, two posts and two straight rails. ext: LOD0's AABB, so
    the block stays inside the collider."""
    (x0, y0, _z0), (x1, _y1, _z1) = ext
    parts = []
    hem_z = MAT_Z1 - CH - max(HANG_L, HANG_R)
    bm = box_bm(x0 + 0.01, y0 + 0.005, 0.0, x1 - 0.01, HEAD, MAT_Z1 + EPS + 0.01, 'fabric')
    for z in (hem_z,):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=(0, FOLD_Y, 0), plane_no=(0, 1, 0))
    bm.normal_update()
    for f in bm.faces:
        c = f.calc_center_median()
        f.material_index = 1 if (c.z < hem_z or c.y > FOLD_Y) else 0
    sub_lo = [f for f in bm.faces if f.material_index == 1]
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        tw, th = tex_m(SLOTS[f.material_index])
        ax = dominant(f.normal)
        for l in f.loops:
            a, b = planar(l.vert.co, ax)
            if f.material_index == 0:
                l[uvl].uv = (a / tw, b / th)
            else:
                band = TEX['linen']['ticking_v'] if f.calc_center_median().z < hem_z else TEX['linen']['percale_v']
                l[uvl].uv = (a / tw, (band[0] + 0.01 + (b - (0 if ax != 2 else FOLD_Y)) * (0.3 if ax == 2 else 1.0)) / th)
    parts.append(obj_from(bm, 'bed', shade=lambda f: 0.55 if f.calc_center_median().z < hem_z else 1.0))
    del sub_lo
    top = MAT_Z1 + EPS + 0.01
    bm = box_bm(-0.64, 0.48, top, 0.64, 0.90, top + 0.10, 'linen')
    bm.normal_update()
    uv_box(bm, 'linen', TEX['linen']['percale_v'], 0.0)
    parts.append(obj_from(bm, 'pillows'))
    inner = HB_W - POST
    for s in (-1, 1):
        xa, xb = sorted((s * HB_W, s * inner))
        parts.append(obj_from(steel(box_bm(xa, HEAD, 0.0, xb, HEAD + POST, KNOB_TOP, 'metal'), 'enamel'), 'post'))
    yb, yf = HB_Y - RAIL / 2, HB_Y + RAIL / 2
    parts.append(obj_from(steel(box_bm(-inner, yb, ARC_MID - RAIL - 0.02, inner, yf, ARC_MID - 0.02, 'metal'), 'enamel'), 'top_rail'))
    parts.append(obj_from(steel(box_bm(-inner, yb, LOW_RAIL, inner, yf, LOW_RAIL + RAIL, 'metal'), 'enamel'), 'low_rail'))
    return parts


# ---- QC (as furn_sofa_a.py and items_test.py)
def bvh(o):
    me = o.data
    vs = [o.matrix_world @ v.co for v in me.vertices]
    return vs, BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), me


def floating(parts, gap=CONTACT):
    """Indices of parts that don't touch the first part, directly or through others."""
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


def closed(o):
    bm = _bm_of(o)
    ok = all(len(e.link_faces) == 2 for e in bm.edges)
    bm.free()
    return ok


def _bm_of(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    return bm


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
    """Pairs where one part sinks into another: for a closed part, any vertex of the other inside it
    deeper than `depth`; for the open spread, any triangle of the other part crossing its surface
    (the baggie's 'no bud face may cross the plastic' test, lessons L-012)."""
    t = [bvh(o) for o in parts]
    shut = [closed(o) for o in parts]
    bad = []
    for a in range(len(parts)):
        for b in range(len(parts)):
            if a == b:
                continue
            if shut[b]:
                for v in t[a][0]:
                    if inside(t[b][1], v):
                        near = t[b][1].find_nearest(v)
                        if near[3] > depth:
                            bad.append((parts[a].name, parts[b].name, round(near[3], 4)))
                            break
            elif a < b or shut[a]:
                hits = t[a][1].overlap(t[b][1])
                if hits and os.environ.get('BED_DEBUG'):
                    for ia, ib in hits:
                        pa = [t[a][0][k] for k in t[a][2].polygons[ia].vertices]
                        pb = [t[b][0][k] for k in t[b][2].polygons[ib].vertices]
                        print('CROSS', parts[a].name, [tuple(round(c, 3) for c in p) for p in pa], parts[b].name, [tuple(round(c, 3) for c in p) for p in pb])
                if hits:
                    bad.append((parts[a].name, parts[b].name, f'{len(hits)} crossing tris'))
    return bad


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
    """Native px/m per slot, measured from the UVs: sqrt(UV area in px^2 / area in m^2), with the
    share of each slot's area above the cap (texel.py: 128 px/m) and where the worst face sits."""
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


def finish_lod(parts, name, shift):
    names = [o.name for o in parts]
    loose = floating(parts)
    hits = intersections(parts)
    o = join(parts, name)
    bm = _bm_of(o)
    bmesh.ops.translate(bm, verts=bm.verts, vec=shift)
    clean = topology.clean(bm)
    bm.to_mesh(o.data)
    bm.free()
    o.data.color_attributes.active_color = o.data.color_attributes[0]
    o.data.color_attributes.render_color_index = 0
    vs = [v.co for v in o.data.vertices]
    lo = [round(min(v[i] for v in vs), 4) for i in range(3)]
    hi = [round(max(v[i] for v in vs), 4) for i in range(3)]
    return o, {'tris': tri_count(o), 'parts': len(names), 'loose_parts': [names[i] for i in loose],
               'intersections': hits, 'topology_clean': clean, 'aabb_min': lo, 'aabb_max': hi,
               'size_m': [round(hi[i] - lo[i], 4) for i in range(3)],
               'px_per_m': density(o),
               'tris_by_slot': {m.name: sum(len(p.vertices) - 2 for p in o.data.polygons if p.material_index == i)
                                for i, m in enumerate(o.data.materials)}}


def aabb(parts):
    vs = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
    return (Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))),
            Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs))))


def main(argv):
    global MATS
    clean_scene()
    MATS = [mat(s, os.path.join(HERE, '..', '..', '..', 'game', 'assets', 'textures', 'props', TEX[s]['texture'])) for s in SLOTS]
    parts = build()
    lo, hi = aabb(parts)
    hb = [o for o in parts if o.name.split('.')[0] in ('post', 'knob', 'top_rail', 'low_rail', 'spindle')]
    body = [o for o in parts if o not in hb]
    boxes = {'body': aabb(body), 'headboard': aabb(hb)}
    # pivot: centre of the footprint, lowest point at z = 0 (R2). Same shift for every LOD.
    shift = Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z))
    bed, report = finish_lod(parts, NAME, shift)
    report = {'asset': NAME, 'budget': '200-800 (Medium prop)', **report, 'pivot_shift': [round(c, 4) for c in shift]}
    # colliders, in Godot axes (x, y up, z = -Blender y): the bed body and the headboard, two boxes whose
    # union is the mesh AABB (R3: no box bigger than what you see; one AABB box would put 40 cm of
    # invisible wall over the mattress)
    report['colliders'] = {}
    for k, (a, b) in boxes.items():
        a, b = a + shift, b + shift
        report['colliders'][k] = {'size': [round(b.x - a.x, 4), round(b.z - a.z, 4), round(b.y - a.y, 4)],
                                  'centre': [round((a.x + b.x) / 2, 4), round((a.z + b.z) / 2, 4), round(-(a.y + b.y) / 2, 4)]}
    report['lods'] = {}
    ext = ((lo.x, lo.y, lo.z), (hi.x, hi.y, hi.z))
    for lvl, builder in ((1, build_lod1), (2, lambda: build_lod2(ext))):
        _o, r = finish_lod(builder(), f'{NAME}_lod{lvl}', shift)
        report['lods'][f'lod{lvl}'] = r
    glb = argv[argv.index('--glb') + 1] if '--glb' in argv else None
    if '--export' in argv:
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
