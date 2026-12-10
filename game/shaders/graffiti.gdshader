// Graffiti on whitebox walls (10_art_direction.md, Graffiti). Paint takes the wall's own texture
// (mortar and board seams show through), its edges catch the light as a thin raised layer, and
// each piece has an age: COLOR.r 0 is fresh, 1 is old (faded, sun-bleached, flaking).
// COLOR.g carries the wall's packed body and base layers (WorldMeshBuilder.wall_color); UV2 is the spot on the wall in metres.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform sampler2DArray wall_layers : source_color, filter_nearest_mipmap, repeat_enable;
uniform float ground_floor_top_m = 4.65; // below this the wall's base material shows, above it the body's
uniform float tile_m = 4.0;
uniform float wall_show = 0.55;    // how much the wall's light and dark shows through the paint
uniform float relief = 0.6;        // how strongly paint edges bend the light
uniform float edge_shadow = 0.35;  // the thin shadow the paint layer throws down and right
uniform float texel = 0.0019531;   // one atlas texel (1 / 512)

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// COLOR.g packs the wall's body and base layers (body * 16 + base), as on the wall itself.
vec3 wall(int packed, vec2 uv, float y) {
	int layer = y < ground_floor_top_m ? packed % 16 : packed / 16;
	return texture(wall_layers, vec3(uv, float(layer))).rgb;
}

void fragment() {
	float age = COLOR.r;
	int id = int(round(COLOR.g * 255.0));
	vec4 g = texture(atlas, UV);
	// Mortar and seams under the paint: the wall's value, around its mean, modulates the paint.
	float w = dot(wall(id, vec2(UV2.x, -UV2.y) / tile_m, UV2.y), vec3(0.299, 0.587, 0.114));
	vec3 paint = g.rgb * mix(1.0, clamp(w / 0.45, 0.4, 1.4), wall_show);
	// Age: sun bleaches toward a chalky grey, paint thins, and old pieces flake off in patches.
	float grey = dot(paint, vec3(0.333));
	paint = mix(paint, vec3(grey) * 1.15 + 0.04, age * 0.65);
	float flake = vnoise(UV2 * 9.0) * 0.6 + vnoise(UV2 * 31.0) * 0.4;
	float a = g.a * (1.0 - age * 0.45) * step(age * 0.55, flake);
	// A raised paint layer: the alpha's slope becomes a normal, and a thin shadow falls below.
	float ax = texture(atlas, UV + vec2(texel, 0.0)).a - texture(atlas, UV - vec2(texel, 0.0)).a;
	float ay = texture(atlas, UV + vec2(0.0, texel)).a - texture(atlas, UV - vec2(0.0, texel)).a;
	NORMAL_MAP = normalize(vec3(-ax * relief, ay * relief, 1.0)) * 0.5 + 0.5;
	float under = texture(atlas, UV - vec2(texel, texel) * 1.5).a * (1.0 - g.a);
	float s = under * edge_shadow * (1.0 - age * 0.6);
	ALBEDO = mix(vec3(0.0), paint, a / max(a + s, 0.001));
	ALPHA = max(a, s);
	ROUGHNESS = 1.0;
}
