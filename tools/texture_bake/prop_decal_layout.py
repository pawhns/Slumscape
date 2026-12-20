"""Where each one-off graphic sits inside a prop's decal image, shared by the texture author
(author_props.py paints into these rects) and the Blender build (assets/blender/props/props_pass5.py
UVs the matching faces onto them and sizes the faces from them).

Rects are (x0, y0, x1, y1) in texels, row 0 at the top of a 128 x 128 image. Every decal image is
laid out at exactly texel.MAX_PX_PER_M (128 px/m), so a rect's size in texels / 128 IS the face's
size in metres: text drawn one texel at a time lands on screen at the density it was drawn at, and
nothing gets pixelated down afterwards (the old masthead was 580 px/m and chunky() blurred it away).
"""
PX_PER_M = 128
SIZE = 128

# prop_newsbox_a_decal.png: the masthead band above the door and the coin box face
NEWSBOX_MASTHEAD = (0, 0, 55, 14)   # 0.43 x 0.11 m
NEWSBOX_COIN = (60, 0, 69, 18)      # 0.07 x 0.14 m
NEWSBOX_SIDE = (0, 22, 41, 31)      # 0.32 x 0.07 m, the name plate on each side
# prop_newsbox_a_decal2.png: today's front page seen through the door window
NEWSBOX_WINDOW = (0, 0, 38, 42)     # 0.30 x 0.33 m

# prop_mailbox_a_decal.png: the side wordmark (both sides) and the pull-down chute front
MAILBOX_SIDE = (0, 0, 56, 15)       # 0.44 x 0.12 m
MAILBOX_CHUTE = (0, 20, 43, 41)     # 0.34 x 0.16 m
# prop_mailbox_a_decal2.png: the collection-times placard under the chute
MAILBOX_PLACARD = (0, 0, 26, 15)    # 0.20 x 0.12 m

# prop_ac_unit_a_decal.png: the condenser coil seen through the street-side grille, and the
# rating sticker on the side
AC_COIL = (0, 0, 79, 61)            # 0.62 x 0.48 m
AC_STICKER = (84, 0, 94, 7)         # 0.08 x 0.055 m

# Wide decals (256 x 128, still 128 px/m) for graphics over a metre across (style fix 6b):
WIDE = (256, 128)
# prop_dumpster_a_decal.png: the hauler's stencil on the dumpster's upright front panel
DUMPSTER_STENCIL = (0, 0, 156, 48)  # 1.22 x 0.375 m
# prop_bench_a_decal.png: the ad on the back of the bench's backrest board
BENCH_AD = (0, 0, 172, 60)          # 1.34 x 0.47 m, the whole backboard


def size_m(rect):
    x0, y0, x1, y1 = rect
    return (x1 - x0) / PX_PER_M, (y1 - y0) / PX_PER_M


def uv_rect(rect, size=(SIZE, SIZE)):
    """(u0, v0, u1, v1) in Blender's UV space (v up from the bottom of the image) for an image of
    size (w, h) texels."""
    x0, y0, x1, y1 = rect
    w, h = size
    return x0 / w, 1 - y1 / h, x1 / w, 1 - y0 / h
