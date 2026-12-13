class_name WorldBuildTuning
extends Resource
## Numbers the Phase 3 world builder (tools/build_world.gd) uses to turn design/map/ into chunks.
## Instance: data/tuning/world_build.tres. 11_technical_architecture.md, World streaming.

@export var chunk_size_m: float = 60.0
@export var ground_floor_h: float = 3.5
@export var upper_floor_h: float = 3.2
@export var curb_h: float = 0.15
@export var gutter_w_m: float = 0.45 ## concrete gutter pan between the asphalt and the curb face
@export var gutter_lip_m: float = 0.015 ## its outer edge stands this far proud of the asphalt
@export var gutter_flow_m: float = 0.005 ## and it falls to this far above the asphalt at the curb
@export var water_level_m: float = -1.0
@export var quay_height_m: float = 1.0 ## wall face from water up to road level
@export var container_shed_h: float = 8.0 ## tall single-storey sheds, Container Port only

## District name (as in lots_v2.json "districts") -> Vector2i(min_floors, max_floors) default,
## used when a lot has no matching place row in places_v2.csv.
@export var default_floor_ranges: Dictionary = {
	"MERCER FLATS": Vector2i(2, 3),
	"THE DOCKS: OLD HARBOR": Vector2i(2, 4),
	"THE DOCKS: CONTAINER PORT": Vector2i(1, 2),
}

## District name -> {paper, key, spot, fluoro} Color, from 10_art_direction.md "District palettes".
## The Docks (Old Harbor and Container Port share one print) has no hex in the bible; picked to
## match its written description: cool gray-white / deep teal / rust orange / safety yellow.
@export var district_palettes: Dictionary = {
	"MERCER FLATS": {
		"paper": Color("#d6cbb2"), "key": Color("#161a2c"),
		"spot": Color("#8f3424"), "fluoro": Color("#ff2fa0"),
	},
	"THE DOCKS: OLD HARBOR": {
		"paper": Color("#e8e8e4"), "key": Color("#1a4a4a"),
		"spot": Color("#b5562a"), "fluoro": Color("#e8c419"),
	},
	"THE DOCKS: CONTAINER PORT": {
		"paper": Color("#e8e8e4"), "key": Color("#1a4a4a"),
		"spot": Color("#b5562a"), "fluoro": Color("#e8c419"),
	},
}

@export var asphalt_color: Color = Color("#3a3a3a")
@export var concrete_color: Color = Color("#8c8c84")
@export var gravel_color: Color = Color("#7a7262")
@export var yard_color: Color = Color("#6b6747") ## block interiors behind the building line: worn grass and dirt
@export var water_color: Color = Color("#4a7a8c")

