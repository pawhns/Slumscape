"""furn_fridge_a: measurements shared by the build (furn_fridge_a.py, needs bpy) and the texture painter
(furn_fridge_a_tex.py, numpy only). Round 2 paints each door's face as its own elevation, and the menu
card, the magnets and the nameplate take their colour from the door's elevation under them (so the LOD1
doors, which drop those pieces, still show them painted), so both scripts have to agree on where every
part and island sits. Metres; x across the front, y depth (front at -y, back on the wall at +y), z up.
"""

PX_PER_M = 128

# ---- cabinet (one closed sweep with the recessed toe space; its two front vertical edges rounded)
HW = 0.38                       # half width (0.76 m); the doors share the cabinet's sides (L-004)
Y_BACK = 0.36                   # back on the wall
Y_CAB = -0.315                  # cabinet front: 0.675 m off the wall
Y_KICK, Z_KICK = -0.27, 0.10    # toe space: 45 mm deep, 0.10 m high
Z_CAB = 1.65                    # cabinet top, under the cap
CAB_R, CAB_SEG = 0.012, 2       # rounded front vertical edges of the cabinet

# ---- top cap: a trim slab on the cabinet top, its rolled nose flush with the door faces' edges and 4 mm
# over the freezer door's top (a dark slit under it, as the split)
CAP = (Z_CAB, 1.672)            # z0, z1
CAP_R, CAP_SEG = 0.008, 2

# ---- doors
Y_DOOR = -0.325                 # door backs = gasket fronts (10 mm gasket)
Y_FACE = -0.36                  # door faces at their edges: 0.72 m off the wall
CROWN, XC = 0.004, 0.13         # the face's middle panel (|x| < XC) stands 4 mm proud of its edges
ROLL, ROLL_SEG = 0.014, 3       # rolled edge round each door's face
XF = HW - ROLL                  # where the flat face meets the roll
FRESH = (0.105, 1.193)          # fresh-food door z range
FREEZER = (1.205, 1.646)        # freezer door z range: a 12 mm split
GASKET_X = HW - CAB_R - 0.002   # gasket half width: on the flat of the cabinet front, inside its rounding


def face_y(x):
    """The door face's y at x (the crown): Y_FACE at the roll, Y_FACE - CROWN across the middle panel."""
    w = min(1.0, max(0.0, (XF - abs(x)) / (XF - XC)))
    return Y_FACE - CROWN * w


# ---- handles: a long vertical moulded handle, dark brown plastic with a chrome face strip, on two end
# caps (frustum base plates) seated on the door's face, latch side (hinges on the right)
HANDLE_X = -0.30
HANDLES = {'handle_fresh': (0.80, 1.13), 'handle_freezer': (1.27, 1.50)}   # end cap centres (z)
PLATE = (0.017, 0.030, 0.006, 0.003)   # end cap half width, half height, thickness, front inset
BAR_OUT = 0.034                        # end cap's face to the grip's centre line
BAR = (0.012, 0.010, 0.004)            # grip section: half width (x), half depth (y), corner chamfer

# ---- door dressing (each seated on the door's face, L-035)
# takeout menu card on the fresh-food door's middle panel: x0, z0, x1, z1, thickness; its lower right
# corner lifts 5 mm (curl), the rest lies flat
CARD = (-0.12, 0.97, 0.07, 1.16, 0.0015)
CARD_LIFT, CARD_CURL = 0.005, 0.04      # lift at the corner, size of the curled corner (x and z)
# magnets: name, door, x0, z0, x1, z1 (frustums 6 mm thick, faces inset 3 mm); 'yellow' holds the card
MAG_T, MAG_IN = 0.006, 0.003
MAGNETS = [
    ('yellow', 'door_fresh', -0.045, 1.112, -0.005, 1.152),
    ('red', 'door_fresh', 0.165, 1.02, 0.215, 1.06),
    ('blue', 'door_fresh', 0.20, 0.885, 0.235, 0.925),
    ('green', 'door_freezer', -0.10, 1.35, -0.055, 1.39),
]
MAG_COL = {'red': (184, 52, 42), 'yellow': (226, 182, 52), 'blue': (56, 92, 160), 'green': (64, 132, 76)}
# chrome nameplate on the freezer door: x0, z0, x1, z1, thickness, face inset (16 x 5 texels: a 1 texel
# rim round a 14 x 3 field, room for a script mark drawn in straight strokes, L-037)
BADGE = (-0.0625, 1.5703, 0.0625, 1.6094, 0.003, 0.0015)

# ---- hinges (painted steel, enamel tile)
HINGE_MID = (0.31, 0.365, Y_CAB, Y_FACE + ROLL + 0.002, FRESH[1], FREEZER[0])   # x0, x1, y back, y front, z0, z1
HINGE_TOP = (0.285, 0.365, Y_FACE + 0.012, Y_FACE + 0.082, CAP[1], CAP[1] + 0.007)  # x0, x1, y0, y1, z0, z1

# ---- kick grille: a black plate in the toe space with five slanted louvres
GRILLE = (0.37, Y_KICK, 0.012, -0.302, Z_KICK)   # half width, back y, z0, front y, z1 (louvres to 5 mm behind the cabinet front)
LOUVRES = [0.026, 0.042, 0.058, 0.074, 0.090]   # z where each blade meets the plate (its top edge)
LOUVRE_HW = 0.355
# blade profile (dy forward from the plate's face, dz from the top edge): a wedge slanting down and out,
# shallow enough (8 mm on a 16 mm pitch) that the black plate shows between the blades from eye height
LOUVRE = [(0.0, 0.0), (0.0, -0.005), (-0.008, -0.011), (-0.008, -0.008)]

# ---- enamel sheet: 256 x 256 px (2 x 2 m); (u0, v0) of each island in metres, v up from the bottom
ENAMEL_PX = (256, 256)
FRESH_UV0 = (0.01, 0.01)        # fresh-food door face: (x + HW, z - FRESH[0])
FREEZER_UV0 = (0.01, 1.12)      # freezer door face: (x + HW, z - FREEZER[0])
SIDE_UV0 = (0.80, 0.01)         # cabinet ends: (y - Y_CAB, z)
TILE = (1.50, 0.01, 1.99, 1.99) # clean enamel for door edges, back, hinges, toe

# ---- metal sheet: 128 x 128 px (1 x 1 m); bands in v (metres)
METAL_PX = (128, 128)
GASKET_V = (0.875, 1.0)
CHROME_V = (0.75, 0.875)
PLASTIC_V = (0.625, 0.75)       # the handles' dark brown moulded plastic
GRILLE_V = (0.5, 0.625)         # the grille plate behind the louvres: near black
LOUVRE_V = (0.375, 0.5)
GRILLE_PAINT_UV0 = (0.01, 0.01) # LOD1/2 grille face, painted louvres: (x + GRILLE hw, z - GRILLE z0)
