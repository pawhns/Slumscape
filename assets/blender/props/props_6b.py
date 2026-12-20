"""Style fix 6b: the dumpster and the bench get their ribs, lips, posts and slats as geometry instead of
painted stripes (first-pass lines 1 and 2), rebuilt with props_pass5's Builder, grime and export.

Run headless on the kit file (Blender 5.1, or the `bpy` 5.1 wheel):
    blender -b assets/blender/props/street_kit_pass4.blend --python assets/blender/props/props_6b.py
    python assets/blender/props/props_6b.py   # same, with the bpy module
Flags after `--`: --no-save (leave the .blend alone), --no-export, --report-only.

Both keep their footprints, heights and colliders: the dumpster is a route-kit climb aid
(RouteKitTuning.dumpster_size 1.8 x 1.3 x 1.3) and the fire escape's drop ladder reaches its lid.
"""
import os
import sys

import bpy  # first: the bpy wheel only exposes bmesh/mathutils once bpy is loaded
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import props_pass5 as kit  # noqa: E402
from props_pass5 import Builder, layout  # noqa: E402

EXPORT = ('prop_dumpster_a', 'prop_bench_a')


def prism_x(b, profile_yz, x0, x1, mat=0, caps=(True, True)):
    """Extrude a simple YZ profile (convex or not) along x; each side faces out of the profile."""
    n = len(profile_yz)
    area = sum(profile_yz[i][0] * profile_yz[(i + 1) % n][1] - profile_yz[(i + 1) % n][0] * profile_yz[i][1]
               for i in range(n))
    turn = 1.0 if area > 0 else -1.0  # counter-clockwise in (y, z): the outside is to each edge's right
    for i in range(n):
        (ya, za), (yb, zb) = profile_yz[i], profile_yz[(i + 1) % n]
        out = ((zb - za) * turn, -(yb - ya) * turn)
        b.poly([(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], mat, hint=(0, out[0], out[1]))
    if caps[0]:
        b.poly([(x0, y, z) for y, z in profile_yz], mat, hint=(-1, 0, 0))
    if caps[1]:
        b.poly([(x1, y, z) for y, z in profile_yz], mat, hint=(1, 0, 0))


# --------------------------------------------------------------------------------------------
# prop_dumpster_a: 2-yard front-load dumpster, as behind every 2003 East Coast bodega
# Reference: welded steel bin with a slant-bottom front, two hat-channel stiffeners on each side and
# three on the back, a rolled top rail all round, square corner posts, fork pockets on both sides
# (sleeves open at the front for the truck's forks), two skid runners, and two black plastic lids
# with moulded ribs, a front skirt, a grab handle and steel hinge knuckles. 1.8 W x 1.3 D x 1.27 H.
# Slots: 0 green steel, 1 hauler stencil (wide decal), 2 black plastic lids.

D_W = 0.86                      # body half width; rails, ribs and pockets stand out to 0.90
D_Z0, D_TOP = 0.07, 1.19        # body floor (on the skids) and top
D_FRONT, D_BACK = -0.62, 0.60   # upright front panel and back
D_KNEE, D_TOE = 0.62, -0.47     # the front slants in below the knee to the toe at the floor
RAIL_Z = 1.12                   # top rail band from here to D_TOP
PROUD = 0.025                   # ribs and posts stand this far off the skin
EMBED = 0.002                   # attached parts sink this far into what holds them, so no corner sits
                                # on a neighbour's edge (mesh_audit's T-junctions, L-033)


def _slope_y(z):
    return D_TOE + (D_FRONT - D_TOE) * (z - D_Z0) / (D_KNEE - D_Z0)


def build_dumpster(lod=0):
    b = Builder()
    body = [(D_TOE, D_Z0), (D_BACK, D_Z0), (D_BACK, D_TOP), (D_FRONT, D_TOP), (D_FRONT, D_KNEE)]
    prism_x(b, body, -D_W, D_W)
    rw = D_W + 0.03
    # top rail: one closed ring round the rim, standing 3 cm proud; its inner corners are the body's
    # top corners, so the two share vertices instead of meeting on an edge
    inner = [(-D_W, D_FRONT), (D_W, D_FRONT), (D_W, D_BACK), (-D_W, D_BACK)]
    outer = [(-rw, D_FRONT - 0.03), (rw, D_FRONT - 0.03), (rw, D_BACK + 0.03), (-rw, D_BACK + 0.03)]
    for i in range(4):
        j = (i + 1) % 4
        (ix0, iy0), (ix1, iy1), (ox0, oy0), (ox1, oy1) = inner[i], inner[j], outer[i], outer[j]
        b.poly([(ix0, iy0, D_TOP), (ix1, iy1, D_TOP), (ox1, oy1, D_TOP), (ox0, oy0, D_TOP)], hint=(0, 0, 1))
        b.poly([(ix0, iy0, RAIL_Z), (ix1, iy1, RAIL_Z), (ox1, oy1, RAIL_Z), (ox0, oy0, RAIL_Z)], hint=(0, 0, -1))
        mx, my = (ox0 + ox1) / 2, (oy0 + oy1) / 2
        b.poly([(ox0, oy0, RAIL_Z), (ox1, oy1, RAIL_Z), (ox1, oy1, D_TOP), (ox0, oy0, D_TOP)],
               hint=(mx, my - (D_FRONT + D_BACK) / 2, 0))
    # fork pockets: sleeves on both sides, open at the front with a dark bore
    PZ0, PZ1, PY0, PY1, IN = 0.74, 0.90, -0.40, 0.40, 0.02
    for sx in (-1, 1):
        xa, xb = sorted((sx * (D_W - EMBED), sx * (D_W + 0.04)))
        xo = xb if sx > 0 else xa
        b.box(xa, xb, PY0, PY1, PZ0, PZ1, skip=('-x', '+x', '-y'))
        t = 0.006  # sleeve wall
        # the outer face carries the rim's corners on its front edge, so the strips meet it at vertices
        b.poly([(xo, PY0, PZ0), (xo, PY1, PZ0), (xo, PY1, PZ1), (xo, PY0, PZ1)]
               + ([(xo, PY0, PZ1 - t), (xo, PY0, PZ0 + t)] if lod == 0 else []), hint=(sx, 0, 0))
        if lod == 0:
            xi0, xi1 = (xa, xb - t) if sx > 0 else (xa + t, xb)
            wall = xb - t if sx > 0 else xa + t  # the sleeve's outer wall, inner face
            # the rim's top and bottom strips carry a vertex where the outer strip meets them
            b.poly([(xa, PY0, PZ0), (xb, PY0, PZ0), (xb, PY0, PZ0 + t), (wall, PY0, PZ0 + t), (xa, PY0, PZ0 + t)],
                   hint=(0, -1, 0))
            b.poly([(xa, PY0, PZ1 - t), (wall, PY0, PZ1 - t), (xb, PY0, PZ1 - t), (xb, PY0, PZ1), (xa, PY0, PZ1)],
                   hint=(0, -1, 0))
            s0, s1 = sorted((wall, xb if sx > 0 else xa))
            b.poly([(s0, PY0, PZ0 + t), (s1, PY0, PZ0 + t), (s1, PY0, PZ1 - t), (s0, PY0, PZ1 - t)],
                   hint=(0, -1, 0))
            b.poly([(xi0, PY0 + IN, PZ0 + t), (xi1, PY0 + IN, PZ0 + t), (xi1, PY0 + IN, PZ1 - t),
                    (xi0, PY0 + IN, PZ1 - t)], hint=(0, -1, 0))  # the bore's back: the AO darkens it
            for z in (PZ0 + t, PZ1 - t):
                b.poly([(xi0, PY0, z), (xi1, PY0, z), (xi1, PY0 + IN, z), (xi0, PY0 + IN, z)],
                       hint=(0, 0, 1 if z < PZ1 - t else -1))
            b.poly([(wall, PY0, PZ0 + t), (wall, PY0 + IN, PZ0 + t), (wall, PY0 + IN, PZ1 - t),
                    (wall, PY0, PZ1 - t)], hint=(-sx, 0, 0))
        else:
            b.poly([(xa, PY0, PZ0), (xb, PY0, PZ0), (xb, PY0, PZ1), (xa, PY0, PZ1)], hint=(0, -1, 0))
    # the hauler's stencil on the upright front panel, 2 mm proud
    sw, sh = layout.size_m(layout.DUMPSTER_STENCIL)
    sz0 = 0.70
    b.poly([(-sw / 2, D_FRONT - 0.002, sz0), (sw / 2, D_FRONT - 0.002, sz0),
            (sw / 2, D_FRONT - 0.002, sz0 + sh), (-sw / 2, D_FRONT - 0.002, sz0 + sh)],
           1, ('decal', layout.DUMPSTER_STENCIL, layout.WIDE))
    # lids: slab, front skirt onto the rail's face, moulded ribs, grab handle, hinge knuckles
    LZ0, LZ1 = D_TOP, D_TOP + 0.06  # hollow moulded lid; its ribs bring the top to the 1.3 m climb height
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.004, sx * (rw - 0.01)))
        lf, sk = D_FRONT - 0.05, D_FRONT - 0.03 + EMBED  # the lid's front face; the skirt's back
        prism_x(b, [(lf, RAIL_Z + 0.02), (sk, RAIL_Z + 0.02), (sk, LZ0 - EMBED), (D_BACK + 0.035, LZ0 - EMBED),
                    (D_BACK + 0.035, LZ1), (lf, LZ1)], x0, x1, mat=2)  # slab and front skirt, one L
        cx = (x0 + x1) / 2
        if lod == 0:
            for rx in (cx - 0.22, cx + 0.22):
                b.box(rx - 0.025, rx + 0.025, D_FRONT, D_BACK - 0.02, LZ1 - EMBED, LZ1 + 0.05, mat=2,
                      skip=('-z',))
            b.box(cx - 0.10, cx + 0.10, D_FRONT - 0.08, D_FRONT - 0.05 + EMBED, RAIL_Z + 0.03, LZ0 - 0.03,
                  mat=2, skip=('+y',))
            for hx in (cx - 0.30, cx + 0.30):
                b.box(hx - 0.04, hx + 0.04, D_BACK + 0.03 - EMBED, D_BACK + 0.07, RAIL_Z + 0.03, LZ1 - 0.01,
                      skip=('-y',))
    if lod == 0:
        # skids
        for sx in (-1, 1):
            x0, x1 = sorted((sx * 0.58, sx * 0.68))
            b.box(x0, x1, D_TOE + 0.02, D_BACK - 0.02, 0.0, D_Z0 + EMBED, skip=('+z',))
        # side stiffeners (split round the fork pocket) and back stiffeners
        for sx in (-1, 1):
            xa, xb = sorted((sx * (D_W - EMBED), sx * (D_W + PROUD)))
            side = '-x' if sx > 0 else '+x'
            for ry in (-0.22, 0.24):
                for z0, z1 in ((D_Z0, PZ0 + EMBED), (PZ1 - EMBED, RAIL_Z + EMBED)):
                    b.box(xa, xb, ry - 0.03, ry + 0.03, z0, z1, skip=(side, '-z' if z0 > PZ0 else '', '+z'))
        for rx in (-0.45, 0.0, 0.45):
            b.box(rx - 0.03, rx + 0.03, D_BACK - EMBED, D_BACK + PROUD, D_Z0, RAIL_Z + EMBED, skip=('-y', '+z'))
        # front stiffener along the knee
        b.box(-D_W + 0.04, D_W - 0.04, D_FRONT - PROUD, D_FRONT + 0.012, D_KNEE - 0.06, D_KNEE + 0.02,
              skip=('+y',))
        # corner posts: square tube up the back corners, and up the front corners along the slant
        for sx in (-1, 1):
            xa, xb = sorted((sx * (D_W - 0.03), sx * (D_W + 0.03)))
            b.box(xa, xb, D_BACK - 0.03, D_BACK + 0.03, D_Z0, RAIL_Z + EMBED, skip=('+z',))
            b.box(xa, xb, D_FRONT - 0.03, D_FRONT + 0.03, D_KNEE - EMBED, RAIL_Z + EMBED, skip=('+z',))
            n = Vector((0.0, -(D_KNEE - D_Z0), -(D_TOE - D_FRONT))).normalized() * 0.03  # out of the slant
            k, t = Vector((0.0, D_FRONT, D_KNEE)), Vector((0.0, D_TOE, D_Z0))
            prism_x(b, [(k.y - n.y, k.z - n.z), (t.y - n.y, t.z - n.z), (t.y + n.y, t.z + n.z),
                        (k.y + n.y, k.z + n.z)], xa, xb)
    return b