## Per-building color jitter (HSV value delta) applied with a seeded RNG keyed on the lot id,
## so the same lot always gets the same shade (11_technical_architecture.md determinism rule).
## place name -> hand-built scene placed on that place's lot instead of the builder's mass
## (Phase 3 hero interiors). Keyed by place so a place moving lots in design/map moves its scene.
## street_z: which local Z edge faces the street (-1: the z 0 edge, 1: the far +Z edge);
## back_m: how far the scene reaches behind its origin (the motel's back fence sits at z -2).
## depth_m (with street_z 1): back fence to street edge, so the scene sits on the street with
## its yards behind it. back_faces: a place the back turns toward (the motel cut runs that way).
## driveway: {x, width_m}: a curb cut from the street into the scene's lot at local x.
## nav_walls: bake the scene's own walls into the street navmesh; without it the lot is one
## solid footprint (stacked floors confuse the navmesh merge until interiors get their own).
@export var hero_scenes: Dictionary = {
	"Harborview Motor Inn": {"scene": "res://scenes/interiors/harborview_motor_inn.tscn", "street_z": 1, "back_m": 2.0,
		"depth_m": 29.5, "back_faces": "Mercer Park", "nav_walls": true,
		"driveway": {"x": 11.0, "width_m": 6.0}},
	"The Carver Arms": {"scene": "res://scenes/interiors/carver_arms.tscn", "street_z": -1, "back_m": 0.0},
}
## Tall wayfinding landmarks (developer 2026-12-12: monuments to steer by), built at run time by
## CityLandmarks from data/world/landmarks.json and never streamed out, so they stand on the skyline
## from anywhere (LightPreset.landmark_haze keeps them through the fog). Each: kind (gantry_crane,
## seaborne_site, carver_mill, carver_trust, st_brendans), then either place (its lot: centre and the lot's own
## axes; the builder skips that lot's mass) or at_px (a base-map point) with yaw_deg; face_px turns
## the front (+z) toward a base-map point instead (landmarks across the river face Mercer Flats);
## spec goes to the kit's build(). pad_m: a ground slab this much past the lot (off by default:
## across the river the slab read as a pale plate on the horizon, the bare foot reads better).
@export var landmarks: Array = [
	{"kind": "gantry_crane", "at_px": [1767.0, 803.0], "yaw_deg": 90.0, "spec": {"seed": 1, "boom": "down"}},
	{"kind": "gantry_crane", "at_px": [1767.0, 828.0], "yaw_deg": 90.0, "spec": {"seed": 2, "boom": "up"}},
	{"kind": "gantry_crane", "at_px": [1768.0, 853.0], "yaw_deg": 90.0, "spec": {"seed": 3, "boom": "down"}},
	{"kind": "seaborne_site", "place": "Seaborne casino site", "spec": {"front_m": 23.0, "tilt_deg": 5.43,
		"segments": [[-60.0, 6.5], [21.5, 60.0]]}},
	{"kind": "carver_mill", "place": "Carver Woolen Mill", "face_px": [1432.0, 406.0]},
	{"kind": "carver_trust", "place": "Carver Trust Building", "face_px": [1432.0, 406.0]},
	{"kind": "st_brendans", "place": "St. Brendan's", "spec": {"yard": true}, "nav": "colliders",
		"yard_rect": [-11.2, -29.5, 29.0, 39.7]},
]
## Street bridges over the Rail Cut (tools/rail_bridge.gd), by where each street crosses the cut (at:
## world x, z in metres). look is a key of rail_bridge_looks.gd, number its name plate (the texts are in
## tools/texture_bake/author_bridge.py, counted from the river). Two streets that cross over the cut
## share a look. The river road at (1803, 1138) keeps its plain deck: the ramp is under 2 m deep there.
@export var rail_bridges: Array[Dictionary] = [
	{"at": Vector2(1900.6, 1099.3), "look": "stone", "number": 1},        # Old Post Road
	{"at": Vector2(1976.7, 1062.2), "look": "lattice", "number": 2},      # the crossroads by the check-cashing place
	{"at": Vector2(1974.2, 1063.9), "look": "lattice", "number": 2},
	{"at": Vector2(2071.2, 999.2), "look": "avenue", "number": 3},        # Carver Avenue
	{"at": Vector2(2063.4, 1004.4), "look": "avenue", "number": 3},
	{"at": Vector2(2170.1, 931.3), "look": "bow", "number": 4},           # Kessler Avenue
	{"at": Vector2(2195.1, 913.5), "look": "balusters", "number": 5},     # by the liquor store
	{"at": Vector2(2246.2, 877.0), "look": "plate", "number": 6},         # the approved study bridge
	{"at": Vector2(2274.8, 856.6), "look": "cage", "number": 7},          # toward Iron Pier Gym
	{"at": Vector2(2291.1, 844.9), "look": "brick", "number": 8},         # Dorsey Street
]
## Billboards (developer go 2026-12-12: about 18 along the main roads of Mercer Flats and the
## Docks). roads: named streets as a base-map point, a heading and a half length in px (the map's
## yellow main roads, design/map/port_carver_v2_base.webp), snapped to the real street lines within
## snap_m and running the same way; a rooftop board goes on a street-facing rowhouse
## front within reach_m of one, a pole board on a yard or open lot beside one. Boards keep
## spacing_m apart, poles pole_spacing_m from every board. Taller fronts win, for height.
@export var billboard_plan: Dictionary = {
	"roads": [
		{"name": "Carver Avenue", "px": [1480.0, 692.0], "heading_deg": 22.5, "half_px": 300.0},
		{"name": "Harbor Boulevard", "px": [1726.0, 657.0], "heading_deg": 82.0, "half_px": 270.0},
		{"name": "Water Street", "px": [1507.0, 297.0], "heading_deg": 28.0, "half_px": 215.0},
		{"name": "Front Street", "px": [1648.0, 520.0], "heading_deg": 80.0, "half_px": 160.0},
		{"name": "River road", "px": [1385.0, 457.0], "heading_deg": -65.7, "half_px": 200.0},
	],
	"snap_m": 30.0, "reach_m": 18.0, "roof_count": 12, "pole_count": 6, "spacing_m": 110.0, "pole_spacing_m": 60.0,
	"roof_setback_m": 3.0, "roof_foot_m": [2.5, 4.0], "pole_height_m": [8.0, 12.0], "pole_min_area_m2": 60.0,
}
## Drawn buildings in these districts are rows of houses: split into fronts this wide, each with
## its own floor count (one either side of the row's), parapet height and shade.
@export var rowhouse_districts: Array[String] = ["MERCER FLATS", "THE DOCKS: OLD HARBOR"]
## Wall materials, in texture-array layer order (baked textures under assets/textures). At most 16:
## a front's parts are packed four bits each into its vertex colour.
@export var wall_layers: Array[String] = ["brick_red", "brick_brown", "clapboard_painted", "concrete_block",
	"motel_block_painted", "brick_clinker", "brick_buff", "brick_sooty", "brick_painted", "brick_patched",
	"siding_weathered", "plywood_boarded", "cast_stone", "stucco_rough", "block_painted", "corrugated_metal"]
