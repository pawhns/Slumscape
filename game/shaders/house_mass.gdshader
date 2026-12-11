// The body behind a rowhouse front (HouseMass): side walls, parapet, coping, roof deck, rear wall.
// One atlas (house_mass.png, author_mass.py): 4 x 4 cells of 64 px, each tiled on its own across
// 1 m, so every wall keeps 64 px/m like the fronts. UV is metres on the face (u along, v up), UV2.x
// the cell, UV2.y a window id; COLOR.rgb a baked shade (reveals, soffits). Rear and lot-line windows
// light at night by the same rule as the fronts' (facade_window.gdshader).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform float lit_window_share = 0.35;
uniform float lit_by_hour[24];
uniform float window_glow = 2.2;
global uniform float practical_glow;
global uniform float clock_hour;

varying flat float cell;
varying flat float wid;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	cell = floor(UV2.x + 0.5);
	wid = UV2.y;
}

void fragment() {
	vec2 o = vec2(mod(cell, 4.0), floor(cell / 4.0)) * 0.25;
	vec2 t = fract(UV);
	vec2 uv = o + vec2(t.x, 1.0 - t.y) * 0.25;
	// derivatives of the unwrapped coordinate, so the tile seam picks no blurry mip
	vec4 tex = textureGrad(atlas, uv, dFdx(UV * 0.25), dFdy(UV * 0.25));
	ALBEDO = tex.rgb * COLOR.rgb;
	// brick cells: each brick gets its own tone from its place on the wall, so a wall does not repeat
	// every metre (the cell's own tones tile with it); parging and tar get a slow blotch
	if (cell < 1.5 || abs(cell - 10.0) < 0.5 || abs(cell - 11.0) < 0.5) {
		// the same common bond author_mass.py paints, worked out per texel, so the joints can be cut in:
		// 4 px courses (the bottom texel row is mortar), stretchers 16 px, a header course every eighth
		vec2 tp = vec2(fract(UV.x), 1.0 - fract(UV.y)) * 64.0;   // texel in the cell, y down
		float py = floor(tp.y);
		float course = floor(py / 4.0);
		float bw = mod(course, 8.0) < 0.5 ? 8.0 : 16.0;
		float bx = mod(floor(tp.x) + (mod(course, 2.0) > 0.5 ? bw * 0.5 : 0.0), bw);
		float row = mod(py, 4.0);
		vec2 nm = vec2(0.0);   // tangent-space tilt: x along u, y up the wall
		if (row > 2.5 || bx > bw - 1.5) {
			ALBEDO *= 0.78;    // the joint, set back in shadow
		} else {
			if (row < 0.5) { nm.y += 0.55; }        // top arris catches the sky
			if (row > 1.5) { nm.y -= 0.55; }        // bottom arris turns down
			if (bx < 0.5) { nm.x -= 0.45; }
			if (bx > bw - 2.5) { nm.x += 0.45; }
		}
		NORMAL_MAP = normalize(vec3(nm, 1.0)) * 0.5 + 0.5;
		float wcourse = floor(UV.y * 16.0);
		float bid = floor(UV.x * 4.0 + mod(wcourse, 2.0) * 0.5);
		ALBEDO *= 0.9 + 0.2 * hash(vec2(bid, wcourse));
		// rain runs down from the coping in streaks that fade over 2 to 4 m, and splash dirt at grade
		if (wid > 0.5) {
			float col = floor(UV.x * 8.0);
			float len = 1.5 + 3.0 * hash(vec2(col, 3.7));
			float s = clamp(1.0 - (wid - UV.y) / len, 0.0, 1.0) * step(0.55, hash(vec2(col, 9.1)));
			ALBEDO *= 1.0 - 0.28 * s;
		}
		ALBEDO *= mix(0.8, 1.0, clamp(UV.y / 0.5, 0.0, 1.0));
	} else if (cell < 3.5) {
		ALBEDO *= 0.9 + 0.15 * hash(floor(UV * 0.7));
	}
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	if (abs(cell - 6.0) < 0.5) {   // glass
		float house = hash(floor(NODE_POSITION_WORLD.xz * 2.0));
		float lit = hash(vec2(wid * 31.0, house * 37.0));
		int h0 = int(floor(clock_hour)) % 24;
		float occ = mix(lit_by_hour[h0], lit_by_hour[(h0 + 1) % 24], fract(clock_hour));
		if (lit < lit_window_share * occ) {
			float k = 1.0 - lit / lit_window_share;
			vec3 col = k < 0.75 ? vec3(1.0, 0.72, 0.38) : vec3(0.45, 0.6, 1.0);
			float glare = clamp(dot(tex.rgb, vec3(0.333)) * 3.0 - 0.6, 0.0, 1.0);
			EMISSION = col * (1.0 - glare) * window_glow * practical_glow * 0.8;
		}
	}
}
