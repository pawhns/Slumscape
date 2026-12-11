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
uniform sampler2D cover_tex : source_color, filter_nearest_mipmap;
// FrontDressingCatalog.cover_colors: the household colours shades, curtains and sheets are tinted with
uniform vec4 cover_colors[8];
uniform vec3 grow_light : source_color = vec3(0.86, 0.6, 1.0);
global uniform float practical_glow;
global uniform float clock_hour;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 w = texture(albedo_tex, UV).rgb;
	ALBEDO = w * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	if (COLOR.g > 0.5) {
		// the covering, if any: how much of this texel it hides (k), its colour, how much light it passes
		int kind = int(floor(COLOR.a * 16.0));
		float k = 0.0;
		vec3 cov = vec3(0.0);
		vec3 pass_light = vec3(1.0);
		float leak = 0.0;
		if (kind < 8 && UV2.x > -0.5) {
			// the offsets are whole steps of 2; a pane edge can sit a hair below 0 or above 1
			float cx = floor((UV2.x + 0.01) * 0.5);
			float cy = floor((UV2.y + 0.01) * 0.5);
			vec2 q = vec2(clamp(UV2.x - 2.0 * cx, 0.0, 1.0), 1.0 - clamp(UV2.y - 2.0 * cy, 0.0, 1.0));   // across, up
			int ci = clamp(int(cx), 0, 7);
			float drawn = (cy + 0.5) / 8.0;
			vec2 cq = q;
			float mask = 1.0;
			float edge = 0.0;
			if (kind <= 1) {            // shade, blind: pulled down from the head
				mask = step(1.0 - drawn, q.y);
				edge = mask * (1.0 - step(1.0 - drawn + 0.03, q.y));
			} else if (kind == 2) {     // curtains: two panels drawn back from a gap, a header across
				float half_w = 0.5 - drawn * 0.36;
				if (q.x < half_w) { cq.x = q.x / half_w * 0.5; }
				else if (q.x > 1.0 - half_w) { cq.x = 0.5 + (q.x - (1.0 - half_w)) / half_w * 0.5; }
				else { mask = 0.0; }
				if (q.y > 0.92) { mask = 1.0; cq.x = q.x; }
			} else if (kind == 3) {     // lace: a cafe curtain from the sill up
				mask = step(q.y, 0.4 + drawn * 0.6);
				cq.y = q.y + 0.6 - drawn * 0.6;
			} else if (kind == 7) {     // cardboard over the lower pane
				mask = step(q.y, 0.3 + drawn * 0.4);
			}
			vec2 cell = vec2(float(kind % 4), float(kind / 4));
			vec4 tex = texture(cover_tex, (cell + vec2(clamp(cq.x, 0.0, 0.999), 1.0 - clamp(cq.y, 0.001, 1.0))) * vec2(0.25, 0.5));
			vec3 paint = cover_colors[ci].rgb;
			cov = tex.rgb;
			if (kind == 0) { cov *= mix(vec3(1.0), paint, 0.45); }
			if (kind == 2 || kind == 4) { cov *= paint; }
			if (edge > 0.0) { cov *= 0.55; }
			k = mask * max(tex.a / 1.0, edge);
			// light through it: [shade, blind, curtain, lace, sheet, foil, newspaper, cardboard]
			float t = kind == 0 ? 0.6 : (kind == 1 ? 0.12 : (kind == 2 ? 0.35 : (kind == 3 ? 0.7 :
				(kind == 4 ? 0.4 : (kind == 6 ? 0.3 : 0.0)))));
			pass_light = mix(vec3(1.0), cov * t * 1.6, k);
			if (kind == 5) {
				leak = (q.x < 0.04 || q.x > 0.96 || q.y < 0.025 || q.y > 0.975) ? 1.0 : 0.0;
			}
			// the glass's glare stroke still shows in front of what's behind it
			float glare = clamp((dot(w, vec3(0.333)) - 0.32) * 3.0, 0.0, 1.0);
			ALBEDO = mix(w * tint.rgb, mix(cov * 0.82, w * tint.rgb, glare * 0.6), k);
		}
		float house = hash(floor(NODE_POSITION_WORLD.xz * 2.0));
		float key = COLOR.r * 97.0 + COLOR.b * 17.0 + NODE_POSITION_WORLD.y * 0.71;
		float lit = hash(vec2(key, house * 37.0));
		int h0 = int(floor(clock_hour)) % 24;
		float occ = mix(lit_by_hour[h0], lit_by_hour[(h0 + 1) % 24], fract(clock_hour));
		if (lit < lit_window_share * occ) {
			float kind_l = 1.0 - lit / lit_window_share;
			vec3 col = kind_l < 0.7 ? vec3(1.0, 0.72, 0.38) : (kind_l < 0.9 ? vec3(0.55, 0.38, 0.2) : vec3(0.45, 0.6, 1.0));
			float glass = mix(clamp(1.0 - dot(w, vec3(0.333)) * 2.5, 0.0, 1.0), 1.0, k); // the glare stroke stays dim
			EMISSION = col * glass * pass_light * window_glow * practical_glow;
		}
		EMISSION += grow_light * leak * window_glow * 0.8 * practical_glow;
	}
}
