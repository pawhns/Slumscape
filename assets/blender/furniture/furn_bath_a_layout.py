"""Shared measurements for the walk-up bathroom set (furn_bath_a.py builds, furn_bath_a_tex.py paints):
furn_tub_a (cast-iron roll-rim clawfoot tub), furn_toilet_a (close-coupled two-piece toilet) and
furn_sink_a (pedestal sink with separate hot and cold taps).

Blender metres: front faces -Y (Godot +Z), the back (+Y) goes against the wall, lowest point z = 0,
centred on x. Two shared sheets at 128 px/m (texel.py cap), so the three pieces share two materials:
  furn_bath_a_china.png  256 x 256 (2 x 2 m). Slot 'china': glazed porcelain and the tub's paint.
  furn_bath_a_metal.png  128 x 128 (1 x 1 m). Slot 'metal': chrome, seat plastic, water, iron, rubber.
Islands below are (u, v) in sheet metres, v up.
"""
PX_PER_M = 128
CHINA_PX = (256, 256)
METAL_PX = (128, 128)

# ---- furn_tub_a: 5 ft roll-rim clawfoot (real: 60 x 30 in, rim 24 in)
TUB_A, TUB_B = 0.76, 0.38      # half length (x) and half width (y) at the roll's outside
TUB_N = 2.6                    # superellipse exponent of the plan
TUB_RIM_Z = 0.603              # top of the roll
TUB_FLOOR_X = -0.07            # the basin floor sits toward the drain end (-x), the far end slopes for a back
TUB_DRAIN = (-0.50, 0.0)       # drain in the basin floor, under the spout
TUB_SPOUT_TIP = (-0.575, 0.0)  # where the spout's water lands (x, y): the rust drip starts below it
# the rings of the one closed shell, bottom up then down inside: (cx, a, b, z)
TUB_RINGS = [
    (0.0, TUB_A - 0.17, TUB_B - 0.13, 0.165),   # underside, capped (iron)
    (0.0, TUB_A - 0.075, TUB_B - 0.065, 0.205),
    (0.0, TUB_A - 0.028, TUB_B - 0.026, 0.30),
    (0.0, TUB_A - 0.030, TUB_B - 0.030, 0.556),  # shell top, under the roll
    (0.0, TUB_A, TUB_B, 0.578),                  # roll, outside
    (0.0, TUB_A - 0.026, TUB_B - 0.026, TUB_RIM_Z),  # roll, top
    (0.0, TUB_A - 0.054, TUB_B - 0.054, 0.580),  # roll, inner lip
    (-0.01, TUB_A - 0.072, TUB_B - 0.068, 0.47),
    (-0.04, TUB_A - 0.13, TUB_B - 0.105, 0.33),
    (TUB_FLOOR_X, TUB_A - 0.25, TUB_B - 0.17, 0.235),  # basin floor, capped
]
TUB_OUTER = 4                  # rings 0..4 are paint (outside), 5.. are glaze (roll top and basin)
# (round 2 dropped a ring at 0.45 m, where the wall runs straight, to spend its triangles on the ends)
TUB_FEET = [(sx * 0.53, sy * 0.215) for sx in (-1, 1) for sy in (-1, 1)]   # where each leg meets the shell
TUB_FOOT_OUT = 0.058           # how far the ball stands out past the leg's top
TUB_BALL_R = 0.03
TUB_TAP_Y = 0.075              # hot and cold valves either side of the spout, on the inside of the -x end
TUB_TAP_Z = 0.515
TUB_SUPPLY_X = -0.767          # supply legs down the outside of the -x end to the floor

