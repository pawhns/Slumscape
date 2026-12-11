// Windows, doors' lights and their frames on the Phase 3B facade kit (bld_mercer_rowhouse_*): the
// "window" slot. Same lit-window rule as the whitebox walls (world_surface.gdshader), so a real
// house keeps the city's night: up to lit_window_share of panes lit, following lit_by_hour, warm
// bulbs, some dim, the last ones up TV blue, all scaled by practical_glow (10_art_direction.md,
// Dark nights). Each window's place in the order comes from its vertex colour (r, written per
// window by rowhouse_kit.py), its floor (b, written by HouseAssembler when it merges a house; a
// loose module gets it from its own node height) and the house's position, so every pane of one
// window lights together and the same module stacked on two floors lights differently. g marks glass.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float lit_window_share = 0.35;
// WorldBuildTuning.lit_by_hour: the kit's scenes carry a copy, HouseAssembler sets it from the tuning
uniform float lit_by_hour[24];
uniform float window_glow = 2.2;
global uniform float practical_glow;
global uniform float clock_hour;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 w = texture(albedo_tex, UV).rgb;
	ALBEDO = w * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	if (COLOR.g > 0.5) {
		float house = hash(floor(NODE_POSITION_WORLD.xz * 2.0));
		float key = COLOR.r * 97.0 + COLOR.b * 17.0 + NODE_POSITION_WORLD.y * 0.71;
		float lit = hash(vec2(key, house * 37.0));
		int h0 = int(floor(clock_hour)) % 24;
		float occ = mix(lit_by_hour[h0], lit_by_hour[(h0 + 1) % 24], fract(clock_hour));
		if (lit < lit_window_share * occ) {
			float kind = 1.0 - lit / lit_window_share;
			vec3 col = kind < 0.7 ? vec3(1.0, 0.72, 0.38) : (kind < 0.9 ? vec3(0.55, 0.38, 0.2) : vec3(0.45, 0.6, 1.0));
			float glass = clamp(1.0 - dot(w, vec3(0.333)) * 2.5, 0.0, 1.0); // the glare stroke stays dim
			EMISSION = col * glass * window_glow * practical_glow;
		}
	}
}
