"""Shared measurements for the walk-up radiator (furn_radiator_a.py builds, furn_radiator_a_tex.py paints).

The real object: a 1920s American Radiator Co. three-column cast-iron steam radiator, 26 in tall, the
sections on a 2 1/2 in pitch, on a one-pipe steam system as a Port Carver walk-up still has in 2003.
Three lengths are built (8, 11 and 14 sections), so radiators under a narrow bedroom window and a wide
parlor window differ in silhouette, not only in paint.

Blender metres: front faces -Y (Godot +Z), the back (+Y) faces the wall (the placement keeps a gap),
lowest point z = 0, centred on x. Two slots: 'paint' (furn_radiator_a.png, 256 x 128 = 2 x 1 m at
128 px/m, drawn near white and tinted per flat in game: FurniturePiece.tint_surface &"paint") and
'metal' (the bath set's shared metal sheet, furn_bath_a_metal.png: chrome, rubber). Islands are
(u, v) in sheet metres, v up.
"""
PX_PER_M = 128
PAINT_PX = (256, 128)

SECTIONS = (5, 8, 11, 14)       # one scene each: furn_radiator_a_s05 (small kitchens), _s08, _s11, _s14
PITCH = 0.0635                  # 2 1/2 in between section centres
RIB_W = 0.046                   # a section's column across x; the 17.5 mm slots between read from 5 m
RIB_C = 0.012                   # chamfer on the column's two front upright edges (shaded smooth)
DEPTH = 0.20                    # front to back (three-column, 8 in)
LEG_H = 0.065                   # the end sections' cast feet
BOT_Z = (LEG_H, 0.125)          # bottom header (the sections' joined lower hubs)
TOP_Z = (0.585, 0.66)           # top header, rounded over the top; 0.66 m stands under a 0.75 m sill
BAR_C = 0.024                   # header rounding, front and back, two facets
LEG_Y = 0.05                    # feet front and back of the centre, on the header's flat underside
LEG_R = (0.017, 0.023)          # top, foot (flared)

# one-pipe steam: the angle valve low on one end, the air vent high on the other
VALVE_Z = 0.095                 # the bottom header's tapping
NIPPLE_R = 0.016
UNION = (0.020, 0.014)          # hex nut: across corners, length
BOSS = (0.021, 0.008)           # the body's cast outlet the union screws onto: radius, length past the body
VALVE_X = 0.072                 # valve body's axis, out from the header's end face
VALVE_BODY = (0.026, 0.068, 0.124)   # radius, z0, z1
BONNET = (0.017, 0.124, 0.152)
STEM = (0.005, 0.152, 0.164)
WHEEL = (0.036, 0.164, 0.178)   # black bakelite handle wheel
RISER_R = 0.021                 # 1 1/4 in supply up from the floor, painted with the radiator
ESCUTCHEON = (0.044, 0.005)     # floor plate round the riser: radius, thickness
VENT_Z = 0.44                   # the vent's tapping on the far end section
VENT_NIP = (0.007, 0.018)       # radius, length out of the end face
VENT_PROFILE = [                # turned chrome vent body, (radius, z from the nipple's axis)
    (0.010, -0.016), (0.018, -0.009), (0.019, 0.030), (0.014, 0.042), (0.0, 0.049)]

# ---- islands, 'paint' sheet (2 x 1 m)
RIB_ISL = [(0.0, 0.0), (0.48, 0.0), (0.0, 0.5), (0.48, 0.5)]   # u round the column (0.47), v up (0.46)
RIB_VENT = 3                    # island used only by the vent end's section (rust drip under the vent)
BAR_TOP_ISL = (0.98, 0.0)       # header islands: u along x, 8 px a section; v round the profile
BAR_BOT_ISL = (0.98, 0.47)
BAR_V = 0.44
CAP_ISL = (0.98, 0.92, 1.30, 0.995)     # header and column end faces, squeezed in
LEG_ISL = (1.32, 0.92, 1.52, 0.995)     # feet, u round, v up (floor scuff at the bottom row)
RISER_ISL = (1.54, 0.92, 1.74, 0.995)   # the painted supply riser
SEAM_PX = 8                     # header texels per section: seams every 8 px

# ---- 'metal' sheet bands (furn_bath_a_layout.py)
CHROME_V = (0.84, 1.0)
RUBBER_V = (0.20, 0.36)


# ---- shapes shared by the build (geometry, UVs) and the painter (where each face lands)
def rib_pts(lod=0):
    """A section's column in plan (x, y), from its front-left corner round through +x: front, chamfer,
    +x side, back, -x side, chamfer. The back corners stay square (they face the wall); LOD1 is a box."""
    hx, hy, c = RIB_W / 2, DEPTH / 2, RIB_C
    if lod:
        return [(-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy)]
    return [(-hx + c, -hy), (hx - c, -hy), (hx, -hy + c), (hx, hy), (-hx, hy), (-hx, -hy + c)]


def bar_profile(top, lod=0):
    """A header's profile (y, z), from the front face round the rounded corners to the back, closing
    along the flat side the sections stand on. Top header rounds over the top, the bottom one under."""
    hy, c = DEPTH / 2, BAR_C
    z0, z1 = TOP_Z if top else BOT_Z
    k = 1.0 - 0.7071
    if top:
        if lod:
            return [(-hy, z0), (-hy, z1 - c), (-hy + c, z1), (hy - c, z1), (hy, z1 - c), (hy, z0)]
        return [(-hy, z0), (-hy, z1 - c), (-hy + c * k, z1 - c * k), (-hy + c, z1),
                (hy - c, z1), (hy - c * k, z1 - c * k), (hy, z1 - c), (hy, z0)]
    if lod:
        return [(-hy, z1), (-hy, z0 + c), (-hy + c, z0), (hy - c, z0), (hy, z0 + c), (hy, z1)]
    return [(-hy, z1), (-hy, z0 + c), (-hy + c * k, z0 + c * k), (-hy + c, z0),
            (hy - c, z0), (hy - c * k, z0 + c * k), (hy, z0 + c), (hy, z1)]


def perim(pts):
    """Cumulative length at each point of a closed outline, and the total."""
    import math
    out, s = [0.0], 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        s += math.hypot(b[0] - a[0], b[1] - a[1])
        out.append(s)
    return out[:-1], s
