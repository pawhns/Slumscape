"""Shared measurements for the walk-up kitchen dinette (furn_dinette_a.py builds, furn_dinette_a_tex.py
paints): furn_table_a (a 1950s chrome dinette table, 36 x 30 in, laminate top in a ribbed aluminium
band) and furn_chair_a (its chrome tube chair with a vinyl seat and a channel-stitched back pad).

Blender metres: front faces -Y (Godot +Z), lowest point z = 0, centred on x and y. Two slots:
  'dinette' furn_dinette_a.png 256 x 128 (2 x 1 m at 128 px/m): laminate and vinyl, drawn light and
            tinted per flat in game (FurniturePiece.tint_surface = "dinette").
  'chrome'  furn_bath_a_metal.png (the bath set's metal sheet, 1 x 1 m): chrome tube and rubber glides.
Islands below are (u0, v0, u1, v1) in sheet metres, v up.
"""
PX_PER_M = 128
SHEET_PX = (256, 128)

# ---- furn_table_a (real: 36 x 30 in, 30 in high)
TAB_W, TAB_D, TAB_H = 0.914, 0.762, 0.762
TAB_R = 0.05                 # corner radius of the top
TAB_TOP_T = 0.022            # laminate on its board
TAB_BAND_H = 0.034           # the aluminium edge band, ribbed (chrome rows in the metal sheet)
TAB_BAND_PROUD = 0.003       # it stands out of the board's edge and 2 mm over the laminate
TAB_APRON_IN = 0.055         # apron rail inset from the top's edge
TAB_APRON_H = 0.065
TAB_LEG_R = 0.0155           # 1 1/4 in chrome tube
TAB_LEG_IN = 0.085           # leg centre from the top's corner (x and y)
TAB_FOOT_H = 0.018           # rubber glide cup

# ---- furn_chair_a (real: 17 in wide, seat 18 in high, 33 in high)
CH_W = 0.43                  # outside of the side frames
CH_TUBE_R = 0.011            # 7/8 in tube
CH_SEAT_Z = 0.455            # top of the seat cushion at its middle
CH_SEAT = (-0.215, -0.215, 0.215, 0.19)   # seat cushion x0, y0, x1, y1
CH_SEAT_T = 0.055
CH_RAIL_Z = 0.395            # top of the side rails the seat pan sits on
CH_BACK_Z = (0.60, 0.81)     # back pad bottom and top
CH_BACK_T = 0.038
CH_FRONT_Y = -0.19           # front legs
CH_REAR_Y = 0.20             # rear feet
CH_POST_TOP_Y = 0.245        # the back posts rake back to here at their tops

# ---- dinette sheet islands (sheet metres)
LAM_TOP = (0.01, 0.01, 0.94, 0.79)       # table top from above, origin at its corner (-W/2, -D/2)
LAM_EDGE = (0.95, 0.80, 1.99, 0.99)      # plain laminate: board edge, apron, underside
SEAT_TOP = (0.95, 0.01, 1.40, 0.46)      # chair seat from above, origin at (-0.225, -0.225)
BACK_FRONT = (1.42, 0.01, 1.88, 0.25)    # back pad's front, u along the pad, v up from its bottom
VINYL = (1.42, 0.27, 1.99, 0.78)         # plain vinyl: cushion sides, pad back and edges
SEAT_ORIGIN = (-0.225, -0.225)
