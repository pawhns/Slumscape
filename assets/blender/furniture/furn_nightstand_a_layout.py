"""Shared sizes and sheet islands for the nightstands (furn_nightstand_a, furn_nightstand_b): the build
(furn_nightstand_a.py) and the texture (furn_nightstand_a_tex.py) both read this, so every island lands
where the UVs put it.

Sheet furn_nightstand_a.png: 256 x 128 px at 128 px/m (2 m x 1 m), u right, v up, in sheet metres.
  wood band A   u 0.00-1.50, v 0.50-1.00  straight-grain veneer (the 1950s maple nightstand)
  wood band B   u 0.00-1.50, v 0.00-0.50  knotty pine with cathedral figure (the 1970s colonial one)
  end grain     u 1.50-1.75, v 0.00-0.50  panel edges and leg ends cut across the grain
  brass         u 1.75-2.00, v 0.50-1.00  knob and sabots (slot 'hardware', never tinted)
  (u 1.75-2.00, v 0.00-0.50 is free; the cubby's back board is dark by vertex colour)
Each part maps planar 1 m to 1 m (128 px/m exactly), grain running along the part's grain axis.
"""
PX_PER_M = 128
SHEET_M = (2.0, 1.0)
BAND = {'a': (0.0, 0.5), 'b': (0.0, 0.0)}     # (u0, v0) of each wood band, 1.5 x 0.5 m
BAND_U = 1.5
BAND_V = 0.5
END_GRAIN = (1.5, 0.0)                          # 0.25 x 0.5 m
BRASS = (1.75, 0.5)                             # 0.25 x 0.5 m
TOP_U = 0.0                                     # each top sits at the start of its band (the ring / burn)

# ------------------------------------------------------------ furn_nightstand_a: 1950s maple, drawer over cubby
A_W, A_D = 0.46, 0.36          # case width and depth
A_T = 0.018                    # panel thickness
A_LEG_H = 0.19                 # case bottom height (top of the legs)
A_CASE_TOP = 0.60              # top of the sides, the top slab sits on it
A_TOP_T = 0.025
A_TOP_OVER = 0.008             # top overhang, front and sides (flush at the back)
A_SHELF_Z = 0.44               # underside of the divider between the drawer and the cubby
A_DRAWER_SET = 0.02            # drawer front set back from the case front (first_pass line 2: >= 2 cm)
A_LEG_TOP = 0.036
A_LEG_BOT = 0.024
A_LEG_SPLAY = 0.014            # each foot kicks out this far (x and y) from under its top
A_LEG_IN = 0.022               # leg top's outer faces in from the case's outer faces
A_SABOT_H = 0.03               # brass shoe on each foot
A_GALLERY_H = 0.022            # the raised lip along the top's back and sides
A_GALLERY_T = 0.014
A_TOP_RING = (0.33, 0.18, 0.034)   # glass ring on the top: (u, v) in the top's island, radius (m)
A_LEG_ISL = 1.10               # all four legs share one island in band A (u)

# ------------------------------------------------------------ furn_nightstand_b: 1970s colonial pine, two drawers
B_W, B_D = 0.48, 0.38
B_BASE_H = 0.09                # bracket-foot apron
B_APRON_T = 0.02
B_PLINTH = (0.09, 0.11)        # moulding over the apron
B_PLINTH_OVER = 0.008
B_CASE = (0.11, 0.615)
B_CASE_IN = 0.0                # case flush with the apron's faces
B_TOP_T = 0.025
B_TOP_OVER = 0.015
B_DRAWER_PROUD = 0.02          # lipped drawer fronts stand proud (first_pass line 2)
B_DRAWER_MARGIN = 0.018        # case face showing round the drawers
B_DRAWER_GAP = 0.008
B_FOOT_W = 0.075               # bracket foot width at the floor
B_ARCH_H = 0.055               # height of the scalloped cut between the feet
B_TOP_BURN = (0.36, 0.035)     # a cigarette burn on the top near its front edge (u, v in the top's island)