## How a front is put together, per district: body (the floors above), base (the ground-floor band),
## top (cornice or parapet band), side (ends and back, the cheap brick real rows hide from the street),
## w (pick weight). boarded: the ground floor is boarded over, no windows or doors show on it.
## Whitebox stand-ins until Phase 3B's facade modules, which reuse the same materials.
@export var district_wall_recipes: Dictionary = {
	"MERCER FLATS": [
		{"body": "brick_red", "base": "cast_stone", "top": "cast_stone", "side": "brick_sooty", "w": 3},
		{"body": "brick_patched", "base": "brick_painted", "top": "brick_clinker", "side": "brick_sooty", "w": 2},
		{"body": "brick_brown", "base": "stucco_rough", "top": "cast_stone", "side": "concrete_block", "w": 2},
		{"body": "brick_sooty", "base": "block_painted", "top": "brick_clinker", "side": "brick_sooty", "w": 2},
		{"body": "clapboard_painted", "base": "clapboard_painted", "top": "siding_weathered", "side": "siding_weathered", "w": 1},
		{"body": "brick_painted", "base": "brick_clinker", "top": "brick_clinker", "side": "brick_red", "w": 1},
		{"body": "brick_sooty", "base": "plywood_boarded", "top": "brick_clinker", "side": "brick_sooty", "w": 1, "boarded": true},
	],
	"THE DOCKS: OLD HARBOR": [
		{"body": "brick_buff", "base": "cast_stone", "top": "cast_stone", "side": "brick_brown", "w": 3},
		{"body": "brick_brown", "base": "cast_stone", "top": "brick_clinker", "side": "brick_brown", "w": 2},
		{"body": "brick_red", "base": "brick_clinker", "top": "brick_buff", "side": "brick_sooty", "w": 1},
		{"body": "stucco_rough", "base": "stucco_rough", "top": "cast_stone", "side": "concrete_block", "w": 1},
		{"body": "brick_sooty", "base": "plywood_boarded", "top": "cast_stone", "side": "brick_brown", "w": 1, "boarded": true},
	],
	"THE DOCKS: CONTAINER PORT": [
		{"body": "corrugated_metal", "base": "concrete_block", "top": "corrugated_metal", "side": "corrugated_metal", "w": 3},
		{"body": "concrete_block", "base": "concrete_block", "top": "concrete_block", "side": "concrete_block", "w": 2},
		{"body": "block_painted", "base": "concrete_block", "top": "concrete_block", "side": "concrete_block", "w": 1},
		{"body": "stucco_rough", "base": "concrete_block", "top": "cast_stone", "side": "concrete_block", "w": 1},
	],
}
@export var rowhouse_width_m: float = 7.0
## Kit houses (HouseAssembler: facade, body, see-through glass, walk-up interiors) replace the boxes
## on anonymous rowhouse-district lots at least this deep; shallower lots keep the box until a
## shallow house type exists (docs/plans/rowhouse_placement.md, approved 2026-12-11).
@export var kit_houses: bool = true
@export var kit_min_depth_m: float = 9.5
@export var kit_near_m: float = 60.0 ## a kit house draws inside this; past it, its old box does
@export var kit_fade_m: float = 6.0 ## crossfade between the two
@export var rowhouse_parapet_jitter_m: float = 0.6
@export var rowhouse_color_jitter: float = 0.06
@export var building_color_jitter: float = 0.12

