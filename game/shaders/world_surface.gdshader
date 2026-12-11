// The whitebox city's one material (Phase 3A, world mapping). Every vertex carries its surface type
// in COLOR.a (WorldMeshBuilder.SURF_*) and a shade in COLOR.rgb; textures are projected at a fixed
// size in metres, so nothing in the city needs its own UVs. Building walls also get windows and a
// door now and then, laid out per wall from UV (metres along and up the face) and UV2 (the face's
// size), at the tuning's floor heights. Real facades replace this in Phase 3B.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx; // specular only when wet (SPECULAR 0 when dry)

uniform sampler2D asphalt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D sidewalk_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D sidewalk_tex_1 : source_color, filter_nearest_mipmap, repeat_enable; // 1m slabs
uniform sampler2D sidewalk_tex_2 : source_color, filter_nearest_mipmap, repeat_enable; // older patched
uniform sampler2D curb_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D curb_tex_1 : source_color, filter_nearest_mipmap, repeat_enable; // granite
uniform sampler2D curb_side_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D curb_side_tex_1 : source_color, filter_nearest_mipmap, repeat_enable; // painted no-parking run
uniform sampler2D gutter_tex_1 : source_color, filter_nearest_mipmap, repeat_enable; // older dark pan
uniform sampler2D gutter_tex_2 : source_color, filter_nearest_mipmap, repeat_enable; // cobble channel
uniform sampler2D yard_dirt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D yard_grass_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D yard_pad_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D rust_tex : source_color, filter_nearest_mipmap, repeat_enable; // fire escapes and their ladders
uniform sampler2D concrete_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D roof_tex : source_color, filter_nearest_mipmap, repeat_enable;
// Wall materials (WorldBuildTuning.wall_layers): a wall's vertex colour packs its parts' layers,
// g = body * 16 + base, b = top * 16 + flags (1: ground floor boarded over).
uniform sampler2DArray wall_layers : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D roof_tex_1 : source_color, filter_nearest_mipmap, repeat_enable; // tar and gravel
uniform sampler2D roof_tex_2 : source_color, filter_nearest_mipmap, repeat_enable; // patched tar
uniform float top_band_m = 0.7;  // cornice or parapet band at the top of a dressed front
uniform float belt_m = 0.18;     // belt course between the ground floor and the floors above
uniform float bricked_window_share = 0.05; // windows bricked up years ago, in newer brick
uniform sampler2D window_tex : source_color, filter_nearest_mipmap;
uniform sampler2D door_tex : source_color, filter_nearest_mipmap;