# --------------------------------------------------------------------------------------------
# prop_bench_a: bus-stop bench with an ad on the back, as along 2003 avenues
# Reference: two cast-iron end frames (front leg, rear post, seat flange, arm, arm post, foot pads),
# four painted wooden seat slats with eased top edges resting on the flanges, a painted backboard
# carrying the ad on its street side, a cap rail and a low stretcher. 1.42 W x 0.58 D x 0.98 H.
# Slots: 0 painted iron, 1 the ad (wide decal), 2 painted wood (slats and backboard).

SEAT_Z = 0.40               # top of the seat flanges; slats rest on it
SLAT_D, SLAT_GAP, SLAT_T = 0.10, 0.02, 0.035


def _slat_profile(y0, y1, z0, z1, e):
    return [(y0, z0), (y1, z0), (y1, z1 - e), (y1 - e, z1), (y0 + e, z1), (y0, z1 - e)]


def build_bench(lod=0):
    b = Builder()
    for sx in (-1, 1):
        xo, xi, xf = sx * 0.71, sx * 0.67, sx * 0.63   # outer face, frame inner face, flange inner edge
        x0, x1 = sorted((xo, xi))
        f0, f1 = sorted((xo, xf))
        b.box(x0, x1, 0.17, 0.23, 0.02 if lod == 0 else 0.0, 0.94)        # rear post
        b.box(x0, x1, -0.30, -0.25, 0.02 if lod == 0 else 0.0, SEAT_Z - 0.04, skip=('+z',))  # front leg
        b.box(f0, f1, -0.32, 0.17, SEAT_Z - 0.04, SEAT_Z)                   # seat flange
        b.box(x0, x1, -0.32, 0.17, 0.62, 0.655, skip=('+y',))               # arm
        if lod == 0:
            b.box(x0, x1, -0.30, -0.26, SEAT_Z - 0.002, 0.62 + 0.002, skip=('-z', '+z'))  # arm post
            for y0, y1 in ((-0.32, -0.23), (0.15, 0.25)):                   # foot pads
                b.box(x0, x1, y0, y1, 0.0, 0.02, skip=('+z',))
    # cap rail over both posts, stretcher low between them, a centre flange under the slats
    b.box(-0.71, 0.71, 0.165, 0.235, 0.94, 0.98)
    if lod == 0:
        b.box(-0.67, 0.67, 0.18, 0.22, 0.08, 0.12, skip=('-x', '+x'))
        b.box(-0.02, 0.02, -0.30, 0.17, SEAT_Z - 0.04, SEAT_Z)
    # slats: run end frame to end frame on the flanges, ends cut square and capped (only the arm post
    # covers a few centimetres of the front slat's end)
    for i in range(4):
        y0 = -0.31 + i * (SLAT_D + SLAT_GAP)
        if lod == 0:
            prism_x(b, _slat_profile(y0, y0 + SLAT_D, SEAT_Z, SEAT_Z + SLAT_T, 0.008), -0.669, 0.669, mat=2)
        else:
            b.box(-0.669, 0.669, y0, y0 + SLAT_D, SEAT_Z, SEAT_Z + SLAT_T, mat=2, skip=('-z',))
    # backboard between the posts; its street side is the ad itself, so no decal edge stands off it
    b.box(-0.67, 0.67, 0.18, 0.215, 0.47, 0.94, mat=2, skip=('-x', '+x', '+z', '+y'))
    b.poly([(0.67, 0.215, 0.47), (-0.67, 0.215, 0.47), (-0.67, 0.215, 0.94), (0.67, 0.215, 0.94)], 1,
           ('decal', layout.BENCH_AD, layout.WIDE), hint=(0, 1, 0))
    return b


