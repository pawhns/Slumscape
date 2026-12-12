"""furn_stove_a: measurements shared by the build (furn_stove_a.py, needs bpy) and the texture painter
(furn_stove_a_tex.py, numpy only). Round 2 paints each enamel face as its own elevation (door, drawer,
side, cooktop, backguard) and the metal sheet carries the panel's dial print, the window's depth, the
knob faces and the burner tops, so both scripts have to agree on where every part and island sits.
Metres; x across the front, y depth (front at -y, back on the wall at +y), z up.
"""

PX_PER_M = 128

# ---- body (one closed sweep from the floor to the deck: body, rolled cooktop nose and deck)
HW = 0.385                     # half width (0.77 m: the round 1 cooktop's lip is now the whole body)
Y_BACK = 0.33                  # back on the wall
Y_FRAME = -0.29                # front frame: 0.62 m off the wall, the counter's nose line
Y_FACE = -0.33                 # door and drawer faces (40 mm thick)
Y_NOSE = -0.305                # the cooktop's rolled nose
Y_KICK, Z_KICK = -0.25, 0.07   # recessed kick plate
Z_BODY, Z_DECK = 0.885, 0.91   # underside of the cooktop nose (the panel's top), deck
NOSE_TOP = Y_NOSE + 0.013      # where the flat deck starts behind the roll
CHROME_NOSE = 0.016            # the nose's front 16 mm is a chrome strip (metal slot)

# backguard (y, z) profile from the deck at the back, round the chrome cap, down the sloped clock panel
# and its short upright foot. The cap (3 faces, metal slot) stands 5 mm over the slope's top edge.
GUARD = [(Y_BACK, Z_DECK), (Y_BACK, 1.132), (0.300, 1.132), (0.300, 1.120), (0.305, 1.120),
         (0.255, 0.985), (0.255, Z_DECK)]
GUARD_CAP = (1, 2, 3)          # profile segments i -> i+1 that are chrome
GUARD_FRONT = (4, 5)           # the slope (4->5) and the foot (5->6): the painted clock panel

# manifold panel tucked under the nose: x0, y0 (front), z0, x1, y1 (back on the frame), z1
PANEL = (-0.38, Y_NOSE + 0.005, 0.78, 0.38, Y_FRAME, Z_BODY)
KNOB_X = [-0.27, -0.15, 0.0, 0.15, 0.27]
KNOB_Z = (PANEL[2] + PANEL[5]) / 2
# skirted knob, a hexagonal lathe: (radius, distance out from the panel's face)
KNOB = [(0.030, 0.0), (0.021, 0.008), (0.019, 0.032)]
DIAL_R = 0.037                 # the printed dial ring round each knob

# fronts: (x half, z0, z1)
DOOR = (0.365, 0.265, 0.765)
DRAWER = (0.365, 0.085, 0.245)
ROLL = 0.006
# oven window: a chrome bezel tray on the door's face with the glass sunk inside it
WIN_HW, WIN_Z0, WIN_Z1 = 0.275, 0.425, 0.695    # outer edge on the door
WIN_BEZ = 0.016                                  # flat bezel face, inset from the outer edge
WIN_GLASS_IN = 0.022                             # the glass's edge: the bezel's inner wall slopes in 6 mm
WIN_OUT, WIN_GLASS = 0.009, 0.003                # bezel face and glass, out from the door's face
GLASS = (WIN_HW - WIN_GLASS_IN, WIN_Z0 + WIN_GLASS_IN, WIN_Z1 - WIN_GLASS_IN)   # half width, z0, z1
HANDLE = (0.30, 0.725, 0.05, 0.011)   # half span, z, standoff, half section (22 mm bar)
PULL = (0.11, 0.208, 0.012, 0.008)    # flat chrome lip pull: half span, z, depth, half height

# burners and grates
BURNERS = [(-0.19, -0.165), (0.19, -0.165), (-0.19, 0.10), (0.19, 0.10)]
# burner: hexagonal lathe (radius, height over the deck): head with the ports, chamfered cap
BURNER = [(0.036, 0.0), (0.036, 0.008), (0.026, 0.014)]
PAN_R = 0.09                   # painted chrome drip pan
# cast-iron grate: square frame raised on four corner feet, a finger from each inner corner
G_O, G_BAR = 0.12, 0.018       # outer half size, bar width
G_TOP, G_BOT = 0.038, 0.026    # top and underside of the frame over the deck (12 mm lift under the bars)
G_FOOT = 0.02                  # foot reach along each outer edge from the corner
G_FIN_E, G_FIN_T = 0.017, 0.067   # finger base half-width along the hole's edges, tip reach

# ---- enamel sheet: 256 x 256 px, 2 x 2 m; (u0, v0) of each island in metres, v up from the bottom
ENAMEL_PX = (256, 256)
TILE = (0.0, 0.0, 1.0, 1.0)              # clean enamel for edges, frame strips, kick, back, ends
COOK_UV0, COOK_XY0 = (1.01, 0.01), (-HW, Y_NOSE)          # deck: (x, y) -> (u, v)
GUARD_UV0 = (1.01, 0.66)                                   # clock panel: (x, arc length up) -> (u, v)
DOOR_UV0 = (0.01, 1.01)                                    # door face: (x, z) from (-0.365, 0.265)
DRAWER_UV0 = (0.01, 1.53)                                  # drawer face: (x, z) from (-0.365, 0.085)
SIDE_UV0 = (1.01, 1.01)                                    # body ends: (y, z) from (Y_NOSE, 0)

# ---- metal sheet: 128 x 128 px, 1 x 1 m; bands in v (metres)
METAL_PX = (128, 128)
IRON_V = (0.0, 0.25)
CHROME_V = (0.25, 0.375)
KNOB_V = (0.375, 0.5)          # black Bakelite sides at u 0..0.5
KNOB_FACE_C = (0.56, 0.4375)   # centre of the knob face cell (pointer up)
PANEL_V, PANEL_U0 = (0.5, 0.625), 0.005    # the panel's x -0.38 at u PANEL_U0
GLASS_UV0 = (0.01, 0.63)       # glass face: (x, z) from (-GLASS hw, GLASS z0)
BURNER_V = (0.875, 1.0)
BURNER_C = (0.06, 0.9375)      # centre of the burner's top cell (cap and port ring, seen from above)
BURNER_SIDE_U = (0.14, 0.6)    # the head's side band
