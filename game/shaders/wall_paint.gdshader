// Paint on the exposed side walls of rowhouses (SideDetail): ghost signs, buff patches and tags,
// from wall_sign_atlas.png (tools/texture_bake/author_wall_signs.py). Paint lies on the brick: the
// same common bond house_mass.gdshader draws is worked out here from UV2 (the wall's own metres,
// u back from the front, v up), so mortar joints show through as darker, thinner paint. COLOR.rgb
// tints the piece (buff patches are near-white in the atlas), COLOR.a is its age: 0 fresh, 1 a
// sign painted before the war that the weather has nearly taken.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform float joint_show = 0.35;   // how much paint the mortar joints lose
uniform float max_fade = 0.75;     // the oldest paint keeps this share of its alpha at best
uniform float min_keep = 0.6;      // the most a worn patch takes away

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 g = texture(atlas, UV);
	float age = COLOR.a;
	vec3 paint = g.rgb * COLOR.rgb;
	// the bond of the wall underneath (house_mass.gdshader): 64 px/m, 4 px courses, stretchers 16 px,
	// a header course every eighth
	vec2 tp = vec2(fract(UV2.x), 1.0 - fract(UV2.y)) * 64.0;
	float py = floor(tp.y);
	float course = floor(py / 4.0);
	float bw = mod(course, 8.0) < 0.5 ? 8.0 : 16.0;
	float bx = mod(floor(tp.x) + (mod(course, 2.0) > 0.5 ? bw * 0.5 : 0.0), bw);
	bool joint = mod(py, 4.0) > 2.5 || bx > bw - 1.5;
	// each brick holds paint a little differently; old paint survives on some bricks and not others
	float wcourse = floor(UV2.y * 16.0);
	float bid = hash(vec2(floor(UV2.x * 4.0 + mod(wcourse, 2.0) * 0.5), wcourse));
	// sun bleaches toward chalk, and old paint goes in patches, brick by brick and in blotches
	float grey = dot(paint, vec3(0.333));
	paint = mix(paint, vec3(grey) * 1.1 + 0.05, age * 0.55);
	paint *= 0.92 + 0.12 * bid;
	float blotch = vnoise(UV2 * 1.3) * 0.65 + vnoise(UV2 * 5.0) * 0.35;
	// worn patches thin the paint, never take it off entirely: a gap in a letter makes a word unreadable
	float keep = mix(min_keep, 1.0, smoothstep(age * 0.8 - 0.1, age * 0.8 + 0.15, blotch * 0.75 + bid * 0.25));
	float a = g.a * keep * mix(1.0, max_fade, age);
	// buff (the atlas's bottom-left cell) is rollered on thick and fills the joints; signs and tags
	// are brushed or sprayed and skip into them
	bool buff = UV.x < 0.25 && UV.y > 0.6 && UV.y < 0.8;   // px 0-128 x 384-512 of 512 x 640
	if (buff) {
		keep = 1.0;
		a = g.a * mix(1.0, max_fade, age);
	}
	if (joint) {
		a *= buff ? 1.0 : 1.0 - joint_show * (0.5 + 0.5 * age);
		paint *= 0.82;
	}
	ALBEDO = paint;
	ALPHA = a;
	ROUGHNESS = 1.0;
}