uniform float tile_m = 4.0;          // a 256 px texture at 64 px per metre (10_art_direction.md)
uniform float small_tile_m = 2.0;    // the 128 px ones: curb and roof
uniform vec2 sidewalk_tile_m = vec2(8.0, 4.0); // along the street, out from the curb: 256x128 px at 32 px per metre
uniform float curb_side_shade = 0.85; // the face takes road spray: a touch darker than the top, but it must still read as a step
uniform float curb_foot_m = 0.055;   // the gutter's top at the curb, where the face's texture starts (build_world sets it)
uniform float gutter_tile_m = 4.0;   // the 128 px concrete over 4 m: chunky like the walk, a joint every 2 m
uniform float gutter_flow_dark = 0.55; // the flow line against the curb: wet, silted, darkest
uniform float gutter_flow_w = 0.25;  // how far that darkening reaches out from the curb
uniform float gutter_w_m = 0.45;     // build_world sets it from the tuning
uniform float asphalt_lap_m = 0.08;  // how far the road's ragged edge laps onto the gutter
uniform float drain_spacing_m = 45.0;
uniform float drain_first_m = 9.0;
uniform float drain_open_m = 1.5;    // the opening in the curb face
uniform float drain_grate_m = 0.9;   // the grate in the gutter in front of it
// Running water in the gutters (10_art_direction.md, Weather): glossy like the puddles; these tint the pours.
uniform float flow_speed_mps = 0.9;
uniform vec3 water_light : source_color = vec3(0.42, 0.47, 0.5);
uniform vec3 drain_iron = vec3(0.075, 0.06, 0.05); // rusted cast iron, dark even in sun
uniform float curb_side_tile_m = 4.0;
uniform float curb_paint_run_m = 8.0; // a painted no-parking run's length
uniform float curb_paint_share = 0.07; // the share of runs that are painted
uniform float curb_top_w = 0.15;     // the curb's own top strip, before the joint to the slabs
uniform float curb_top_light = 1.08; // polished by feet and tyres, a touch lighter than the walk
uniform float curb_arris_m = 0.04;   // the rounded road-side edge
uniform float curb_arris_tilt = 1.6; // 256 px along at 64 px per metre, joints every 2 m like the slabs
uniform float corner_joint_m = 0.025; // half the groove of the diagonal joint where two sidewalks meet
uniform float corner_bevel_m = 0.04;  // the rounded slab edge either side of it
uniform float corner_bevel_tilt = 1.2; // how steeply that edge falls into the groove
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
global uniform float wetness;     // 0 dry to 1 soaked; streets dry for a couple of hours after rain (Rain)
global uniform float rain_amount; // 0 to 1 while it rains: rings in the puddles
uniform float lit_window_share = 0.35;
uniform float lit_by_hour[24];             // share of those lit at each hour (WorldBuildTuning)
global uniform float clock_hour;           // 0 to 24, set by DayNight
uniform float window_glow = 2.2;      // over 1, so the grade's glow catches lit windows
uniform vec3 lamp_glow = vec3(1.0, 0.54, 0.14) ; // sodium, as the streetlight colour
uniform float drip_len_m = 1.1;      // streaks under each sill (10_art_direction.md, Grime decal kit: drips)
uniform float drip_dark = 0.32;
uniform vec3 grime_tint = vec3(0.92, 0.96, 1.0); // darkens blue most, so grime reads warm

varying vec3 world_pos;
varying vec3 world_n;
varying vec4 walk_other; // the crossing street's frame on sidewalk tops (WalkFrames), else zero
varying float walk_other_far; // walk_other's far endpoint, along its own direction (see other_in_reach)

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	walk_other = CUSTOM0;
	walk_other_far = CUSTOM1.x;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// A stable 0..count-1 pick from a per-piece seed (a street's frame offset, or a lot's tag
// colour): same seed always gives the same variant, so one street or lot keeps one look and
// its neighbours, salted differently, can differ even from the same seed.
int pick_variant(vec2 seed, float salt, int count) {
	return int(floor(hash(seed + vec2(salt, salt * 1.7)) * float(count)));
}

float vnoise1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 0.0)), hash(vec2(i + 1.0, 0.0)), f * f * (3.0 - 2.0 * f));
}

// Metres from the nearest storm drain's centre, along the street: one every drain_spacing_m on each
// street piece, the first drain_first_m from its start so most sit just past a corner.
float drain_d(float along) {
	return along - (floor((along - drain_first_m) / drain_spacing_m + 0.5) * drain_spacing_m + drain_first_m);
}

// walk_other's own curb line is infinite, but the street piece it came from is not: past its far
// end (plus a little slack for the corner's own rounding) "nearer" would just be measuring to that
// line's extension, not to a real curb, which read as long straight seams cutting across a sidewalk
// far from any actual corner (near a T junction or a short piece, the crossing street's line can
// swing back "nearer" long after its segment ended). margin_m keeps the real corner rounding intact.
const float OTHER_REACH_MARGIN_M = 2.0;
bool other_in_reach(vec2 p) {
	float along = dot(p, walk_other.xy);
	float lo = min(walk_other.z, walk_other_far) - OTHER_REACH_MARGIN_M;
	float hi = max(walk_other.z, walk_other_far) + OTHER_REACH_MARGIN_M;
	return along >= lo && along <= hi;
}