# --------------------------------------------------------------------------------------------

def _slat_material():
    name = 'prop_bench_a_slat_mat'
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m


def rebuild(name, fn):
    obj, lods = kit._replace_object(name, fn)
    obj.data.name = name  # the old mesh held the name until _replace_object freed it
    if name == 'prop_bench_a':
        for o in [obj] + lods:
            if len(o.data.materials) < 3:
                o.data.materials.append(_slat_material())
    lod2 = bpy.data.objects.get(f'{name}_lod2')
    if lod2 is not None:  # both stop at LOD1, as in pass 5 (20 m, then culled)
        me = lod2.data
        bpy.data.objects.remove(lod2)
        bpy.data.meshes.remove(me)
    ground_z = obj.matrix_world.translation.z
    for o in [obj] + kit.lods_of(obj):
        kit.bake_grime([o], ground_z)
    return obj


def main(argv):
    if not bpy.data.filepath:
        bpy.ops.wm.open_mainfile(filepath=kit.KIT_BLEND)
    if '--report-only' not in argv:
        for name, fn in (('prop_dumpster_a', build_dumpster), ('prop_bench_a', build_bench)):
            rebuild(name, fn)
    for name in EXPORT:
        o = bpy.data.objects[name]
        row = [o] + kit.lods_of(o)
        dims = tuple(round(v, 3) for v in o.dimensions)
        print(f'{name:20s} tris ' + ' / '.join(str(kit.tri_count(x)) for x in row) + f'  dims {dims}')
    if '--report-only' in argv:
        return
    if '--no-export' not in argv:
        for name in EXPORT:
            kit.export_prop(name)
    if '--no-save' not in argv:
        bpy.ops.wm.save_mainfile(filepath=kit.KIT_BLEND, compress=True)


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:])
