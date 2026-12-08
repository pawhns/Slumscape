// The whitebox city's one material (Phase 3A, world mapping). Every vertex carries its surface type
// in COLOR.a (WorldMeshBuilder.SURF_*) and a shade in COLOR.rgb; textures are projected at a fixed
// size in metres, so nothing in the city needs its own UVs. Building walls also get windows and a
// door now and then, laid out per wall from UV (metres along and up the face) and UV2 (the face's
// size), at the tuning's floor heights. Real facades replace this in Phase 3B.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D asphalt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D sidewalk_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D curb_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D concrete_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D roof_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wall_brick_red : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wall_brick_brown : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wall_clapboard : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wall_block : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wall_motel : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D window_tex : source_color, filter_nearest_mipmap;
uniform sampler2D door_tex : source_color, filter_nearest_mipmap;

uniform float tile_m = 4.0;          // a 256 px texture at 64 px per metre (10_art_direction.md)
uniform float small_tile_m = 2.0;    // the 128 px ones: curb and roof
uniform float paving_shade = 0.75;   // sidewalks and curbs read as grey concrete under the warm sun, not tan
uniform float floor_base_m = 0.15;   // walls start on the sidewalk
uniform float ground_floor_h = 3.6;
uniform float upper_floor_h = 3.0;
uniform float bay_m = 3.2;           // one window per bay
uniform float window_w = 1.1;
uniform float window_h = 1.5;
uniform float sill_m = 0.9;
uniform float door_w = 1.1;
uniform float door_h = 2.2;
uniform float door_chance = 0.3;     // ground-floor bays with a door instead of a window
// Grime gradients (10_art_direction.md, Environment): soot and splash at wall bases, runoff under the roof edge.
uniform float base_grime = 0.38;
uniform float base_grime_h = 1.4;
uniform float eave_grime = 0.28;
uniform float eave_grime_h = 0.9;
global uniform float practical_glow; // 0 by day, 1 at night (LightRig.apply)
uniform float lit_window_share = 0.35;
uniform float window_glow = 2.2;      // over 1, so the grade's glow catches lit windows
uniform vec3 lamp_glow = vec3(1.0, 0.54, 0.14) ; // sodium, as the streetlight colour
uniform float drip_len_m = 1.1;      // streaks under each sill (10_art_direction.md, Grime decal kit: drips)
uniform float drip_dark = 0.32;
uniform vec3 grime_tint = vec3(0.92, 0.96, 1.0); // darkens blue most, so grime reads warm

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// World-space box projection: tops take x and z, sides run along their own face.
vec2 project(float size) {
	if (abs(world_n.y) > 0.5) {
		return world_pos.xz / size;
	}
	vec2 t = normalize(vec2(-world_n.z, world_n.x));
	return vec2(dot(world_pos.xz, t), -world_pos.y) / size;
}

vec3 wall_tex(int id, vec2 uv) {
	if (id == 10) return texture(wall_brick_red, uv).rgb;
	if (id == 11) return texture(wall_brick_brown, uv).rgb;
	if (id == 12) return texture(wall_clapboard, uv).rgb;
	if (id == 13) return texture(wall_block, uv).rgb;
	return texture(wall_motel, uv).rgb;
}

// A window or door on this wall at (u, y) metres, or alpha 0 where there's plain wall.
vec4 opening(vec2 face, vec2 size, out vec3 glow) {
	glow = vec3(0.0);
	if (size.x < 2.0) return vec4(0.0); // narrow ends stay blank
	float bays = max(1.0, floor(size.x / bay_m));
	float bw = size.x / bays;
	float bay = floor(face.x / bw);
	float bx = face.x - (bay + 0.5) * bw;
	float y = face.y - floor_base_m;
	float floor_i = y < ground_floor_h ? 0.0 : 1.0 + floor((y - ground_floor_h) / upper_floor_h);
	float floor_y0 = floor_i == 0.0 ? 0.0 : ground_floor_h + (floor_i - 1.0) * upper_floor_h;
	float floor_h = floor_i == 0.0 ? ground_floor_h : upper_floor_h;
	if (floor_y0 + floor_h > size.y - floor_base_m + 0.05) return vec4(0.0); // parapet, not a floor
	float ly = y - floor_y0;
	float seed = hash(vec2(bay, floor(size.x * 7.0) + floor(size.y * 3.0)));
	if (floor_i == 0.0 && seed < door_chance) {
		if (abs(bx) < door_w * 0.5 && ly < door_h) {
			return vec4(texture(door_tex, vec2(bx / door_w + 0.5, 1.0 - ly / door_h)).rgb, 1.0);
		}
		return vec4(0.0);
	}
	if (abs(bx) < window_w * 0.5 && ly > sill_m && ly < sill_m + window_h) {
		vec3 w = texture(window_tex, vec2(bx / window_w + 0.5, 1.0 - (ly - sill_m) / window_h)).rgb;
		// Some rooms are lit at night: mostly warm bulbs, some dim, now and then a TV's blue.
		float lit = hash(vec2(bay * 3.7 + floor_i, seed * 91.0));
		if (lit < lit_window_share) {
			float kind = lit / lit_window_share;
			vec3 col = kind < 0.7 ? vec3(1.0, 0.72, 0.38) : (kind < 0.9 ? vec3(0.55, 0.38, 0.2) : vec3(0.45, 0.6, 1.0));
			float glass = clamp(1.0 - dot(w, vec3(0.333)) * 2.5, 0.0, 1.0); // frames and sills stay unlit
			glow = col * glass * window_glow * practical_glow;
		}
		return vec4(w, 1.0);
	}
	return vec4(0.0);
}