@export_group("Road markings")
@export var lane_yellow: Color = Color("#b8963a") ## worn paint, kept under the saturation the textures allow
@export var lane_white: Color = Color("#c9c6bc")
@export var mark_w_m: float = 0.15 ## real paint is 10 to 15 cm; 10 breaks up at half render scale
@export var centre_gap_m: float = 0.1 ## between the two yellow lines
@export var mark_min_half_m: float = 2.5 ## narrower roads are one lane and get no centre line
@export var multi_lane_half_m: float = 5.5 ## wider roads get white lane dashes
@export var lane_dash_m: float = 3.0 ## 10 ft dash, 30 ft gap
@export var lane_gap_m: float = 9.0
@export var stop_bar_w_m: float = 0.45
@export var crosswalk_len_m: float = 3.0
@export var crosswalk_stripe_m: float = 0.45
@export var crosswalk_pitch_m: float = 1.0

@export_group("Grime decals")
@export var decal_seed: int = 3301
@export var sidewalk_m: float = 3.5 ## curb to building line, as streets_v2.py lays it
@export var oil_step_m: Vector2 = Vector2(3.0, 9.0) ## min and max gap between oil drips in a lane
## min and max gap between sidewalk stains or litter pieces; tightened from 4-11 m, then 3-9 m, for HOOD-style
## street clutter (developer call, 2026-12-08; see 10_art_direction.md Grime decal kit).
@export var walk_step_m: Vector2 = Vector2(1.5, 4.5)
@export var litter_share: float = 0.6 ## of the sidewalk pieces, how many are litter (the rest are stains)
@export var gutter_step_m: Vector2 = Vector2(2.0, 6.0) ## min and max gap between litter in the gutter
@export var litter_pile_share: float = 0.25 ## how often two or three pieces land together
@export var oil_size_m: Vector2 = Vector2(0.9, 1.8) ## across, along
@export var stain_size_m: Vector2 = Vector2(1.8, 1.8)
@export var litter_size_m: Vector2 = Vector2(1.5, 1.5) ## the atlas cell; a piece fills about a third of it
## Relative pick weight per litter kind (GrimeDecals.KIND_INFO has the full list and where each lands).
@export var litter_kind_weights: Dictionary = {
	"wrapper": 1.0, "flyer": 0.8, "newspaper": 0.6, "cardboard": 0.5, "cup": 0.9, "butts": 1.1,
}
@export var corner_zone_m: float = 4.0 ## within this of a junction counts as "near the corner"
@export var litter_corner_boost: float = 2.5 ## cup/butts weight multiplier in the corner zone

@export_group("Graffiti")
@export var graffiti_seed: int = 2003
@export var graffiti_fresh_share: float = 0.25 ## the rest are aged at random, up to faded and flaking
@export var bay_m: float = 3.2 ## one window per bay; graffiti goes between them (the wall shader uses the same)
## Chance a street-facing front takes the next unused piece. Every piece is used once at most.
@export var graffiti_chance: Dictionary = {
	"MERCER FLATS": 0.8,
	"THE DOCKS: OLD HARBOR": 0.65,
	"THE DOCKS: CONTAINER PORT": 0.45,
}

@export_group("Wall paper")
@export var paper_seed: int = 4109
@export var paper_density_per_m: float = 0.12 ## clusters started per metre of street-facing frontage
@export var paper_cluster_sizes: Array[int] = [1, 1, 2, 2, 3] ## picked at random; posters gather in twos and threes
@export var paper_overlap_m: float = 0.08 ## pieces in a cluster shift into each other by up to this much
## Chance a district's frontage gets wall paper at all (same shape as graffiti_chance).
@export var paper_chance: Dictionary = {
	"MERCER FLATS": 0.8,
	"THE DOCKS: OLD HARBOR": 0.6,
	"THE DOCKS: CONTAINER PORT": 0.3,
}

@export_group("Lamps and lit windows")
@export var lamp_spacing_m: float = 13.0 ## along a street, alternating sides, so each side gets one every 26 m
@export var lit_window_share: float = 0.35 ## windows lit at night, at the evening peak
## Share of lit_window_share lit at each hour (0 to 23), until the sim knows who is home (Phase 4):
## lights come on after work, peak in the evening, go out one by one after midnight, a few at dawn.
@export var lit_by_hour: PackedFloat32Array = [0.45, 0.3, 0.2, 0.14, 0.12, 0.22, 0.4, 0.45, 0.3, 0.25, 0.25, 0.25,
	0.25, 0.25, 0.25, 0.25, 0.3, 0.55, 0.75, 0.9, 1.0, 1.0, 0.9, 0.7]