// World-space box projection: tops take x and z, sides run along their own face.
// Sidewalk tops carry their street's frame (WalkFrames): slabs run along the street from the curb.
// Near a corner or a bend they also carry the other street piece's; each pixel follows the nearer
// curb, and where the two are equally near a joint runs along the bisector, as on a real corner.
// seam_dir: the direction across the joint toward it, in world xz (zero away from corners).
// Of a triangle's two street frames, the one whose curb line is nearer this pixel: gutter and
// curb face pick it like the walk does, so variants switch along a corner's bisector only.
void nearer_frame(vec2 dir, vec2 off, out vec2 d_out, out vec2 o_out) {
	d_out = dir;
	o_out = off;
	vec2 p = world_pos.xz;
	if (dot(walk_other.xy, walk_other.xy) > 0.5 && other_in_reach(p)) {
		float a = abs(dot(p, vec2(-dir.y, dir.x)) - off.y);
		float b = abs(dot(p, vec2(-walk_other.y, walk_other.x)) - walk_other.w);
		if (b < a) { d_out = walk_other.xy; o_out = walk_other.zw; }
	}
}

// key: the chosen street's offsets, so a pixel's texture variant follows the street it is laid
// along, not whichever street was nearest its triangle's centre (that flipped per triangle at
// corners, a sawtooth of two textures).
vec3 walk_uv(vec2 dir, vec2 off, out vec2 seam_dir, out vec2 walk_n, out vec2 key) {
	vec2 p = world_pos.xz;
	vec2 uv = vec2(dot(p, dir) - off.x, dot(p, vec2(-dir.y, dir.x)) - off.y);
	float seam = 1e6;
	seam_dir = vec2(0.0);
	walk_n = vec2(-dir.y, dir.x);
	key = off;
	if (dot(walk_other.xy, walk_other.xy) > 0.5 && other_in_reach(p)) {
		vec2 d2 = walk_other.xy;
		vec2 n1 = vec2(-dir.y, dir.x);
		vec2 n2 = vec2(-d2.y, d2.x);
		vec2 uv2 = vec2(dot(p, d2) - walk_other.z, dot(p, n2) - walk_other.w);
		// distance to the bisector, so the joint keeps its width at a slight bend as at a corner
		float k = max(length(n1 - n2), 0.001);
		float s = uv.y - uv2.y;
		seam = abs(s) / k;
		seam_dir = -sign(s) * (n1 - n2) / k;
		if (uv2.y < uv.y) { uv = uv2; walk_n = n2; key = walk_other.zw; }
	}
	return vec3(uv / sidewalk_tile_m, seam);
}

vec2 project(float size) {
	if (abs(world_n.y) > 0.5) {
		return world_pos.xz / size;
	}
	vec2 t = normalize(vec2(-world_n.z, world_n.x));
	return vec2(dot(world_pos.xz, t), -world_pos.y) / size;
}

vec3 sidewalk_sample(int v, vec2 uv) {
	if (v == 1) return texture(sidewalk_tex_1, uv).rgb;
	if (v == 2) return texture(sidewalk_tex_2, uv).rgb;
	return texture(sidewalk_tex, uv).rgb;
}

vec3 curb_top_sample(int v, vec2 uv) {
	return v == 1 ? texture(curb_tex_1, uv).rgb : texture(curb_tex, uv).rgb;
}

vec3 curb_side_sample(int v, vec2 uv) {
	return v == 1 ? texture(curb_side_tex_1, uv).rgb : texture(curb_side_tex, uv).rgb;
}

vec3 gutter_sample(int v, vec2 uv) {
	if (v == 1) return texture(gutter_tex_1, uv).rgb;
	if (v == 2) return texture(gutter_tex_2, uv).rgb;
	return texture(curb_tex, uv).rgb;
}

vec3 yard_sample(int v, vec2 uv) {
	if (v == 1) return texture(yard_grass_tex, uv).rgb;
	if (v == 2) return texture(yard_pad_tex, uv).rgb;
	return texture(yard_dirt_tex, uv).rgb;
}

vec3 wall_layer(int layer, vec2 uv) {
	return texture(wall_layers, vec3(uv, float(layer))).rgb;
}