# ---- furn_toilet_a: 1960s-70s close-coupled round-front toilet (real: tank 19.5 in wide, rim 15 in)
TOI_N = 2.3
TOI_RIM_Z = 0.395
TOI_RINGS = [   # (cy, a, b, z): foot to rim outside, then down inside to the water (bowl 3 cm clear of the
                # tank's front, room for the raised lid on its hinges)
    (0.02, 0.12, 0.215, 0.0),       # floor ring, capped
    (0.02, 0.112, 0.207, 0.035),
    (-0.005, 0.098, 0.19, 0.16),     # the waist over the trapway
    (-0.08, 0.158, 0.236, 0.27),
    (-0.105, 0.185, 0.256, 0.355),
    (-0.11, 0.18, 0.25, 0.391),     # rim, outside top edge
    (-0.11, 0.158, 0.226, TOI_RIM_Z),   # rim top, inside edge (under the seat)
    (-0.118, 0.137, 0.196, 0.36),
    (-0.14, 0.092, 0.125, 0.295),
    (-0.148, 0.07, 0.092, 0.275),   # water, capped
]
TOI_OUTER = 5
TOI_DECK = (-0.11, 0.12, 0.11, 0.33, 0.27, TOI_RIM_Z)   # x0, y0, x1, y1, z0, z1: bowl back to under the tank
TOI_TANK = (-0.245, 0.172, 0.245, 0.35, TOI_RIM_Z, 0.742)
TOI_TANK_R = 0.03
TOI_LID = (-0.255, 0.16, 0.255, 0.35, 0.742, 0.766)
TOI_SEAT = (-0.11, 0.179, 0.249, 0.134, 0.19, TOI_RIM_Z, 0.418)   # cy, outer a, b, inner a, b, z0, z1
TOI_HINGE_Y = 0.153
TOI_LEVER = (0.215, 0.665)    # y, z on the tank's left side

# ---- furn_sink_a: 1940s pedestal sink, 22 x 18 in, rim 33 in, two separate taps
SNK_N_FRONT, SNK_N_BACK = 3.0, 8.0
SNK_RIM_Z = 0.845
SNK_RINGS = [   # (cy, a, b, z, n_back): underside up to the rim, then down inside to the floor
    (0.0, 0.205, 0.165, 0.70),
    (0.0, 0.265, 0.2, 0.775),
    (0.0, 0.28, 0.21, 0.832),
    (0.0, 0.272, 0.203, SNK_RIM_Z),
    (-0.045, 0.222, 0.128, SNK_RIM_Z),
    (-0.045, 0.2, 0.112, 0.80),
    (-0.04, 0.125, 0.068, 0.748),   # basin floor, capped
]
SNK_OUTER = 3
SNK_PED = [(0.05, 0.13, 0.11, 0.0), (0.05, 0.124, 0.104, 0.035), (0.05, 0.085, 0.075, 0.12),
           (0.05, 0.074, 0.066, 0.52), (0.04, 0.135, 0.105, 0.712)]
SNK_SPLASH = (-0.24, 0.168, 0.24, 0.21, SNK_RIM_Z - 0.004, 0.935)
SNK_TAP_X = 0.14
SNK_TAP_Y = 0.128
SNK_DRAIN = (0.0, -0.04)

# ---- china sheet islands (metres, v up)
TUB_IN_UV0 = (0.02, 1.22)       # tub basin and roll top from above: x -0.76..0.76, y -0.38..0.38
TOI_BOWL_UV0 = (1.58, 1.40)     # toilet bowl from above: x -0.19..0.19, y -0.37..0.15
TOI_BOWL_ORIGIN = (-0.19, -0.37)
SNK_BASIN_UV0 = (0.02, 0.38)    # sink basin, rim and deck from above: x -0.28..0.28, y -0.21..0.21
TILE = (0.64, 0.38, 1.24, 0.84)          # clean glaze: tank, lid, deck, splash, pedestal top, basin underside
TUB_OUT_V = (0.86, 1.20)        # tub paint band: shell and feet, u around, v up (floor at the bottom)
BASE_V = (0.0, 0.36)            # toilet outside and sink pedestal: u around, v up, floor grime at the bottom
TUB_OUT_SPAN = 1.96             # u length of the tub band (the shell's ring is ~4 m: squeezed, never denser)

# ---- metal sheet bands (v, metres)
CHROME_V = (0.84, 1.0)
SEAT_V = (0.68, 0.84)
WATER_V = (0.52, 0.68)
IRON_V = (0.36, 0.52)
RUBBER_V = (0.20, 0.36)
HOT_UV = (0.02, 0.02, 0.46, 0.18)     # red disc on the hot tap's handle
COLD_UV = (0.54, 0.02, 0.98, 0.18)    # blue on the cold
