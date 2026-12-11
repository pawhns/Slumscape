// Shared body of facade_window.gdshader (opaque, a drawn room behind every pane) and
// facade_glass.gdshader (SEE_THROUGH: the house's interior is loaded and shows through the glass).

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
uniform float room_day = 0.22;       // how bright a room reads from the sunny street
uniform vec3 room_size = vec3(3.4, 2.9, 4.0);   // width, floor to ceiling, depth (m)
uniform vec2 window_size = vec2(1.0, 1.7);      // the glass a room is traced through, sill at 0.85
uniform float see_alpha = 0.14;   // how much clean glass shows of itself, see-through variant only

const vec3 WALLS[6] = vec3[](vec3(0.82, 0.78, 0.66), vec3(0.62, 0.74, 0.62), vec3(0.6, 0.68, 0.8),
	vec3(0.86, 0.68, 0.56), vec3(0.7, 0.7, 0.68), vec3(0.84, 0.8, 0.5));
global uniform float practical_glow;
global uniform float clock_hour;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// The room behind a pane at window-local q (0..1 across and up), seen along the view ray.
vec3 room(vec2 q, vec3 view, vec3 n, mat4 view_matrix, float seed) {
	vec3 up = normalize((view_matrix * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 t = normalize(cross(up, n));
	vec3 b = cross(n, t);
	vec3 ray = -view;
	vec3 d = vec3(dot(ray, t), dot(ray, b), max(-dot(ray, n), 0.05));
	float ox = (hash(vec2(seed, 3.1)) - 0.5) * 1.2;   // the window is rarely in the middle of its room
	vec3 p = vec3((q.x - 0.5) * window_size.x - ox, 0.85 + q.y * window_size.y, 0.0);
	float hw = room_size.x * 0.5;
	float tx = ((d.x > 0.0 ? hw : -hw) - p.x) / d.x;
	float ty = ((d.y > 0.0 ? room_size.y : 0.0) - p.y) / d.y;
	float tz = (room_size.z - p.z) / d.z;
	float th = min(min(tx, ty), tz);
	vec3 h = floor((p + d * th) * 10.0) / 10.0;      // chunky, like the textures round it
	vec3 wall = WALLS[int(hash(vec2(seed, 7.7)) * 5.99)];
	vec3 c;
	if (th == tz) {
		c = wall;
		float dx = (hash(vec2(seed, 1.3)) - 0.5) * 2.0;
		if (abs(h.x - dx) < 0.45 && h.y < 2.1) { c = wall * 0.45; }                       // doorway
		float fx = (hash(vec2(seed, 5.9)) - 0.5) * 2.4;
		if (abs(h.x - fx) < 0.8 && h.y < 0.85) { c = vec3(0.34, 0.24, 0.2) * (0.8 + hash(vec2(seed, 2.2)) * 0.6); } // sofa, bed
		if (abs(h.x + fx * 0.5) < 0.3 && abs(h.y - 1.6) < 0.25) { c = vec3(0.3, 0.32, 0.36); }  // a picture
	} else if (th == tx) {
		c = wall * 0.72;
		float wz = 1.0 + hash(vec2(seed, 4.4)) * 2.0;   // a wardrobe or shelf against one side wall
		if ((d.x > 0.0) == (hash(vec2(seed, 6.6)) > 0.5) && abs(h.z - wz) < 0.45 && h.y < 1.9) {
			c = vec3(0.3, 0.22, 0.17) * (h.y > 1.0 && h.y < 1.05 ? 0.6 : 1.0);
		}
	} else if (d.y < 0.0) {
		c = vec3(0.42, 0.3, 0.2) * (mod(h.x * 5.0, 2.0) < 1.0 ? 1.0 : 0.88);              // floorboards
	} else {
		c = vec3(0.86, 0.84, 0.8);
		if (length(h.xz - vec2(0.0, room_size.z * 0.5)) < 0.25) { c = vec3(1.4, 1.3, 1.1); } // the ceiling light
	}
	return c * (1.0 - clamp(th * 0.11, 0.0, 0.5));   // darker the deeper it goes
}

void fragment() {
	vec3 w = texture(albedo_tex, UV).rgb;
	ALBEDO = w * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	if (COLOR.g > 0.5) {
		float house = hash(floor(NODE_POSITION_WORLD.xz * 2.0));
		float key = COLOR.r * 97.0 + COLOR.b * 17.0 + NODE_POSITION_WORLD.y * 0.71;
		float glare = clamp((dot(w, vec3(0.333)) - 0.32) * 3.0, 0.0, 1.0);
		// the covering, if any: how much of this texel it hides (k), its colour, how much light it passes
		int kind = int(floor(COLOR.a * 16.0));
		float k = 0.0;
		vec3 cov = vec3(0.0);
		vec3 pass_light = vec3(1.0);
		float leak = 0.0;
		vec3 inside = vec3(1.0);   // the room, where there is one to see
		bool pane = UV2.x > -0.5;
#ifdef SEE_THROUGH
		bool from_room = false;
#endif
		if (pane) {
			// the offsets are whole steps of 2; a pane edge can sit a hair below 0 or above 1
			float cx = floor((UV2.x + 0.01) * 0.5);
			float cy = floor((UV2.y + 0.01) * 0.5);
			vec2 q = vec2(clamp(UV2.x - 2.0 * cx, 0.0, 1.0), 1.0 - clamp(UV2.y - 2.0 * cy, 0.0, 1.0));   // across, up
#ifdef SEE_THROUGH
			// seen from the room (the pane's back, or a pane facing in): the covering's other side,
			// left and right swapped, no street glare on the glass, no glow meant for the street
			vec3 n_world = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
			from_room = !FRONT_FACING || dot(n_world, normalize(MODEL_MATRIX[2].xyz)) < 0.0;
			if (from_room) { q.x = 1.0 - q.x; glare = 0.0; }
#endif
			inside = room(q, VIEW, NORMAL, VIEW_MATRIX, hash(vec2(key, house * 13.0)));
			ALBEDO = mix(inside * room_day, w * tint.rgb, glare * 0.4);
#ifdef SEE_THROUGH
			// the house's interior is loaded behind this glass: show it, keep a little tint and the glare
			ALBEDO = w * tint.rgb;
			ALPHA = mix(see_alpha, 0.75, glare);
			if (from_room) { ALBEDO = vec3(0.85, 0.9, 0.92); ALPHA = see_alpha * 0.5; }
			inside = vec3(1.0);
			if (kind == 1) { kind = 15; }   // blinds hang behind the glass as real ones (blind.gd)
#endif
			if (kind < 8) {
				int ci = clamp(int(cx), 0, 7);
				float drawn = (cy + 0.5) / 8.0;
				vec2 cq = q;
				float mask = 1.0;
				float edge = 0.0;
				float cord = 0.0;   // a shade's pull ring or a blind's cord: pale, solid, past the hem
				if (kind <= 1) {            // shade, blind: pulled down from the head
					mask = step(1.0 - drawn, q.y);
					edge = mask * (1.0 - step(1.0 - drawn + 0.03, q.y));
					float hem = 1.0 - drawn;
					vec2 qq = floor(q * vec2(20.0, 34.0)) / vec2(20.0, 34.0);
					if (kind == 0 && abs(qq.x - 0.5) < 0.06 && qq.y < hem && qq.y > hem - 0.09) {
						mask = 1.0; cord = 1.0;                         // the pull ring
						if (abs(qq.x - 0.5) < 0.02 && qq.y > hem - 0.06 && qq.y < hem - 0.02) { mask = 0.0; cord = 0.0; }
					}
					if (kind == 1 && abs(qq.x - 0.88) < 0.03 && qq.y < hem + 0.02 && qq.y > max(hem - 0.4, 0.05)) {
						mask = 1.0; cord = 1.0;                         // the cord, hanging past the bottom rail
					}
				} else if (kind == 2) {     // curtains: two panels drawn back from a gap, a header across
					float half_w = 0.5 - drawn * 0.36;
					// a household that opens them wide ties them back: pinched at the tie, flared below
					bool tied = drawn > 0.55;
					float qy = floor(q.y * 28.0) / 28.0;
					if (tied) {
						float pinch = exp(-pow((qy - 0.4) * 3.2, 2.0));
						half_w = mix(0.46, 0.1, pinch * 0.9 + (qy > 0.4 ? 0.0 : 0.25 * (0.4 - qy)));
					}
					if (q.x < half_w) { cq.x = q.x / half_w * 0.5; }
					else if (q.x > 1.0 - half_w) { cq.x = 0.5 + (q.x - (1.0 - half_w)) / half_w * 0.5; }
					else { mask = 0.0; }
					if (tied && abs(qy - 0.4) < 0.025 && mask > 0.0) { edge = 1.0; }   // the tie band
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
				if (kind == 2) { cov *= paint; }
				if (kind == 4) {   // the sheet's print: stripes, plaid or plain, one per household colour
					int pat = ci % 3;
					vec2 pq = floor(cq * vec2(16.0, 28.0));
					float band = pat == 0 ? mod(pq.x, 4.0) : (pat == 1 ? mod(pq.x, 5.0) : 9.0);
					float bandy = pat == 1 ? mod(pq.y, 7.0) : 9.0;
					vec3 ground = mix(vec3(1.0), paint, 0.35);
					vec3 inkc = paint * 0.8;
					vec3 pc = ground;
					if (band < 2.0) { pc = inkc; }
					if (bandy < 2.0) { pc = band < 2.0 ? paint * 0.55 : mix(ground, inkc, 0.7); }
					if (pat == 2) {   // a beach towel: one colour, two pale bands near each end
						float yb = mod(pq.y, 28.0);
						pc = (abs(yb - 4.0) < 1.0 || abs(yb - 24.0) < 1.0) ? ground : paint;
					}
					cov *= pc;
				}
				if (edge > 0.0) { cov *= 0.55; }
				if (cord > 0.0) { cov = vec3(0.86, 0.83, 0.74); }
				k = mask * max(max(tex.a, edge), cord);
				// light through it: [shade, blind, curtain, lace, sheet, foil, newspaper, cardboard]
				float tr = kind == 0 ? 0.6 : (kind == 1 ? 0.12 : (kind == 2 ? 0.35 : (kind == 3 ? 0.7 :
					(kind == 4 ? 0.4 : (kind == 6 ? 0.3 : 0.0)))));
				pass_light = mix(vec3(1.0), cov * tr * 1.6, k);
				if (kind == 5) {
					leak = (q.x < 0.04 || q.x > 0.96 || q.y < 0.025 || q.y > 0.975) ? 1.0 : 0.0;
				}
				// the glass's glare stroke still shows in front of what's behind it
				ALBEDO = mix(ALBEDO, mix(cov * 0.82, w * tint.rgb, glare * 0.6), k);
#ifdef SEE_THROUGH
				ALPHA = max(ALPHA, k);
				if (from_room) { ALBEDO = mix(vec3(0.9), mix(cov, vec3(0.92, 0.9, 0.85), 0.3), k); }   // linings are pale
#endif
			}
		}
		float lit = hash(vec2(key, house * 37.0));
		int h0 = int(floor(clock_hour)) % 24;
		float occ = mix(lit_by_hour[h0], lit_by_hour[(h0 + 1) % 24], fract(clock_hour));
		if (lit < lit_window_share * occ) {
			float kind_l = 1.0 - lit / lit_window_share;
			vec3 col = kind_l < 0.7 ? vec3(1.0, 0.72, 0.38) : (kind_l < 0.9 ? vec3(0.55, 0.38, 0.2) : vec3(0.45, 0.6, 1.0));
			float glass = mix(clamp(1.0 - dot(w, vec3(0.333)) * 2.5, 0.0, 1.0), 1.0, k); // the glare stroke stays dim
			vec3 seen = pane ? mix(inside * 0.85 + 0.04, vec3(1.0), k) : vec3(1.0);   // the lit room, where it shows
			EMISSION = col * glass * seen * pass_light * window_glow * practical_glow;
#ifdef SEE_THROUGH
			if (pane) { EMISSION *= k; }   // clear glass: the interior's own lamps light the room, not the pane
			if (pane && from_room) { EMISSION = vec3(0.0); }
#endif
		}
		EMISSION += grow_light * leak * window_glow * 0.8 * practical_glow;
	}
}