// Darkening from rain streaks running down from the sill of this bay's window; 0 elsewhere.
float drip(vec2 face, vec2 size) {
	if (size.x < 2.0) return 0.0;
	float bays = max(1.0, floor(size.x / bay_m));
	float bw = size.x / bays;
	float bay = floor(face.x / bw);
	float bx = face.x - (bay + 0.5) * bw;
	float y = face.y - floor_base_m;
	float floor_i = y < ground_floor_h ? 0.0 : 1.0 + floor((y - ground_floor_h) / upper_floor_h);
	float floor_y0 = floor_i == 0.0 ? 0.0 : ground_floor_h + (floor_i - 1.0) * upper_floor_h;
	if (floor_y0 + (floor_i == 0.0 ? ground_floor_h : upper_floor_h) > size.y - floor_base_m + 0.05) return 0.0;
	float seed = hash(vec2(bay, floor(size.x * 7.0) + floor(size.y * 3.0)));
	if (floor_i == 0.0 && seed < door_chance) return 0.0; // a door, no sill
	float below = sill_m - (y - floor_y0); // metres under the sill
	if (abs(bx) > window_w * 0.55 || below < 0.0) return 0.0;
	// One streak per 7 cm column, each its own length, fading as it runs down.
	float col = floor(bx / 0.07);
	float len = drip_len_m * (0.25 + 0.75 * hash(vec2(col, bay + floor_i * 17.0)));
	return below < len ? drip_dark * (1.0 - below / len) * step(0.35, hash(vec2(col * 3.1, floor_i))) : 0.0;
}

void fragment() {
	int id = int(round(COLOR.a * 255.0));
	float shade = COLOR.r * 2.0; // textured surfaces carry a grey shade around 0.5
	vec3 c;
	if (id == 1) {
		c = texture(asphalt_tex, project(tile_m)).rgb * shade;
	} else if (id == 2) {
		c = paving_shade * (abs(world_n.y) > 0.5 ? texture(sidewalk_tex, project(tile_m)).rgb : texture(curb_tex, project(small_tile_m)).rgb) * shade;
	} else if (id == 3) {
		c = paving_shade * (abs(world_n.y) > 0.5 ? texture(curb_tex, project(small_tile_m)).rgb : texture(concrete_tex, project(tile_m)).rgb) * shade;
	} else if (id == 5) {
		c = vec3(0.1);
		EMISSION = lamp_glow * 3.0 * practical_glow * step(world_n.y, -0.5); // the bulb faces down
	} else if (id == 4) {
		// Yards and gravel keep their colour and take grain from the concrete.
		vec3 d = texture(curb_tex, project(small_tile_m)).rgb;
		c = COLOR.rgb * (0.7 + 0.6 * dot(d, vec3(0.333)));
	} else if (id >= 10 && id <= 14) {
		if (world_n.y > 0.5) {
			c = texture(roof_tex, project(small_tile_m)).rgb * shade;
		} else {
			c = wall_tex(id, vec2(UV.x, -UV.y) / tile_m) * shade;
			vec3 glow;
			vec4 o = opening(UV, UV2, glow);
			EMISSION = glow;
			c = mix(c, o.rgb, o.a);
			// Ragged edges: the gradient's height wobbles along the wall so it never reads as a ruled band.
			float wob = 0.75 + 0.25 * sin(UV.x * 2.3 + sin(UV.x * 0.7) * 2.0);
			float g = base_grime * (1.0 - smoothstep(0.0, base_grime_h * wob, UV.y - floor_base_m))
				+ eave_grime * smoothstep(UV2.y - eave_grime_h * wob, UV2.y, UV.y);
			g += drip(UV, UV2) * (1.0 - o.a);
			c *= 1.0 - g * grime_tint;
		}
	} else {
		c = COLOR.rgb; // water, rails and anything not tagged: plain colour
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
