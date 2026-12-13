// The body of house_mass.gdshader, shared with landmark_mass.gdshader (LANDMARK_HAZE).
#include "res://shaders/landmark_fog.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform float lit_window_share = 0.35;
// off for atlases with no common brick in cells 0, 1, 10, 11 (church_atlas.png)
uniform bool brick_cells = true;
uniform float lit_by_hour[24];
uniform float window_glow = 2.2;
// age: rain streaks down vertical faces, green damp at the foot, moss on up-facing stone, for the
// cells whose bit is set in weather_cells (St. Brendan's and its churchyard: built in 1847)
uniform bool stone_weather = false;
uniform int weather_cells = 65471;   // every cell but 6 (glass)
global uniform float practical_glow;
global uniform float clock_hour;

varying flat float cell;
varying flat float wid;
varying vec3 w_pos;
varying vec3 w_nrm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	cell = floor(UV2.x + 0.5);
	wid = UV2.y;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
	if (brick_cells && (cell < 1.5 || abs(cell - 10.0) < 0.5 || abs(cell - 11.0) < 0.5)) {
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
	} else if (cell > 1.5 && cell < 3.5) {
		ALBEDO *= 0.9 + 0.15 * hash(floor(UV * 0.7));
	}
	if (stone_weather && ((weather_cells >> int(cell)) & 1) == 1) {
		vec3 wn = normalize(w_nrm);
		if (abs(wn.y) < 0.5) {
			float col = floor(UV.x * 5.0);
			float per = 3.0 + 4.0 * hash(vec2(col, 1.3));
			float f = fract((UV.y + hash(vec2(col, 7.7)) * per) / per);
			ALBEDO *= 1.0 - 0.2 * step(0.6, hash(vec2(col, 2.1))) * smoothstep(0.3, 1.0, f);
			float damp = 1.0 - clamp((w_pos.y - 0.15) / 0.8, 0.0, 1.0);
			ALBEDO *= mix(vec3(1.0), vec3(0.74, 0.82, 0.64), damp * 0.7);
		} else if (wn.y > 0.35) {
			// moss in 8 to 16 cm flecks on the texels' own grid, gathered in patches; pale stone shows
			// it less, so marble and dressed granite stay stone
			float patch_share = hash(floor(UV * 1.3) + vec2(5.3));
			float fleck = hash(floor(UV * 8.0) + vec2(3.1)) * 0.7 + hash(floor(UV * 16.0)) * 0.3;
			if (patch_share > 0.45 && fleck > 0.62) {
				float pale = clamp(dot(ALBEDO, vec3(0.333)) * 2.5, 0.0, 1.0);
				ALBEDO = mix(ALBEDO, vec3(0.055, 0.075, 0.03), mix(0.6, 0.3, pale));
			}
		}
	}
#ifdef LANDMARK_HAZE
	FOG = landmark_haze(VERTEX);
#endif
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
