"""furn_counter_a: measurements shared by the build (furn_counter_a.py, needs bpy) and the texture
painter (furn_counter_a_tex.py, numpy only). Round 2 paints the whole front of the run as one
elevation in the paint texture, so both scripts have to agree on where every front, panel, pull and
hinge sits. Metres; x along the run, y depth (front at -y), z up.

Two runs share every measurement but the length: COUNTER_VARIANT=a (default) is the 2.2 m run of three
cabinets; COUNTER_VARIANT=b (furn_counter_b) is the short 1.4 m run for kitchens under about 3 m, a
0.9 m sink base and a 0.48 m drawer base.
"""
import os

VARIANT = os.environ.get('COUNTER_VARIANT', 'a')
if VARIANT == 'b':
    L_TOP = 0.70             # worktop half length (1.4 m)
    L_CAB = 0.69
else:
    L_TOP = 1.10             # worktop half length (2.2 m)
    L_CAB = 1.09             # carcass half length: the top overhangs each end by 10 mm
Y_NOSE, Y_BACK = -0.31, 0.31  # worktop front edge (the aluminium band's face), backsplash back
Z_DECK, Z_UNDER = 0.91, 0.872  # deck, worktop underside (38 mm self-edged top)
Z_SPLASH = 1.012             # backsplash top
Y_SPLASH = 0.29              # backsplash front face
Y_FRAME = -0.285             # face frame (carcass front)
Y_KICK, Z_KICK = -0.21, 0.10  # toe kick face and height
LIP = 0.016                  # door and drawer face proud of the frame
LIP_OVER = 0.010             # the lip overlaps the frame by 10 mm each side
Y_FACE = Y_FRAME - LIP       # the fronts' face

# cabinets: (x0, x1) of each box along the run; openings sit inside 40 mm end stiles and 25 mm half-stiles
if VARIANT == 'b':
    CABS = [(-L_CAB, 0.21), (0.21, L_CAB)]
    SINK_K = 0
else:
    CABS = [(-L_CAB, -0.49), (-0.49, 0.41), (0.41, L_CAB)]
    SINK_K = 1
SINK_X = (CABS[SINK_K][0] + CABS[SINK_K][1]) / 2         # the bowl's centre, mid sink base
Z_RAIL_B = Z_KICK + 0.035                # bottom rail top
Z_DOOR1 = 0.672                          # door opening top
Z_DRAW0, Z_DRAW1 = 0.707, 0.837          # drawer opening

# recessed panel on every front (round 2): a flat stile round a panel sunk PANEL_D behind the face,
# reached by a PANEL_S wide slope
STILE_DOOR, STILE_DRAWER = 0.05, 0.034
PANEL_S, PANEL_D = 0.007, 0.005

# pulls: polished brass wire pulls, 102 mm (4 in) centres
PULL_C = 0.102
PULL_OUT = 0.018             # standoff of the bar's back from the face it sits on (18 mm: the bar's front
                             # stays inside R3's 2 cm past the worktop nose, so the colliders need no air box)
PULL_H = 0.0065              # half the bar's visible face (13 mm)
PULL_W = 0.005               # half the bar's depth (10 mm)
PULL_DOOR_TOP = 0.085        # a door pull's centre, this far below the opening's top

# hinges: surface-mount 1970s semi-concealed hinges, painted on the hinge-side stile and frame
HINGE_H = 0.06               # leaf height
HINGE_IN = 0.035             # leaf centre this far in from the front's top or bottom edge

# paint texture (256 x 256 px, 2 m x 2 m of texture): rows 0..ELEV_ROWS are the front elevation of the
# whole run (x -1.1..1.1 across the 256 px: 116 px/m; z ELEV_Z..0 down the rows: 128 px/m)
PAINT_PX = 256
ELEV_ROWS = 112
ELEV_Z = 0.875
ELEV_PX_X = min(PAINT_PX / (2 * L_TOP), 128.0)   # 116.4 px/m on the long run, the 128 cap on the short one
ELEV_PX_Z = 128.0


def openings():
    """(x0, x1, z0, z1, kind, pull) per front, in frame openings; kind 'drawer', 'false', 'door'.
    pull: 'mid' centred (drawer), 'l'/'r' the edge the door pull sits on (hinges on the other)."""
    out = []
    for k, (c0, c1) in enumerate(CABS):
        x0 = c0 + (0.04 if k == 0 else 0.025)
        x1 = c1 - (0.04 if k == len(CABS) - 1 else 0.025)
        if k == SINK_K:   # sink base: a false front, two doors on a 40 mm centre stile
            out.append((x0, x1, Z_DRAW0, Z_DRAW1, 'false', None))
            xm = (x0 + x1) / 2
            out.append((x0, xm - 0.02, Z_RAIL_B, Z_DOOR1, 'door', 'r'))
            out.append((xm + 0.02, x1, Z_RAIL_B, Z_DOOR1, 'door', 'l'))
        else:
            out.append((x0, x1, Z_DRAW0, Z_DRAW1, 'drawer', 'mid'))
            out.append((x0, x1, Z_RAIL_B, Z_DOOR1, 'door', 'r' if k == 0 else 'l'))
    return out


def front_rect(o):
    """The front's outline (x0, x1, z0, z1): the opening plus the lip all round."""
    x0, x1, z0, z1 = o[:4]
    return x0 - LIP_OVER, x1 + LIP_OVER, z0 - LIP_OVER, z1 + LIP_OVER


def stile(o):
    return STILE_DOOR if o[4] == 'door' else STILE_DRAWER


def panel_rect(o):
    """The recessed panel's outline at the face (top of the slope)."""
    fx0, fx1, fz0, fz1 = front_rect(o)
    s = stile(o)
    return fx0 + s, fx1 - s, fz0 + s, fz1 - s


def pull_at(o):
    """(cx, cz, vertical, seat_y) of a front's pull, or None. Door pulls stand on the stile, drawer
    pulls in the panel."""
    x0, x1, z0, z1, kind, where = o
    if where is None:
        return None
    fx0, fx1, fz0, fz1 = front_rect(o)
    if where == 'mid':
        return (x0 + x1) / 2, (z0 + z1) / 2, False, Y_FACE + PANEL_D
    s = stile(o)
    cx = fx1 - s / 2 if where == 'r' else fx0 + s / 2
    return cx, z1 - PULL_DOOR_TOP, True, Y_FACE


def hinges_at(o):
    """(x_edge, side, z_centre) of each hinge on a door: the edge away from the pull."""
    if o[4] != 'door':
        return []
    fx0, fx1, fz0, fz1 = front_rect(o)
    xe, side = (fx0, -1) if o[5] == 'r' else (fx1, 1)
    return [(xe, side, fz1 - HINGE_IN), (xe, side, fz0 + HINGE_IN)]


def elev_uv(x, z):
    """Paint UV of a front-facing point (fronts, face frame, toe kick)."""
    u = (x + L_TOP) * ELEV_PX_X / PAINT_PX
    v = 1.0 - (ELEV_Z - z) * ELEV_PX_Z / PAINT_PX
    return u, v


def elev_px(x, z):
    """(column, row) in the paint texture of a front-facing point."""
    return (x + L_TOP) * ELEV_PX_X, (ELEV_Z - z) * ELEV_PX_Z
