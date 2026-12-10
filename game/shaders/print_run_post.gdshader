// Slumscape "Print Run" post: silhouette ink lines from depth + normals, gritty grade, misregistration, paper, grain.
// Put on a QuadMesh (size 2x2, flip_faces off) parented to the camera, with extra_cull_margin large.
// Skin is tagged by materials writing ROUGHNESS = 0.13 (see skin.gdshader), so no ink lines cross faces and hands.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;

uniform vec3 key_ink : source_color = vec3(0.094, 0.090, 0.110);
uniform vec3 paper : source_color = vec3(0.949, 0.925, 0.878);
uniform float line_strength : hint_range(0.0, 1.0) = 0.18; // Clean PS2: a faint silhouette, not ink
uniform float line_px = 1.6;              // line width at 1080p
uniform float depth_edge = 0.06;          // relative depth jump that counts as an edge
uniform float normal_edge = 0.55;         // 1 - dot(n, n_neighbour) that counts as a crease
uniform float far_fade_m = 70.0;          // lines thin out with distance like ink on a far plate
uniform float grit : hint_range(0.0, 1.5) = 0.0;
uniform float misreg_px = 0.0;
uniform float paper_tint : hint_range(0.0, 1.0) = 0.0;
uniform float gamma_crush = 1.0;
uniform vec3 shadow_tone = vec3(0.98, 0.99, 1.02);
uniform vec3 highlight_tone = vec3(1.01, 1.00, 0.98);
uniform float saturation = 1.05;
uniform float grain_amount = 0.0;        // no film grain: it tires the eye over hours (Clean PS2, 2026-12-08)
uniform float vignette = 0.08;
uniform float retro_lines = 360.0;       // > 0: the frame is drawn on a grid this many pixels tall (360, the developer's pick after play, 2026-12-09; was 448), hard pixels, UI untouched; 0 is off
uniform float banding = 0.0;              // PS2-ish colour steps; 0 disables (off since Clean PS2)

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * noise(p); p *= 2.03; a *= 0.5; } return s; }

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}
vec4 nr(vec2 uv) { vec4 t = texture(nr_tex, uv); return vec4(normalize(t.xyz * 2.0 - 1.0), t.w); }

// One grid pixel's colour: the average of its area, not the single point at its centre. Fine
// detail (brick mortar, slab joints) finer than a grid pixel otherwise aliases into moire rings.
// Four linear taps a quarter cell out are an exact box over a 2x2 block of the 3D buffer
// (scaling_3d 0.5 at 1440p) and a close one at other sizes.
vec3 cell(vec2 uv, vec2 px) {
	if (retro_lines <= 0.0) return texture(screen_tex, uv).rgb;
	vec2 q = px * 0.25;
	return 0.25 * (texture(screen_tex, uv + vec2(-q.x, -q.y)).rgb + texture(screen_tex, uv + vec2(q.x, -q.y)).rgb
		+ texture(screen_tex, uv + vec2(-q.x, q.y)).rgb + texture(screen_tex, uv + vec2(q.x, q.y)).rgb);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 res = VIEWPORT_SIZE;
	float k = res.y / 1080.0;
	if (retro_lines > 0.0) {
		// Snap to a console-sized pixel grid: each block shows the scene at its centre, and ink,
		// grain and misregistration all work in those big pixels.
		res = vec2(round(retro_lines * res.x / res.y), retro_lines);
		uv = (floor(uv * res) + 0.5) / res;
		k = 1.0 / max(line_px, 0.001); // lines one grid pixel wide
	}
	vec2 px = 1.0 / res;

	// faint plate misregistration: red and blue drift a little
	vec2 o = vec2(misreg_px * k, 0.0) * px;
	vec3 c = cell(uv, px);
	c.r = cell(uv + o, px).r;
	c.b = cell(uv - o * 0.7 + vec2(0.0, o.x), px).b;

	// ink lines from depth and normal discontinuities
	float d0 = lin_depth(uv, INV_PROJECTION_MATRIX);
	vec4 n0 = nr(uv);
	float edge = 0.0;
	vec2 offs[4] = vec2[](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1));
	float skin = step(abs(n0.w - 0.13), 0.015);
	for (int i = 0; i < 4; i++) {
		vec2 suv = uv + offs[i] * px * line_px * k;
		float d1 = lin_depth(suv, INV_PROJECTION_MATRIX);
		vec4 n1 = nr(suv);
		float de = abs(d1 - d0) / max(d0, 0.1);
		float ne = 1.0 - dot(n0.xyz, n1.xyz);
		edge = max(edge, max(smoothstep(depth_edge, depth_edge * 2.0, de), smoothstep(normal_edge, normal_edge + 0.3, ne)));
		skin = min(skin, step(abs(n1.w - 0.13), 0.015));     // eroded skin mask: the outer silhouette keeps its line
	}
	edge *= 1.0 - 0.95 * skin;
	edge *= 1.0 - smoothstep(far_fade_m * 0.5, far_fade_m, d0) * 0.7;
	edge *= 0.7 + 0.3 * step(0.3, fbm(uv * res / 26.0));      // broken, hand-inked line

	// grade: crushed blacks, teal shadows, sodium highlights, saturation
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = pow(max(c, vec3(0.0)), vec3(gamma_crush));
	c *= mix(shadow_tone, highlight_tone, smoothstep(0.15, 0.8, l));
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturation);
	if (banding > 0.0) {
		vec2 dp = floor(FRAGCOORD.xy / 2.0);
		float bay = fract(dot(dp, vec2(0.5, 0.25)) + 0.125 * mod(dp.y, 2.0));
		c = floor(c * banding + bay) / banding;
	}

	// paper and grit. The paper turns with the camera (shifted by yaw and pitch, like the halftone
	// grid) so looking around and head bob don't drag the world under a pattern fixed to the screen;
	// film grain is re-rolled 24 times a second, as film is, instead of sitting still on the glass.
	vec2 fp = FRAGCOORD.xy / k;
	vec3 fwd = -INV_VIEW_MATRIX[2].xyz;
	float px_per_rad = 540.0 * PROJECTION_MATRIX[1][1];
	vec2 pp = fp + vec2(atan(fwd.x, -fwd.z), -asin(clamp(fwd.y, -1.0, 1.0))) * px_per_rad;
	float fib = fbm(vec2(pp.x / 1.4, pp.y / 7.0)) * 0.5 + fbm(pp / 3.0) * 0.5;
	c *= mix(vec3(1.0), paper, paper_tint) * (1.0 - grit * 0.07 * fib);
	vec2 grain_seed = vec2(37.0, 17.0) * mod(floor(TIME * 24.0), 61.0);
	c += (hash(floor(fp / 2.0) + grain_seed) - 0.5) * grain_amount * grit + (fbm(pp / 140.0) - 0.5) * 0.02 * grit;
	c *= 1.0 - 0.18 * smoothstep(0.86, 0.98, fbm(pp / 22.0 + 11.0)) * grit;
	c = mix(c, key_ink, edge * line_strength);
	vec2 q = uv - 0.5;
	c *= 1.0 - grit * vignette * smoothstep(0.45, 0.85, length(q));
	ALBEDO = clamp(c, 0.0, 1.0);
}
