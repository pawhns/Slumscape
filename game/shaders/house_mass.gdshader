// The body behind a rowhouse front (HouseMass): side walls, parapet, coping, roof deck, rear wall.
// One atlas (house_mass.png, author_mass.py): 4 x 4 cells of 64 px, each tiled on its own across
// 1 m, so every wall keeps 64 px/m like the fronts. UV is metres on the face (u along, v up), UV2.x
// the cell, UV2.y a window id; COLOR.rgb a baked shade (reveals, soffits). Rear and lot-line windows
// light at night by the same rule as the fronts' (facade_window.gdshader).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

#include "res://shaders/house_mass.gdshaderinc"
