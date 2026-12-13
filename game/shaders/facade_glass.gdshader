// The facade window shader for a house whose interior is loaded behind it (HouseAssembler
// .set_see_through): the glass shows the real rooms, blinds are real (blind.gd), the other coverings
// stay drawn on the glass. Same body as facade_window.gdshader; only the glass surface uses it.
// Drawn both sides: from the room a pane shows clear glass or the back of its covering.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, blend_mix, depth_draw_opaque, cull_disabled;
#define SEE_THROUGH
#include "res://shaders/facade_window.gdshaderinc"
