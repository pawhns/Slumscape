// Billboard faces (Billboard, billboard_atlas.png from tools/texture_bake/author_billboards.py):
// printed vinyl on a steel panel. COLOR.r marks the face, COLOR.g a lamp lens, COLOR.b a building's
// backlit letter sign (its pale letters glow, the dark ground stays dark). At night the
// gooseneck lamps light the face from below: brightest at the foot, falling off up the panel, all
// scaled by practical_glow like every lit thing in the city (10_art_direction.md). By day the vinyl
// carries a little sun fade and a few rain runs from the top trim.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform float face_glow = 1.0;
uniform float lens_glow = 6.0;
uniform float sign_glow = 2.5;
global uniform float practical_glow;
uniform bool haze = false;   // on landmarks (the Trust Building's roof sign): the landmark haze, not the city fog

#include "res://shaders/landmark_fog.gdshaderinc"

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 tex = texture(atlas, UV);
	vec3 c = tex.rgb;
	if (COLOR.g > 0.5) {
		ALBEDO = vec3(0.9, 0.86, 0.78);
		EMISSION = vec3(1.0, 0.86, 0.6) * lens_glow * practical_glow;
	} else if (COLOR.b > 0.5) {
		ALBEDO = c;
		float letter = smoothstep(0.3, 0.5, dot(c, vec3(0.333)));
		EMISSION = c * practical_glow * (0.15 + sign_glow * letter);
	} else {
		// rain runs: a few columns darkened from the top, in face space (UV in the atlas cell)
		float col = floor(UV.x * 160.0);
		float run = step(0.82, hash(vec2(col, floor(UV.y * 5.0) * 0.0 + 3.1)));
		float fromtop = fract(UV.y * 5.0);   // 0 at each face's top edge (faces are 128 px rows of a 640 px atlas)
		c *= 1.0 - 0.12 * run * (1.0 - fromtop);
		c = mix(c, vec3(dot(c, vec3(0.333))), 0.06);
		ALBEDO = c;
		float lift = 1.0 - fromtop;   // the lamps sit at the foot: bottom rows brightest
		EMISSION = c * face_glow * practical_glow * mix(0.35, 1.0, lift * lift);
	}
	FOG = haze ? landmark_haze(VERTEX) : city_fog(VERTEX);
	ROUGHNESS = 0.9;
}