// Which part of a front this point is: its base band, belt course, body or top band.
int wall_part_layer(vec2 face, vec2 size, int body, int base, int top) {
	float ground_top = floor_base_m + ground_floor_h;
	bool tall = size.y > ground_top + top_band_m + 1.0;
	if (tall && face.y > size.y - top_band_m) return top;
	if (face.y < ground_top) return base;
	if (base != body && face.y < ground_top + belt_m) return top;
	return body;
}

// A window or door on this wall at (u, y) metres, or alpha 0 where there's plain wall.
vec4 opening(vec2 face, vec2 size, bool boarded, out vec3 glow, out float bricked) {
	glow = vec3(0.0);
	bricked = 0.0;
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
	if (floor_i == 0.0 && boarded) return vec4(0.0); // plywood over the whole ground floor
	if (floor_i == 0.0 && seed < door_chance) {
		if (abs(bx) < door_w * 0.5 && ly < door_h) {
			return vec4(texture(door_tex, vec2(bx / door_w + 0.5, 1.0 - ly / door_h)).rgb, 1.0);
		}
		return vec4(0.0);
	}
	if (abs(bx) < window_w * 0.5 && ly > sill_m && ly < sill_m + window_h) {
		if (floor_i > 0.0 && hash(vec2(bay * 5.3 + floor_i * 1.7, seed * 37.0)) < bricked_window_share) {
			bricked = 1.0;
			return vec4(0.0);
		}
		vec3 w = texture(window_tex, vec2(bx / window_w + 0.5, 1.0 - (ly - sill_m) / window_h)).rgb;
		// Some rooms are lit at night, more in the evening, fewer after midnight: each window has its
		// own place in the order, so they come on and go out one by one. Mostly warm bulbs, some dim,
		// and the last ones up are TVs' blue.
		float lit = hash(vec2(bay * 3.7 + floor_i, seed * 91.0));
		int h0 = int(floor(clock_hour)) % 24;
		float occ = mix(lit_by_hour[h0], lit_by_hour[(h0 + 1) % 24], fract(clock_hour));
		if (lit < lit_window_share * occ) {
			float kind = 1.0 - lit / lit_window_share;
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
	float shade = COLOR.r * 2.0; // textured surfaces carry a grey shade around 0.5 (walls pack parts in g and b)
	vec3 c;
	float flow = wetness * mix(0.3, 1.0, rain_amount); // how much runs in the gutters: rain now, then a trickle as it dries
	float water = 0.0; // 1 where running water covers the surface (glossy, see the wet pass)
	if (id == 1) {
		c = texture(asphalt_tex, project(tile_m)).rgb * shade;
	} else if (id == 2) {
		if (abs(world_n.y) > 0.5) {
			vec2 sd;
			vec2 wn;
			vec2 key;
			vec3 w = walk_uv(UV, UV2, sd, wn, key);
			float out_m = w.y * sidewalk_tile_m.y; // metres in from the curb's road edge
			int walk_v = pick_variant(key, 0.0, 3);
			int curb_v = pick_variant(key, 5.3, 2);
			c = sidewalk_sample(walk_v, w.xy);
			// The curb is its own piece: a strip of smoother, sun-polished concrete along the road
			// edge, a joint between it and the slabs, and a rounded arris falling to the road.
			if (out_m < curb_top_w + 0.02) {
				vec2 a = vec2(w.x * sidewalk_tile_m.x, out_m);
				c = out_m < curb_top_w ? curb_top_sample(curb_v, a / gutter_tile_m) * curb_top_light : c * 0.25;
				if (out_m < curb_arris_m) {
					float t = out_m / curb_arris_m;
					vec3 n = normalize(vec3(-wn.x, 0.0, -wn.y) * curb_arris_tilt * (1.0 - t * t) + vec3(0.0, 1.0, 0.0));
					NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
				}
			}
			// A tooled joint: a dark groove with rounded slab edges falling into it, so one lip
			// catches the sun and the other sits in shade, and grime that settles beside it.
			if (w.z < corner_joint_m + corner_bevel_m) {
				float t = clamp((w.z - corner_joint_m) / corner_bevel_m, 0.0, 1.0);
				vec3 n = normalize(vec3(sd.x, 0.0, sd.y) * corner_bevel_tilt * (1.0 - t) + vec3(0.0, 1.0, 0.0));
				NORMAL = w.z < corner_joint_m ? NORMAL : normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
				c *= w.z < corner_joint_m ? 0.22 : 0.85 + 0.15 * t;
			}
		} else {
			// The curb face: along the street as the slabs above it, its full height once (top row at the edge).
			vec2 fd;
			vec2 fo;
			nearer_frame(UV, UV2, fd, fo);
			float along = dot(world_pos.xz, fd) - fo.x;
			float up = clamp((world_pos.y - curb_foot_m) / (floor_base_m - curb_foot_m), 0.001, 0.999);
			// No-parking paint comes in short runs (by hydrants, at corners), never a whole street: the
			// frame's offset is the centre line since the one-width curb trace, shared by both curbs.
			int side_v = hash(vec2(floor(along / curb_paint_run_m), fo.x + fo.y * 3.1 + sign(dot(world_n.xz, vec2(-fd.y, fd.x))))) < curb_paint_share ? 1 : 0;
			c = curb_side_sample(side_v, vec2(along / curb_side_tile_m, 1.0 - up)) * curb_side_shade;
			// A storm drain: a long black throat in the face, a steel lip over it.
			if (abs(drain_d(along)) < drain_open_m * 0.5) {
				c = up < 0.55 ? vec3(0.02) : (up < 0.75 ? drain_iron * (0.8 + 0.4 * hash(vec2(floor(along * 8.0), 3.0))) : c);
				// Water spilling over the throat's sill: short bright streaks falling in, in steps.
				if (up < 0.3 && flow > 0.0) {
					float fall = fract(up * 3.0 + TIME * 2.6 + hash(vec2(floor(along * 24.0), 5.0)));
					c = mix(c, water_light * 0.7, step(0.72, fall) * flow);
				}
			}
		}
		c *= paving_shade * shade;
	} else if (id == 6) {
		// The gutter pan, laid along the street like the walk; out from the curb is negative here.
		vec2 fd;
		vec2 fo;
		nearer_frame(UV, UV2, fd, fo);
		vec2 g = vec2(dot(world_pos.xz, fd) - fo.x, dot(world_pos.xz, vec2(-fd.y, fd.x)) - fo.y);
		// Metres out from the curb, from the pan's vertex colour (CurbMesher): the street frame's
		// offset is the centre line since the one-width curb trace, which had stopped drains drawing.
		float out_m = COLOR.g * gutter_w_m;
		int gutter_v = pick_variant(fo, 13.7, 3);
		c = gutter_sample(gutter_v, g / gutter_tile_m);
		c *= mix(gutter_flow_dark, 1.0, smoothstep(0.0, gutter_flow_w, out_m) * (0.8 + 0.2 * c.g * 2.0));
		c *= paving_shade * (abs(world_n.y) > 0.5 ? 0.92 : 0.75); // the lip's face sits in its own shade
		float dd = abs(drain_d(g.x));
		// The road was laid after the gutter and laps onto it in a ragged edge.
		float lap = asphalt_lap_m * (0.25 + 0.75 * vnoise1(g.x * 2.7) * vnoise1(g.x * 9.0 + 4.0));
		if (out_m > gutter_w_m - lap && dd > drain_open_m * 0.5 + 0.3) {
			c = texture(asphalt_tex, project(tile_m)).rgb;
		}
		// The grate: iron bars across the flow over black, in a pan sunk toward the curb opening.
		if (dd < drain_grate_m * 0.5 && out_m > 0.04 && out_m < gutter_w_m - 0.06) {
			// a solid frame, then bars across the flow with black between
			bool frame = dd > drain_grate_m * 0.5 - 0.05 || out_m < 0.08 || out_m > gutter_w_m - 0.1;
			bool bar = fract(g.x / 0.065) < 0.45;
			c = frame || bar ? drain_iron * (0.8 + 0.4 * hash(vec2(floor(g.x / 0.065), 1.0))) : vec3(0.008);
			if (!frame && !bar && flow > 0.0) {
				// Water pouring between the bars toward the curb opening.
				float pour = fract(out_m * 4.0 + TIME * 2.2 + hash(vec2(floor(g.x / 0.065), 2.0)));
				c = mix(c, water_light * 0.55, step(0.7, pour) * flow);
			}
		} else {
			if (dd < drain_open_m * 0.5 + 0.3) {
				c *= 0.8; // silt and leaves washed toward the inlet
			}
			// Running water: a sheet hugging the curb, sliding toward the nearest drain, wider the harder
			// it rains. Drawn like the road's puddles (darkened surface, near-mirror gloss) so it
			// matches them, with ripples flowing along it and a wandering edge.
			float run = dd + TIME * flow_speed_mps;
			float edge = gutter_w_m * mix(0.3, 0.85, flow) * (0.85 + 0.3 * vnoise1(run * 1.3 + fo.x));
			float cover = flow > 0.0 ? 1.0 - smoothstep(edge - 0.03, edge, out_m) : 0.0;
			if (cover > 0.0) {
				c = mix(c, c * 0.8, cover); // the wet pass darkens it as well: the gloss carries it
				vec2 rp = vec2(run * 5.0, out_m * 12.0);
				float h0 = vnoise2(rp);
				vec2 grad = vec2(vnoise2(rp + vec2(0.15, 0.0)) - h0, vnoise2(rp + vec2(0.0, 0.15)) - h0) / 0.15;
				vec3 side = vec3(-fd.y, 0.0, fd.x);
				vec3 n = normalize(vec3(0.0, 1.0, 0.0) + (vec3(fd.x, 0.0, fd.y) * grad.x + side * grad.y) * 0.12 * cover);
				NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
				water = cover;
			}
		}
		c *= shade;
	} else if (id == 3) {
		c = paving_shade * (abs(world_n.y) > 0.5 ? texture(curb_tex, project(small_tile_m)).rgb : texture(concrete_tex, project(tile_m)).rgb) * shade;
	} else if (id == 8) {
		c = COLOR.rgb * (0.7 + 0.6 * dot(texture(curb_tex, project(small_tile_m)).rgb, vec3(0.333)));
	} else if (id == 7) {
		c = texture(rust_tex, project(small_tile_m)).rgb * shade;
	} else if (id == 5) {
		c = vec3(0.1);
		EMISSION = lamp_glow * 3.0 * practical_glow * step(world_n.y, -0.5); // the bulb faces down
	} else if (id == 4) {
		// Yards and empty lots: a real ground texture per lot (packed dirt, dead grass, an old
		// concrete pad), picked by a stable hash of the lot's own tag colour so one lot keeps one
		// look. The tag colour still tints it, so lots stay distinct even on the same texture.
		// Only ground: the route kit's whitebox boxes (fences, pallets, AC units) share this id, and
		// their sides keep their own colour with the concrete's grain, as before the yard textures.
		if (world_n.y > 0.5 && world_pos.y < 0.4) { // yards sit at the curb height, box tops higher
			int yard_v = pick_variant(COLOR.rg, 3.0, 3);
			vec3 d = yard_sample(yard_v, project(small_tile_m));
			c = d * (0.55 + 0.6 * dot(COLOR.rgb, vec3(0.333)));
		} else {
			vec3 d = texture(curb_tex, project(small_tile_m)).rgb;
			c = COLOR.rgb * (0.7 + 0.6 * dot(d, vec3(0.333)));
		}
	} else if (id >= 10 && id <= 14) {
		int gp = int(round(COLOR.g * 255.0));
		int bp = int(round(COLOR.b * 255.0));
		int body = gp / 16;
		int base = gp % 16;
		int top = bp / 16;
		bool boarded = (bp % 2) == 1;
		if (world_n.y > 0.5) {
			int rv = int(hash(vec2(float(gp), float(bp)) + floor(world_pos.xz / 40.0)) * 3.0);
			vec2 ruv = project(small_tile_m);
			c = (rv == 0 ? texture(roof_tex, ruv).rgb : (rv == 1 ? texture(roof_tex_1, ruv).rgb : texture(roof_tex_2, ruv).rgb)) * shade;
		} else {
			vec2 wuv = vec2(UV.x, -UV.y) / tile_m;
			c = wall_layer(wall_part_layer(UV, UV2, body, base, top), wuv) * shade;
			vec3 glow;
			float bricked;
			vec4 o = opening(UV, UV2, boarded, glow, bricked);
			// A bricked-up window: newer infill, a shade off from the wall around it.
			c *= 1.0 - bricked * 0.22;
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
	// Wet (10_art_direction.md, Weather): surfaces darken, the ground and roofs go glossy so lamps,
	// windows and neon smear across them, puddles hold in low spots and gutters, rain rings them.
	float rough = 1.0;
	float spec = 0.0;
	if (wetness > 0.0) {
		bool ground = world_n.y > 0.5 && (id == 1 || id == 2 || id == 3 || id == 6 || id == 8 || (id == 4 && world_pos.y < 0.4));
		bool roof = id >= 10 && id <= 14 && world_n.y > 0.5;
		bool wall = id >= 10 && id <= 14 && world_n.y <= 0.5;
		float soak = ground ? 1.0 : (roof ? 0.9 : 0.6);
		c *= mix(1.0, 0.62, wetness * soak);
		bool dirt = id == 4; // bare yards soak it up: dark, never a mirror
		rough = mix(1.0, dirt ? 0.8 : ((ground || roof) ? 0.3 : 0.6), wetness);
		spec = (dirt ? 0.15 : 0.5) * wetness;
		if (id == 1) {
			// Asphalt holds water: darker, and its sheen comes in patches (worn lanes, low spots),
			// so reflections break up the way they do on a real wet road. Roughness keeps clear of
			// 0.115 to 0.145, the post's skin tag.
			c *= mix(1.0, 0.85, wetness);
			float sheen = vnoise2(world_pos.xz * 0.22) * 0.6 + vnoise2(world_pos.xz * 1.1) * 0.4;
			rough = mix(1.0, mix(0.16, 0.4, sheen), wetness);
			spec = 0.6 * wetness;
		}
		if (water > 0.0) {
			rough = mix(rough, 0.03, water);
			spec = mix(spec, 0.6, water);
		}
		if (ground) {
			// Puddles a metre or two across, in hollows (more in the gutter, fewer on bare yards).
			float n = vnoise2(world_pos.xz * 0.55) * 0.6 + vnoise2(world_pos.xz * 2.1) * 0.4;
			float bias = id == 6 ? 0.2 : (id == 4 ? -0.12 : (id == 1 ? 0.06 : 0.0));
			float pud = smoothstep(0.66, 0.7, n + bias) * smoothstep(0.35, 1.0, wetness);
			c = mix(c, c * 0.6, pud);
			rough = mix(rough, 0.03, pud);
			if (rain_amount > 0.0) {
				// Drops hitting the road: single texels that catch the light for a frame or two.
				float hit = hash(floor(world_pos.xz * 16.0) + floor(TIME * 10.0) * 7.3);
				if (hit > 1.0 - 0.03 * rain_amount) {
					rough = 0.04;
					spec = 0.8;
				}
				vec2 rp = world_pos.xz * 2.5;
				vec2 cell = floor(rp);
				vec2 f = rp - cell - 0.5 - (vec2(hash(cell + 1.3), hash(cell + 7.1)) - 0.5) * 0.5;
				float h = hash(cell);
				float tt = fract(TIME * 0.9 + h);
				float d = length(f);
				float ring = (1.0 - smoothstep(0.0, 0.035, abs(d - tt * 0.45))) * (1.0 - tt) * step(h, rain_amount) * pud;
				vec2 dir = f / max(d, 0.0001);
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dir.x * ring * 0.5, 0.0, dir.y * ring * 0.5, 0.0)).xyz);
			}
		}
		if (wall) {
			// Run-off: darker streaks where water sheets down from sills and the cornice.
			float st = smoothstep(0.55, 0.85, vnoise2(vec2(UV.x * 2.5, UV.y * 0.15)));
			c *= 1.0 - 0.18 * wetness * st;
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
