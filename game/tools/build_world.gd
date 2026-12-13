extends SceneTree
## Phase 3 world builder. Reads design/map/ (lots_v2.json, places_v2.csv, the base webp) and
## writes whitebox chunk scenes under scenes/world/chunks/ plus data/world/chunk_index.json.
## Run: godot --headless -s res://tools/build_world.gd
##
## Gotcha: this script compiles before autoloads exist, so it never references Events/World/
## Settings/etc. Resource/utility class_name scripts (WorldBuildTuning, WorldMeshBuilder) are
## fine, those are just classes, not singletons.
##
## cx/cy in lots_v2.json are BASE-IMAGE PIXELS, not meters, even though the file's own "origin"
## note and the task brief describe them as meters: lots_v2.py's record() writes measure()'s
## raw pixel centroid straight through, only length/width/area get the *M_PER_PX conversion.
## Verified against the launch-area bbox: 1222..1737 px * 1.5 m/px = 1834..2606 m, 310..915 px
## * 1.5 = 466..1373 m -> a 772 x 907 m box, matching the README's "about 0.7 by 1 km".
##
## Angle convention: angle_deg = atan2(ax.y, ax.x) of the lot's principal axis in image space
## (x east, y south). Godot's right-handed Y-up rotation around +Y sends local +X to world
## (cos(theta), 0, -sin(theta)); image/world (x,z) share x=east and z=south directly, so to
## land local +X on (cos(angle_deg), 0, sin(angle_deg)) the node rotation must be
## theta = -angle_deg. tools/world_top_view.gd renders this against the base image to confirm.

const WorldBuildTuning = preload("res://scripts/util/defs/world_build_tuning.gd")
const WorldMeshBuilder = preload("res://scripts/util/world_mesh_builder.gd")
const RouteKitTuning = preload("res://scripts/util/defs/route_kit_tuning.gd")
const RoutePlacer = preload("res://tools/route_placer.gd")
const LandmarkPlacer = preload("res://tools/landmark_placer.gd")
const BlockRoutesLoader = preload("res://tools/block_routes_loader.gd")
const Occupancy = preload("res://scripts/util/occupancy.gd")

const LAYER_WORLD: int = 1
const LAYER_DRIVABLE_ROAD: int = 8
const MATERIAL_PATH: String = "res://data/world/world_surface.tres"
## Shader parameter -> baked texture under assets/textures.
const SURFACE_TEXTURES: Dictionary = {"asphalt_tex": "asphalt_road", "sidewalk_tex": "sidewalk_slab",
	"curb_tex": "curb_concrete", "curb_side_tex": "curb_side_concrete", "concrete_tex": "concrete_block", "roof_tex": "roof_tar",
	"roof_tex_1": "roof_gravel", "roof_tex_2": "roof_patched", "window_tex": "window_frame", "door_tex": "door_wood",
	"sidewalk_tex_1": "sidewalk_slab_1m", "sidewalk_tex_2": "sidewalk_slab_patched", "curb_tex_1": "curb_granite",
	"curb_side_tex_1": "curb_side_painted", "gutter_tex_1": "gutter_dark", "gutter_tex_2": "gutter_cobble",
	"yard_dirt_tex": "yard_dirt", "yard_grass_tex": "yard_dead_grass", "yard_pad_tex": "yard_concrete_pad",
	"rust_tex": "rusted_steel"}
const WALL_NEIGHBOUR_PROBE_M: float = 0.4 ## how far past a wall to look for the building it meets
const WALL_STRIP_PATH: String = "res://data/world/wall_layers_strip.png"
const WALL_LAYER_PX: int = 256 ## every wall material is 256 px square (64 px/m, 4 m tile)
const DECAL_MATERIAL_PATH: String = "res://data/world/grime_decals.tres"
const GRAFFITI_MATERIAL_DIR: String = "res://data/world/graffiti/"
const PAPER_MATERIAL_DIR: String = "res://data/world/paper/"
const NAV_POST_CLEAR_M: float = 0.6 ## square kept clear of navmesh round each lamp post
const ROAD_TOP_M: float = 0.05 ## asphalt slabs are centred on y = 0
const NAV_BORDER_M: float = 2.0
## Fire escape clearance (phase 3B pass 2 review): grown onto every OTHER building's footprint
## AABB before testing a landing against it, standing in for the eave/overhang a kit-less
## whitebox mass doesn't model. Checked out to this depth from the wall, past the 1.2 m landing
## and the ~1.3 m bin under the drop ladder, so both are covered by one rect test.
const FIRE_ESCAPE_CLEARANCE_M: float = 0.4
const FIRE_ESCAPE_CHECK_DEPTH_M: float = 1.6
const HERO_SOLID_M: float = 0.6 ## hero parts taller than this block paths in the chunks around it
const HERO_LIFT_M: float = 0.04 ## heroes sit a hair above the yard so their slabs and the yard never z-fight
const HERO_REACH_M: float = 80.0 ## a hero scene reaches at most this far from its origin
const AUTHORED_REACH_M: float = 12.0 ## a lot this close to a starter block's route point keeps its box
const STOOP_CLAIM_M: float = 2.2 ## a kit house's stoop reaches this far onto the sidewalk

const MAP_DIR: String = "C:/slumscape/design/map/"
var _map_dir: String = MAP_DIR ## --map=<dir> overrides it (a checkout that is not at C:/slumscape)
const LAUNCH_DISTRICTS: Array[int] = [0, 1, 2]
const WATER_COLOR_PX: Color = Color(169.0 / 255.0, 218.0 / 255.0, 254.0 / 255.0)
const WATER_TOLERANCE: float = 0.08
const CurbMesher = preload("res://tools/curb_mesher.gd")
const FootprintFixer = preload("res://tools/footprint_fixer.gd")
const RailCut = preload("res://tools/rail_cut.gd")
const WORLD_DIR: String = "res://data/world/"

var _curbs: CurbMesher ## from design/map/streets_v2.py: run it first
var _walk_frames: WalkFrames
var _rail: RailCut
var _lanes: Array = [] ## [a: Vector2, b: Vector2, half_width] alleys and driveways: road level, no sidewalk
var _footprints: Array = [] ## {rect: Rect2, pts: PackedVector3Array} of every drawn building, for navmesh obstructions
var _marks: RoadMarks
var _decals: GrimeDecals
var _street_kit: StreetKit
var _decal_material: StandardMaterial3D
var _graffiti: Graffiti
var _paper: WallPaper
var _lamps: LampPosts
var _route: RoutePlacer
var _occ: Occupancy ## shared placement registry (docs/research/prop_placement_rules.md section 4)
var _graffiti_materials: Dictionary = {} ## atlas index -> ShaderMaterial
var _paper_materials: Dictionary = {} ## atlas index -> ShaderMaterial
var _building_line: float
var _material: ShaderMaterial
var _walls: TextureLayered ## the wall materials, shared by the world, graffiti and paper materials
var _nav_heroes: Array = [] ## heroes with nav_walls, all of them: one can spill into the chunks around its own
var _place_centres: Dictionary = {} ## place name -> lot centre in map px, for heroes that face a place
var _landmark_places: Dictionary = {} ## place name -> landmark kind: CityLandmarks builds these lots, not the builder
var _landmark_yards: Array = [] ## {center, half, yaw (Occupancy's), poly}: a landmark's walled yard, kept clear of props and pole boards
const NAV_OVERHEAD_M: float = 2.2 ## a route-kit piece whose underside is above this carves no navmesh under it
var _passages: Array = [] ## {center, half, yaw}: slots between buildings the footprint pass left open, kept clear of props
var _landmark_obstacles: Array = [] ## {rect: Rect2, pts, h}: the real colliders of landmarks in _landmark_nav, as navmesh obstructions
var _landmark_nav: Dictionary = {} ## place name -> true: the landmark's own colliders block the navmesh, not its whole lot (a walkable yard)
var _boards: LandmarkPlacer
var _authored_lots: Dictionary = {} ## lot id -> true: under a starter block's hand-placed routes, kept a box


func _initialize() -> void:
	# The tree's own root Window isn't inside_tree until the main loop ticks once, and
	# NavigationMeshGenerator needs a live tree to query source geometry -- so wait a frame.
	await self.process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			_map_dir = a.substr(6)
			if not _map_dir.ends_with("/"):
				_map_dir += "/"
	var t0: int = Time.get_ticks_msec()
	_build()
	print("world build total: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()


func _build() -> void:
	var tuning: WorldBuildTuning = load("res://data/tuning/world_build.tres")
	var lots_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_map_dir + "lots_v2.json"))
	var m_per_px: float = lots_data.m_per_px
	var districts: Array = lots_data.districts
	var all_lots: Array = lots_data.lots
	var floors_override: Dictionary = _load_places_floors(_map_dir + "places_v2.csv")
	_boards = LandmarkPlacer.new(tuning.billboard_plan, m_per_px)
	for lm: Dictionary in tuning.landmarks:
		if lm.has("place"):
			_landmark_places[String(lm.place)] = String(lm.kind)
			if String(lm.get("nav", "")) == "colliders":
				_landmark_nav[String(lm.place)] = true

	var img := Image.new()
	var err: int = img.load(_map_dir + "port_carver_v2_base.webp")
	if err != OK:
		printerr("could not load base image: %d" % err)
		return

	var field := Image.new()
	if field.load(ProjectSettings.globalize_path(WORLD_DIR + "street_field.png")) != OK:
		printerr("no street field: run python design/map/streets_v2.py")
		return
	var field_meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD_DIR + "street_field.json"))
	_curbs = CurbMesher.new(field_meta, field)
	_boards.snap(field_meta.lines)
	_rail = RailCut.new(field_meta, _curbs, func(x: float, z: float) -> bool: return _is_land(img, int(x / m_per_px), int(z / m_per_px)), tuning.rail_bridges)
	# Lots pulled back behind the sidewalk by streets_v2.py replace their drawn rectangles.
	var fits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD_DIR + "lot_fit.json"))
	# A place that takes a whole block replaces what was drawn inside it (design/map/README.md).
	var claimed_blocks: Dictionary = {}
	for lot in all_lots:
		if lot.kind == "block" and lot.has("place"):
			claimed_blocks[int(lot.block)] = true
		if lot.has("place"):
			_place_centres[String(lot.place)] = Vector2(float(lot.cx), float(lot.cy))
	_landmark_setup(_landmark_entries(all_lots, fits, m_per_px, tuning), tuning)
	var launch_lots: Array = []
	for lot in all_lots:
		if lot.kind != "block" and claimed_blocks.has(int(lot.get("block", 0))):
			continue
		if int(lot.district) in LAUNCH_DISTRICTS:
			if fits.has(lot.id):
				var f: Dictionary = fits[lot.id]
				if f.get("dropped", false):
					continue
				lot.cx = float(f.cx_m) / m_per_px
				lot.cy = float(f.cz_m) / m_per_px
				lot.length_m = f.length_m
				lot.width_m = f.width_m
				lot.angle_deg = f.angle_deg
			launch_lots.append(lot)
			if (lot.kind == "yard" or lot.kind == "open") and not lot.has("place") \
					and not _in_landmark_yard(Vector2(float(lot.cx), float(lot.cy)) * m_per_px):
				_boards.offer_pole(String(lot.id), Vector2(float(lot.cx), float(lot.cy)) * m_per_px, float(lot.length_m) * float(lot.width_m))

	# Launch-area pass (developer go 2026-12-13, tools/area_audit.gd): no footprint over the walk
	# or the curb, none overlapping, no unusable slots. Before anything reads the footprints.
	var fixer := FootprintFixer.new(func(p: Vector2) -> float:
		return _curbs.distance_at(floori((p.x - _curbs.origin.x) / _curbs.cell), floori((p.y - _curbs.origin.y) / _curbs.cell)),
		float(field_meta.building_line_m))
	var fix_counts: Dictionary = fixer.fix(launch_lots, m_per_px, func(lot: Dictionary) -> bool:
		var place: String = String(lot.get("place", ""))
		return not tuning.hero_scenes.has(place) and not _landmark_places.has(place))
	print("footprint pass: ", fix_counts, ", ", fixer.passages.size(), " passages kept clear")
	_passages = fixer.passages
	for lot in launch_lots:
		var is_mass: bool = lot.kind == "building" or (lot.kind == "block" and lot.has("place"))
		var hero: Dictionary = tuning.hero_scenes.get(String(lot.get("place", "")), {})
		if is_mass and not hero.get("nav_walls", false) and not _landmark_nav.has(String(lot.get("place", ""))):
			var c := Vector3(float(lot.cx) * m_per_px, 0.0, float(lot.cy) * m_per_px)
			var bas := Basis(Vector3.UP, -deg_to_rad(float(lot.angle_deg)))
			var pts := PackedVector3Array()
			var rect := Rect2(Vector2(c.x, c.z), Vector2.ZERO)
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p3: Vector3 = c + bas * Vector3(k.x * float(lot.length_m) * 0.5, 0.0, k.y * float(lot.width_m) * 0.5)
				pts.append(p3)
				rect = rect.expand(Vector2(p3.x, p3.z))
			_footprints.append({"rect": rect, "pts": pts, "id": String(lot.id)})

	# Alleys and driveways leave the ground at road level, which is also their curb cut.
	for alley: Array in field_meta.alleys:
		for i in range(1, alley.size()):
			_lanes.append([Vector2(alley[i - 1][0], alley[i - 1][1]), Vector2(alley[i][0], alley[i][1]), float(field_meta.alley_width_m) * 0.5])
	for lot in launch_lots:
		var hero: Dictionary = tuning.hero_scenes.get(String(lot.get("place", "")), {})
		if hero.has("driveway"):
			var xf: Transform3D = _hero_transform(img, m_per_px, lot, tuning, hero).xform
			var edge_z: float = float(hero.depth_m) - float(hero.back_m)
			var a3: Vector3 = xf * Vector3(float(hero.driveway.x), 0.0, edge_z - 1.0)
			var b3: Vector3 = xf * Vector3(float(hero.driveway.x), 0.0, edge_z + 9.0)
			_lanes.append([Vector2(a3.x, a3.z), Vector2(b3.x, b3.z), float(hero.driveway.width_m) * 0.5])

	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	for lot in launch_lots:
		var wx: float = float(lot.cx) * m_per_px
		var wz: float = float(lot.cy) * m_per_px
		min_x = minf(min_x, wx)
		max_x = maxf(max_x, wx)
		min_z = minf(min_z, wz)
		max_z = maxf(max_z, wz)

	# The starter blocks' roof routes and hand-placed kit pieces were authored against the boxes'
	# fronts and heights: lots under them stay boxes until those routes are re-authored for the kit.
	var authored_pts: Array[Vector2] = []
	for block: BlockRoutes in BlockRoutesLoader.load_all():
		for piece: Dictionary in block.kit_pieces:
			var pp: Vector3 = piece.get("pos", Vector3.ZERO)
			authored_pts.append(Vector2(pp.x, pp.z))
		for route: Dictionary in block.routes:
			for wp: Dictionary in route.get("waypoints", []):
				var wpp: Vector3 = wp.get("pos", Vector3.ZERO)
				authored_pts.append(Vector2(wpp.x, wpp.z))
	for f: Dictionary in _footprints:
		var grown: Rect2 = (f.rect as Rect2).grow(AUTHORED_REACH_M)
		if authored_pts.any(func(q: Vector2) -> bool: return grown.has_point(q)):
			_authored_lots[String(f.id)] = true
	print("lots kept as boxes under starter-block routes: ", _authored_lots.size())

	var cs: float = tuning.chunk_size_m
	var offset_x: float = floor(min_x / cs) * cs - cs
	var offset_z: float = floor(min_z / cs) * cs - cs
	var nx: int = int(ceil((max_x - offset_x) / cs)) + 1
	var nz: int = int(ceil((max_z - offset_z) / cs)) + 1

	_graffiti = Graffiti.new(tuning)
	_paper = WallPaper.new(tuning)
	_occ = Occupancy.new()
	# Pre-claim every building's XZ footprint into Occupancy before ANY placer runs, lamps and
	# street kit included: those place inside their own constructors, called a few lines below, so
	# claiming this later (once the main per-chunk loop reaches each building) would leave every
	# lamp and street-kit item checking against an empty registry (a real bug the lead's checker
	# caught -- lamp posts landing inside buildings). Footprint (x, z, width, angle) needs no floor
	# count or RNG, so this can run city-wide in one pass up front; must mirror the main loop's
	# per-front split exactly (fronts, front_l, centre) or the claimed rect won't match the real
	# collider built later.
	for lot in launch_lots:
		var fp_kind: String = lot.kind
		var fp_has_place: bool = lot.has("place")
		if not (fp_kind == "building" or (fp_kind == "block" and fp_has_place)) or tuning.hero_scenes.has(String(lot.get("place", ""))) \
				or _landmark_places.has(String(lot.get("place", ""))):
			continue
		var fp_d_idx: int = int(lot.district)
		var fp_d_name: String = districts[fp_d_idx] if fp_d_idx >= 0 and fp_d_idx < districts.size() else ""
		var fp_wx: float = float(lot.cx) * m_per_px
		var fp_wz: float = float(lot.cy) * m_per_px
		var fp_basis := Basis(Vector3.UP, -deg_to_rad(float(lot.angle_deg)))
		var fp_length_m: float = float(lot.length_m)
		var fp_width_m: float = float(lot.width_m)
		var fp_lengths: Array[float] = _front_lengths(lot, fp_d_name, tuning)
		var fp_yaw: float = atan2(fp_basis.x.z, fp_basis.x.x)
		for k in fp_lengths.size():
			var fp_center := Vector2(fp_wx, fp_wz) + Vector2(fp_basis.x.x, fp_basis.x.z) * _front_offset(fp_lengths, k, fp_length_m)
			_occ.claim(fp_center, Vector2(fp_lengths[k], fp_width_m) * 0.5, fp_yaw, 0.0, "building")
			if _is_kit_lot(lot, fp_d_name, tuning):   # the stoop reaches onto the sidewalk
				for side: float in [-1.0, 1.0]:
					var sn := Vector2(fp_basis.z.x, fp_basis.z.z) * side
					var probe := fp_center + sn * (fp_width_m * 0.5 + 1.5)
					if _street_facing(Vector3(probe.x, 0.0, probe.y)):
						_occ.claim(fp_center + sn * (fp_width_m * 0.5 + STOOP_CLAIM_M * 0.5),
							Vector2(fp_lengths[k], STOOP_CLAIM_M) * 0.5, fp_yaw, 0.0, "stoop")
						break

	for pz: Dictionary in _passages:   # a slot between buildings is a way through: no bins or climb aids in it
		_occ.claim(pz.center, pz.half, pz.yaw, 0.0, "building")
	for y: Dictionary in _landmark_yards:   # props and yard dressing stay out of a landmark's yard
		_occ.claim(y.center, y.half, y.yaw, 0.0, "building")
	var lamp_h: float = (load("res://data/tuning/light_night.tres") as LightPreset).streetlight_height
	_lamps = LampPosts.new(field_meta.lines, tuning, Vector2(offset_x, offset_z), lamp_h,
		func(x: float, z: float, want: String) -> float: return _surface_y(img, m_per_px, x, z, want, tuning, float(field_meta.building_line_m)), _occ)
	_building_line = float(field_meta.building_line_m)
	_marks = RoadMarks.new(field_meta.lines, tuning, Vector2(offset_x, offset_z), ROAD_TOP_M,
		func(p: Vector2) -> bool: return _curbs.distance_at(floori((p.x - _curbs.origin.x) / _curbs.cell), floori((p.y - _curbs.origin.y) / _curbs.cell)) > _curbs.road_m)
	_walk_frames = WalkFrames.new(field_meta.lines, cs, Vector2(offset_x, offset_z)) # held: a Callable doesn't keep it alive
	_curbs.walk_frame = _walk_frames.at
	_curbs.gutter_w = tuning.gutter_w_m
	_curbs.over_pit = _rail.over_cut
	_curbs.road_top = ROAD_TOP_M
	_curbs.gutter_y_curb = ROAD_TOP_M + tuning.gutter_flow_m
	_curbs.gutter_y_lip = ROAD_TOP_M + tuning.gutter_lip_m
	_decals = GrimeDecals.new(field_meta.lines, tuning, Vector2(offset_x, offset_z),
		func(x: float, z: float, want: String) -> float: return _surface_y(img, m_per_px, x, z, want, tuning, float(field_meta.building_line_m)))
	print("decals: ", _decals.counts())
	_street_kit = StreetKit.new(field_meta.lines, load("res://data/tuning/street_kit.tres"), cs, Vector2(offset_x, offset_z),
		func(x: float, z: float, want: String) -> float: return _surface_y(img, m_per_px, x, z, want, tuning, float(field_meta.building_line_m)), _lamps, _occ)
	print("street kit: ", _street_kit.counts)
	var route_tuning: RouteKitTuning = load("res://data/tuning/route_kit.tres")
	_route = RoutePlacer.new(route_tuning, cs, Vector2(offset_x, offset_z),
		func(x: float, z: float) -> float: return _lane_edge(Vector2(x, z)), _street_facing,
		func(lot_id: String, base: Vector3, normal: Vector3, along: Vector3, bay_w: float) -> bool:
			return _fire_escape_clear(lot_id, base, normal, along, bay_w), _occ)
	# Pre-pass (phase 3B pass 2d): register every anonymous rowhouse back wall's REAL geometry
	# before any chunk mesh is built, so the starter blocks' hand-placed fire escapes resolve to
	# an actual wall (below), not a fictional point nobody built. Mirrors the main loop's per-front
	# split EXACTLY (fronts count, per-front center/height/floors, same rng seeded per lot.id) --
	# a lot-level approximation put fire escapes inside a neighbouring front's taller/shorter box,
	# since most rowhouse lots here split into 2-3 fronts, not 1. Because the rng is re-seeded from
	# hash(lot.id) and called in the same order both here and in the main loop below, this pre-pass
	# and the real build produce byte-identical per-front jitter for the same lot.
	for lot in launch_lots:
		var d_idx: int = int(lot.district)
		var d_name: String = districts[d_idx] if d_idx >= 0 and d_idx < districts.size() else ""
		if lot.kind != "building" or lot.has("place") or not (d_name in tuning.rowhouse_districts):
			continue
		var rb_wx: float = float(lot.cx) * m_per_px
		var rb_wz: float = float(lot.cy) * m_per_px
		var rb_basis := Basis(Vector3.UP, -deg_to_rad(float(lot.angle_deg)))
		var rb_length_m: float = float(lot.length_m)
		var rb_width_m: float = float(lot.width_m)
		var rb_floors: int = _resolve_floors(lot, floors_override, tuning, d_name)
		var rb_height: float = tuning.ground_floor_h + maxi(0, rb_floors - 1) * tuning.upper_floor_h
		var rb_rng := RandomNumberGenerator.new()
		rb_rng.seed = hash(String(lot.id))
		rb_rng.randf_range(-tuning.building_color_jitter, tuning.building_color_jitter) # consumed by color jitter above
		var rb_lengths: Array[float] = _front_lengths(lot, d_name, tuning)
		var rb_fronts: int = rb_lengths.size()
		var rb_range: Vector2i = tuning.default_floor_ranges.get(d_name, Vector2i(rb_floors, rb_floors))
		for k in rb_fronts:
			var f_floors: int = rb_floors if rb_fronts == 1 else clampi(rb_floors + rb_rng.randi_range(-1, 1), rb_range.x, rb_range.y)
			var f_h: float = rb_height if rb_fronts == 1 else tuning.ground_floor_h + maxi(0, f_floors - 1) * tuning.upper_floor_h \
				+ rb_rng.randf_range(0.0, tuning.rowhouse_parapet_jitter_m)
			if rb_fronts > 1:
				rb_rng.randf_range(-tuning.rowhouse_color_jitter, tuning.rowhouse_color_jitter) # consumed by per-front color jitter
				rb_rng.randi() # consumed by per-front wall material pick
			var center := Vector3(rb_wx, f_h / 2.0, rb_wz) + rb_basis * Vector3(_front_offset(rb_lengths, k, rb_length_m), 0.0, 0.0)
			for side: float in [-1.0, 1.0]:
				var n: Vector3 = (rb_basis.z * side).normalized()
				var base: Vector3 = center - Vector3.UP * f_h * 0.5 + n * rb_width_m * 0.5
				if not _street_facing(base + n * 1.5):
					_route.register_back(String(lot.id), base, n, rb_basis.x.normalized(), rb_lengths[k], f_h, f_floors)
				else:
					_boards.offer_roof(String(lot.id), k, base, n, rb_lengths[k], f_h)
	var block_resolved: Dictionary = BlockRoutesLoader.place_all(_route, tuning) # starter blocks' hand-placed kit pieces, now grounded
	DirAccess.make_dir_recursive_absolute("res://data/world")
	var brf := FileAccess.open("res://data/world/block_routes_resolved.json", FileAccess.WRITE)
	brf.store_string(JSON.stringify(block_resolved, "\t"))
	brf.close()
	var by_chunk: Dictionary = {}
	for lot in launch_lots:
		var ix: int = int(floor((float(lot.cx) * m_per_px - offset_x) / cs))
		var iz: int = int(floor((float(lot.cy) * m_per_px - offset_z) / cs))
		var key := Vector2i(ix, iz)
		if not by_chunk.has(key):
			by_chunk[key] = []
		by_chunk[key].append(lot)

	DirAccess.make_dir_recursive_absolute("res://scenes/world/chunks")
	for lot in launch_lots:
		var hero: Dictionary = tuning.hero_scenes.get(String(lot.get("place", "")), {})
		if hero.get("nav_walls", false):
			_nav_heroes.append(_hero_transform(img, m_per_px, lot, tuning, hero))

	var chunk_infos: Array = []
	var building_index: Dictionary = {}
	var nav_bakes: int = 0
	var nav_attempts: int = 0

	for iz in range(nz):
		for ix in range(nx):
			var key := Vector2i(ix, iz)
			var lots_here: Array = by_chunk.get(key, [])
			var chunk_ox: float = offset_x + ix * cs
			var chunk_oz: float = offset_z + iz * cs
			var land_rects: Array = _merge_land_rects(img, chunk_ox, chunk_oz, cs, m_per_px,
				func(im: Image, px: int, py: int) -> bool:
					return _is_land(im, px, py) and not _rail.cuts_road(Vector2(px + 0.5, py + 0.5) * m_per_px))
			nav_attempts += 1
			var info: Dictionary = _build_chunk(ix, iz, chunk_ox, chunk_oz, cs, land_rects, lots_here,
				offset_x, offset_z, m_per_px, districts, floors_override, tuning, building_index, img)
			if info.get("nav_baked", false):
				nav_bakes += 1
			chunk_infos.append(info)

	_write_index(offset_x, offset_z, cs, chunk_infos, building_index)
	var entries: Array = _landmark_entries(all_lots, fits, m_per_px, tuning)
	var board_entries: Array = _boards.choose(func(x: float, z: float) -> float:
		return _lot_ground(img, m_per_px, x, z, tuning), Billboard.face_names(),
		func(a: Vector2, b: Vector2) -> bool:
			var n: int = maxi(int(a.distance_to(b)), 1)
			for i in n + 1:
				if _in_other_footprint("", a.lerp(b, float(i) / n)):
					return true
			return false)
	LandmarkPlacer.write(entries + board_entries)
	print("landmarks: %d, billboards: %d (of %d roof and %d pole sites offered)" %
		[entries.size(), board_entries.size(), _boards.roofs.size(), _boards.poles.size()])
	_write_route_index()
	print("graffiti pieces left unplaced: %d" % _graffiti.remaining())
	print("wall paper pieces left unplaced: %d" % _paper.remaining())
	print("chunks: %d, buildings: %d, navmesh baked headless: %d/%d" %
		[chunk_infos.size(), building_index.size(), nav_bakes, nav_attempts])
	print("route kit placed: %s" % JSON.stringify(_route.counts))


func _load_places_floors(path: String) -> Dictionary:
	var out: Dictionary = {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var header: PackedStringArray = f.get_csv_line()
	var lot_i: int = header.find("lot")
	var floors_i: int = header.find("floors")
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() <= maxi(lot_i, floors_i) or row[lot_i] == "":
			continue
		out[row[lot_i]] = int(row[floors_i])
	return out


func _is_land(img: Image, px: int, py: int) -> bool:
	if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height():
		return false
	var c: Color = img.get_pixel(px, py)
	var d: float = sqrt(pow(c.r - WATER_COLOR_PX.r, 2) + pow(c.g - WATER_COLOR_PX.g, 2) + pow(c.b - WATER_COLOR_PX.b, 2))
	return d > WATER_TOLERANCE


## Signed distance to the nearest alley or driveway edge, negative inside one.
func _lane_edge(p: Vector2) -> float:
	var best: float = INF
	for l: Array in _lanes:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, l[0], l[1]).distance_to(p) - l[2])
	return best


## Greedy maximal-rectangle merge of the land mask inside one chunk, in image-pixel cells.
## ponytail: greedy, not optimal-minimum-rect-count; fine for a one-off whitebox build.
func _merge_land_rects(img: Image, ox: float, oz: float, cs: float, m_per_px: float,
		mask: Callable = _is_land) -> Array:
	var g: int = int(round(cs / m_per_px))
	var px0: int = int(round(ox / m_per_px))
	var py0: int = int(round(oz / m_per_px))
	var land: Array = []
	land.resize(g)
	for i in g:
		var col := PackedByteArray()
		col.resize(g)
		for j in g:
			col[j] = 1 if mask.call(img, px0 + i, py0 + j) else 0
		land[i] = col
	var visited: Array = []
	visited.resize(g)
	for i in g:
		var col := PackedByteArray()
		col.resize(g)
		visited[i] = col
	var rects: Array = []
	for j in g:
		for i in g:
			if visited[i][j] == 1 or land[i][j] == 0:
				continue
			var w: int = 1
			while i + w < g and land[i + w][j] == 1 and visited[i + w][j] == 0:
				w += 1
			var h: int = 1
			var grow: bool = true
			while grow and j + h < g:
				for k in range(i, i + w):
					if land[k][j + h] == 0 or visited[k][j + h] == 1:
						grow = false
						break
				if grow:
					h += 1
			for a in range(i, i + w):
				for b in range(j, j + h):
					visited[a][b] = 1
			rects.append({"x0": ox + i * m_per_px, "z0": oz + j * m_per_px,
				"x1": ox + (i + w) * m_per_px, "z1": oz + (j + h) * m_per_px})
	return rects


func _resolve_floors(lot: Dictionary, floors_override: Dictionary, tuning: WorldBuildTuning, district_name: String) -> int:
	var lid: String = String(lot.id)
	if floors_override.has(lid):
		return floors_override[lid]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lid)
	var range_v: Vector2i = tuning.default_floor_ranges.get(district_name, Vector2i(1, 1))
	return rng.randi_range(range_v.x, range_v.y)


func _add_quay_side(st: SurfaceTool, img: Image, m_per_px: float, x0: float, z0: float, x1: float, z1: float,
		nrm_x: float, nrm_z: float, tuning: WorldBuildTuning) -> void:
	var midx: float = (x0 + x1) / 2.0
	var midz: float = (z0 + z1) / 2.0
	var sample_px: int = int(round((midx + nrm_x * m_per_px) / m_per_px))
	var sample_py: int = int(round((midz + nrm_z * m_per_px) / m_per_px))
	if _is_land(img, sample_px, sample_py):
		return
	var length: float = sqrt(pow(x1 - x0, 2) + pow(z1 - z0, 2))
	if length < 0.01:
		return
	var size: Vector3
	if absf(nrm_x) > absf(nrm_z):
		size = Vector3(0.2, tuning.quay_height_m, length)
	else:
		size = Vector3(length, tuning.quay_height_m, 0.2)
	var center := Vector3(midx, tuning.water_level_m + tuning.quay_height_m / 2.0, midz)
	WorldMeshBuilder.add_box(st, center, size, Basis.IDENTITY, WorldMeshBuilder.surf(WorldMeshBuilder.SURF_CONCRETE))


func _build_chunk(ix: int, iz: int, chunk_ox: float, chunk_oz: float, cs: float, land_rects: Array, lots_here: Array,
		offset_x: float, offset_z: float, m_per_px: float, districts: Array, floors_override: Dictionary,
		tuning: WorldBuildTuning, building_index: Dictionary, img: Image) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT) ## a sidewalk's second street frame (WalkFrames)
	st.set_custom_format(1, SurfaceTool.CUSTOM_R_FLOAT) ## that frame's far endpoint, to clamp it to its own segment
	st.set_custom(0, Color(0, 0, 0, 0)) # the first vertex fixes the format: every vertex carries it
	st.set_custom(1, Color(0, 0, 0, 0))
	var colliders: Array = []
	var heroes: Array = [] ## {scene, xform}: hand-built hero scenes replace the builder's mass
	var far_st := SurfaceTool.new() ## kit houses' old boxes, drawn only past kit_near_m
	far_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	far_st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	far_st.set_custom_format(1, SurfaceTool.CUSTOM_R_FLOAT)
	far_st.set_custom(0, Color(0, 0, 0, 0))
	far_st.set_custom(1, Color(0, 0, 0, 0))
	var far_count: int = 0
	var kit_houses: Array[Dictionary] = [] ## {spec, xform, lot}: built after the nav bake, saved into the chunk
	var building_ids: Array = []

	for r in land_rects:
		var cx: float = (r.x0 + r.x1) / 2.0
		var cz: float = (r.z0 + r.z1) / 2.0
		var sx: float = r.x1 - r.x0
		var sz: float = r.z1 - r.z0
		var center := Vector3(cx, 0.0, cz)
		var size := Vector3(sx, ROAD_TOP_M * 2.0, sz)
		WorldMeshBuilder.add_box(st, center, size, Basis.IDENTITY, WorldMeshBuilder.surf(WorldMeshBuilder.SURF_ASPHALT))
		colliders.append(WorldMeshBuilder.make_collider(center, size, Basis.IDENTITY,
			LAYER_WORLD | LAYER_DRIVABLE_ROAD, 0, &"asphalt"))
		_add_quay_side(st, img, m_per_px, r.x0, r.z0, r.x0, r.z1, -1.0, 0.0, tuning)
		_add_quay_side(st, img, m_per_px, r.x1, r.z0, r.x1, r.z1, 1.0, 0.0, tuning)
		_add_quay_side(st, img, m_per_px, r.x0, r.z0, r.x1, r.z0, 0.0, -1.0, tuning)
		_add_quay_side(st, img, m_per_px, r.x0, r.z1, r.x1, r.z1, 0.0, 1.0, tuning)

	_marks.build(st, ix, iz)
	var bulbs: Array[Vector3] = _lamps.build(st, ix, iz, colliders, LAYER_WORLD)
	bulbs.append_array(_rail.bridge_lamps(Rect2(chunk_ox, chunk_oz, cs, cs)))

	var walk_faces: PackedVector3Array = _curbs.build(st, chunk_ox, chunk_oz, cs, tuning.curb_h, WorldMeshBuilder.surf(WorldMeshBuilder.SURF_SIDEWALK),
		WorldMeshBuilder.tagged(tuning.yard_color, WorldMeshBuilder.SURF_DETAIL),
		func(x: float, z: float) -> bool: return _is_land(img, int(x / m_per_px), int(z / m_per_px)),
		func(x: float, z: float) -> float: return minf(_rail.walk_edge(Vector2(x, z)), _lane_edge(Vector2(x, z))))
	if not walk_faces.is_empty():
		# One trimesh body for all of the chunk's sidewalks, not a box per piece.
		var walk := StaticBody3D.new()
		walk.collision_layer = LAYER_WORLD
		walk.collision_mask = 0
		walk.set_meta("surface", &"concrete")
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(walk_faces)
		shape.backface_collision = true
		var cshape := CollisionShape3D.new()
		cshape.shape = shape
		walk.add_child(cshape)
		colliders.append(walk)

	var cut_faces: PackedVector3Array = _rail.build(st, Rect2(chunk_ox, chunk_oz, cs, cs),
		WorldMeshBuilder.surf(WorldMeshBuilder.SURF_CONCRETE), WorldMeshBuilder.tagged(tuning.gravel_color, WorldMeshBuilder.SURF_DETAIL),
		tuning.asphalt_color)
	if not cut_faces.is_empty():
		var cut := StaticBody3D.new()
		cut.collision_layer = LAYER_WORLD
		cut.collision_mask = 0
		cut.set_meta("surface", &"gravel")
		var cut_shape := ConcavePolygonShape3D.new()
		cut_shape.set_faces(cut_faces)
		cut_shape.backface_collision = true
		var cut_cs := CollisionShape3D.new()
		cut_cs.shape = cut_shape
		cut.add_child(cut_cs)
		colliders.append(cut)

	# Water only where the map has water: a whole-chunk plane would flood the Rail Cut.
	for r in _merge_land_rects(img, chunk_ox, chunk_oz, cs, m_per_px,
			func(im: Image, px: int, py: int) -> bool: return not _is_land(im, px, py)):
		WorldMeshBuilder.add_box(st, Vector3((r.x0 + r.x1) / 2.0, tuning.water_level_m, (r.z0 + r.z1) / 2.0),
			Vector3(r.x1 - r.x0, 0.05, r.z1 - r.z0), Basis.IDENTITY, tuning.water_color)

	for lot in lots_here:
		var district_idx: int = int(lot.district)
		var district_name: String = districts[district_idx] if district_idx >= 0 and district_idx < districts.size() else ""
		var wx: float = float(lot.cx) * m_per_px
		var wz: float = float(lot.cy) * m_per_px
		var basis := Basis(Vector3.UP, -deg_to_rad(float(lot.angle_deg)))
		var length_m: float = float(lot.length_m)
		var width_m: float = float(lot.width_m)
		var kind: String = lot.kind
		var has_place: bool = lot.has("place")

		if tuning.hero_scenes.has(String(lot.get("place", ""))):
			heroes.append(_hero_transform(img, m_per_px, lot, tuning, tuning.hero_scenes[String(lot.place)]))
			building_ids.append(String(lot.id))
			building_index[String(lot.id)] = {"chunk": [ix, iz], "center": {"x": wx, "z": wz},
				"footprint": {"length_m": length_m, "width_m": width_m, "angle_deg": float(lot.angle_deg)},
				"floors": 0, "district": district_name, "place": lot.get("place", ""),
				"hero_origin": [heroes.back().xform.origin.x, heroes.back().xform.origin.y, heroes.back().xform.origin.z],
				"hero_yaw": heroes.back().xform.basis.get_euler().y}
		elif _landmark_places.has(String(lot.get("place", ""))):
			building_ids.append(String(lot.id))   # CityLandmarks builds it; the chunk keeps only its yard
			building_index[String(lot.id)] = {"chunk": [ix, iz], "center": {"x": wx, "z": wz},
				"footprint": {"length_m": length_m, "width_m": width_m, "angle_deg": float(lot.angle_deg)},
				"floors": 0, "district": district_name, "place": lot.get("place", ""), "landmark": _landmark_places[String(lot.place)]}
		elif kind == "building" or (kind == "block" and has_place):
			var floors: int = _resolve_floors(lot, floors_override, tuning, district_name)
			var height: float = tuning.ground_floor_h + maxi(0, floors - 1) * tuning.upper_floor_h
			if district_name == "THE DOCKS: CONTAINER PORT" and floors <= 1:
				height = tuning.container_shed_h
			var palette: Dictionary = tuning.district_palettes.get(district_name, {})
			var base_color: Color = palette.get("key", Color.GRAY)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(String(lot.id))
			var jitter: float = rng.randf_range(-tuning.building_color_jitter, tuning.building_color_jitter)
			var color: Color = base_color.lightened(jitter) if jitter >= 0.0 else base_color.darkened(-jitter)
			# A row of houses reads as a row only when each front differs a little.
			var lengths: Array[float] = _front_lengths(lot, district_name, tuning)
			var fronts: int = lengths.size()
			var range_v: Vector2i = tuning.default_floor_ranges.get(district_name, Vector2i(floors, floors))
			var kit: bool = _is_kit_lot(lot, district_name, tuning)
			# Every front's numbers first (the route pre-pass replays these draws in this order),
			# then the kit row is picked from them, then each front is built.
			var fdata: Array[Dictionary] = []
			for k in fronts:
				var f_floors: int = floors if fronts == 1 else clampi(floors + rng.randi_range(-1, 1), range_v.x, range_v.y)
				var f_h: float = height if fronts == 1 else tuning.ground_floor_h + maxi(0, f_floors - 1) * tuning.upper_floor_h 					+ rng.randf_range(0.0, tuning.rowhouse_parapet_jitter_m)
				var f_jit: float = 0.0 if fronts == 1 else rng.randf_range(-tuning.rowhouse_color_jitter, tuning.rowhouse_color_jitter)
				# One randi(), not randf() (which draws twice): the route pre-pass replays this draw.
				var recipe: Dictionary = _pick_recipe(tuning, district_name, (rng.randi() % 65536) / 65536.0)
				fdata.append({"floors": f_floors, "h": f_h, "jit": f_jit, "recipe": recipe})
			var kit_specs: Array[Dictionary] = []
			if kit:
				kit_specs = RowhousePicker.pick_row(fdata.map(func(fd: Dictionary) -> Dictionary: return fd.recipe),
					fdata.map(func(fd: Dictionary) -> int: return int(fd.floors)), hash(String(lot.id)) ^ 0x4B17, range_v, lengths)
			for k in fronts:
				var front_l: float = lengths[k]
				var f_floors: int = fdata[k].floors
				var f_h: float = fdata[k].h
				var f_jit: float = fdata[k].jit
				var recipe: Dictionary = fdata[k].recipe
				var shade: float = 0.5 + (jitter + f_jit) * 0.5
				var f_color: Color = _wall_color(tuning, recipe, shade, false)
				var side_color: Color = _wall_color(tuning, recipe, shade, true)
				var center := Vector3(wx, f_h / 2.0, wz) + basis * Vector3(_front_offset(lengths, k, length_m), 0.0, 0.0)
				var size := Vector3(front_l, f_h, width_m)
				# The front's recipe wraps the whole building; a wall that meets another building (the
				# next front of a row, or a neighbour's lot) gets the cheap side material instead.
				# Plywood boards up the street side only; elsewhere a boarded front's body runs to the ground.
				var wrap_color: Color = f_color
				if recipe.get("boarded", false):
					var unboarded: Dictionary = recipe.duplicate()
					unboarded.erase("boarded")
					unboarded["base"] = recipe.get("body")
					wrap_color = _wall_color(tuning, unboarded, shade, false)
				var faces: Dictionary = {}
				var party: Dictionary = {}   # face index -> true where the wall meets another building
				for fi: int in [0, 1, WorldMeshBuilder.FACE_NEG_Z, WorldMeshBuilder.FACE_POS_Z]:
					var ax: Vector3 = basis.x if fi < 2 else basis.z
					var sgn: float = -1.0 if fi == 0 or fi == WorldMeshBuilder.FACE_NEG_Z else 1.0
					var half: float = (front_l if fi < 2 else width_m) * 0.5
					var inner_end: bool = fi < 2 and ((fi == 0 and k > 0) or (fi == 1 and k < fronts - 1))
					var probe: Vector3 = center + ax.normalized() * sgn * (half + WALL_NEIGHBOUR_PROBE_M)
					if inner_end or _in_other_footprint(String(lot.id), Vector2(probe.x, probe.z)):
						faces[fi] = side_color
						party[fi] = true
					elif not _street_facing(probe - Vector3.UP * f_h * 0.5 + ax.normalized() * sgn * 1.1):
						faces[fi] = wrap_color
				var street_n: Vector3 = Vector3.ZERO
				if kit:
					for side: float in [1.0, -1.0]:
						var n: Vector3 = (basis.z * side).normalized()
						if _street_facing(center - Vector3.UP * f_h * 0.5 + n * (width_m * 0.5 + 1.5)):
							street_n = n
							break
				if street_n != Vector3.ZERO:
					# the kit house near, its old box far (KitHouses fades them over kit_fade_m)
					WorldMeshBuilder.add_box(far_st, center, size, basis, f_color, faces)
					far_count += 1
					var spec: Dictionary = kit_specs[k].duplicate()
					spec["district"] = district_name
					spec["dress_seed"] = hash(String(lot.id)) + k * 7
					spec["building_id"] = "%s_%d" % [String(lot.id), k]
					spec["depth_m"] = width_m
					spec["areaway"] = false   # pits need the sidewalk cut: a later step
					var right: Vector3 = Vector3.UP.cross(street_n).normalized()
					var right_is_next: bool = right.dot(basis.x) > 0.0
					spec["side_right"] = "party" if party.has(1 if right_is_next else 0) else "exposed"
					spec["side_left"] = "party" if party.has(0 if right_is_next else 1) else "exposed"
					var ground := center - Vector3.UP * f_h * 0.5
					kit_houses.append({"spec": spec, "xform": Transform3D(Basis(right, Vector3.UP, street_n),
						ground + street_n * width_m * 0.5), "lot": String(lot.id)})
					continue
				WorldMeshBuilder.add_box(st, center, size, basis, f_color, faces)
				# Footprint already claimed in the pre-pass above (so a neighbour built later in
				# chunk order can't let its own clutter slip past an unclaimed footprint); not
				# re-claimed here.
				var residential: bool = district_name in tuning.rowhouse_districts and not has_place
				for side: float in [-1.0, 1.0]:
					var n: Vector3 = (basis.z * side).normalized()
					var base: Vector3 = center - Vector3.UP * f_h * 0.5 + n * width_m * 0.5
					if _street_facing(base + n * 1.5):
						# AC window units (tier 4) before graffiti/wall paper (tier 5): they claim a
						# window bay centre, graffiti/paper pick bay BOUNDARIES, so the two never
						# compete for the same spot, but the call order still matches the research
						# doc's "later yields to earlier" rule.
						_route.offer_ac_window(Vector2i(ix, iz), base, n, basis.x.normalized(), front_l,
							f_floors, tuning.ground_floor_h, tuning.upper_floor_h, tuning.bay_m, residential)
						_graffiti.offer(Vector2i(ix, iz), base, n, front_l, f_h, district_name, roundi(f_color.g * 255.0))
						_paper.offer(Vector2i(ix, iz), base, n, front_l, f_h, district_name, roundi(f_color.g * 255.0))
					elif residential:
						_route.offer_back(String(lot.id), k, base, n, basis.x.normalized(), front_l, f_h, f_floors,
							tuning.ground_floor_h, tuning.upper_floor_h, tuning.bay_m)
				colliders.append(WorldMeshBuilder.make_collider(center, size, basis, LAYER_WORLD, 0, &"building",
					"building_id", String(lot.id)))
			building_ids.append(String(lot.id))
			var binfo: Dictionary = {"chunk": [ix, iz], "center": {"x": wx, "z": wz},
				"footprint": {"length_m": length_m, "width_m": width_m, "angle_deg": float(lot.angle_deg)},
				"floors": floors, "district": district_name}
			if has_place:
				binfo["place"] = lot.place
			building_index[String(lot.id)] = binfo
		elif kind == "open":
			var center3 := Vector3(wx, tuning.curb_h + 0.01, wz)
			var size3 := Vector3(length_m, 0.02, width_m)
			WorldMeshBuilder.add_box(st, center3, size3, basis, WorldMeshBuilder.tagged(tuning.gravel_color, WorldMeshBuilder.SURF_DETAIL))
			colliders.append(WorldMeshBuilder.make_collider(center3, size3, basis, LAYER_WORLD, 0, &"gravel"))
		# Plain blocks and yards: the sidewalk mask above already covers them.

	var route_ladders: Array[Node3D] = _route.build_chunk(ix, iz, st, colliders, LAYER_WORLD)

	var mesh: ArrayMesh = st.commit()
	var dst := SurfaceTool.new()
	dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_decals: bool = _decals.build(dst, ix, iz)
	if has_decals:
		dst.commit(mesh)
	var chunk_rect := Rect2(chunk_ox, chunk_oz, cs, cs)
	for spot: Array in _rail.graffiti_spots(chunk_rect):
		var brick: int = tuning.wall_layers.find("brick_sooty")
		_graffiti.place(Vector2i(ix, iz), spot[0], spot[1], spot[2], 0.7, brick * 17)
	var graffiti_atlases: Array[int] = _graffiti.build(mesh, Vector2i(ix, iz))
	var paper_atlases: Array[int] = _paper.build(mesh, Vector2i(ix, iz))
	var mesh_path: String = "res://scenes/world/chunks/chunk_%d_%d_base.res" % [ix, iz]
	ResourceSaver.save(mesh, mesh_path)
	mesh = load(mesh_path)

	var chunk_root := Node3D.new()
	chunk_root.name = "Chunk_%d_%d" % [ix, iz]

	var mi := MeshInstance3D.new()
	mi.name = "Geometry"
	mi.mesh = mesh
	mi.set_surface_override_material(0, _surface_material(tuning))
	if has_decals:
		mi.set_surface_override_material(1, _grime_material())
	var base_surface: int = 2 if has_decals else 1
	for g in graffiti_atlases.size():
		mi.set_surface_override_material(base_surface + g, _graffiti_material(graffiti_atlases[g]))
	base_surface += graffiti_atlases.size()
	for g in paper_atlases.size():
		mi.set_surface_override_material(base_surface + g, _paper_material(paper_atlases[g]))
	chunk_root.add_child(mi)

	if not bulbs.is_empty():
		var lamps := StreetLamps.new()
		lamps.name = "Lamps"
		for b: Vector3 in bulbs:
			var l := SpotLight3D.new()
			l.position = b
			l.rotation_degrees = Vector3(-90, 0, 0)
			lamps.add_child(l)
		chunk_root.add_child(lamps)

	if not route_ladders.is_empty():
		var ladders_root := Node3D.new()
		ladders_root.name = "RouteLadders"
		for l: Node3D in route_ladders:
			ladders_root.add_child(l)
		chunk_root.add_child(ladders_root)

	var collision_root := Node3D.new()
	collision_root.name = "Collision"
	chunk_root.add_child(collision_root)
	for body in colliders:
		collision_root.add_child(body)

	var nav := NavigationRegion3D.new()
	nav.name = "Nav"
	chunk_root.add_child(nav)
	var navmesh := NavigationMesh.new()
	# No erosion: each chunk bakes alone, so a radius would pull every edge in from the chunk
	# border and neighbouring chunks' navmeshes would never join.
	# ponytail: paths can graze walls; bake tiles with a border of neighbour geometry if NPCs
	# visibly scrape buildings.
	navmesh.agent_radius = 0.0
	navmesh.agent_height = 1.75
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	nav.navigation_mesh = navmesh
	# NavigationMeshGenerator needs its source node inside a live SceneTree to query geometry,
	# so this script's own tree (it extends SceneTree) hosts the chunk just for the bake.
	var nav_baked: bool = false
	self.root.add_child(chunk_root)
	# Walkable ground comes from the ground colliders only; buildings are projected obstructions,
	# so their roofs never become navmesh that a citizen could be snapped onto.
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = LAYER_WORLD | LAYER_DRIVABLE_ROAD
	var source := NavigationMeshSourceGeometryData3D.new()
	# Masses and lamp posts stay out of the parse: they go back in after the bake as obstructions
	# (a 16 cm post is thinner than a nav cell and leaves broken edges).
	var masses: Array = colliders.filter(func(b: StaticBody3D) -> bool: return b.get_meta("surface") in [&"building", &"metal", RoutePlacer.SURF_ROUTE_KIT])
	for b: StaticBody3D in masses:
		collision_root.remove_child(b)
	# Every building that reaches into this chunk (added below, after the parse), wherever its own chunk is: a building on the
	# border must not leave navmesh under its other half.

	# Hero buildings bake in as their real walls and fences (so paths go round the motel and over
	# nothing), then leave again: the chunk file keeps only the instance added below. Each bake is
	# clipped to its own chunk: navmesh spilling over a seam would overlap the neighbour's and break
	# the link between them. Chunks around a hero get its solid parts as obstructions instead (its
	# stairs, clipped at a seam, leave overlapping slivers).
	# Bake a little past the chunk and trim the border off, the tile way: a straight clip through a
	# building leaves slivers whose edges collide in the navigation map.
	navmesh.border_size = NAV_BORDER_M
	navmesh.filter_baking_aabb = AABB(Vector3(chunk_ox - NAV_BORDER_M, -20.0, chunk_oz - NAV_BORDER_M),
		Vector3(cs + 2.0 * NAV_BORDER_M, 80.0, cs + 2.0 * NAV_BORDER_M))
	var temp_heroes: Array[Node3D] = []
	for h: Dictionary in _nav_heroes:
		var o: Vector3 = h.xform.origin
		if not chunk_rect.has_point(Vector2(o.x, o.z)):
			continue
		var t: Node3D = (load(h.scene) as PackedScene).instantiate()
		t.transform = h.xform
		t.set("spawn_extras", false)
		chunk_root.add_child(t)
		temp_heroes.append(t)
	# The Rail Cut's pieces belong to the chunk holding their middles, so a chunk's bake would stop
	# short of a seam the trench crosses at an angle and the two halves never join (area_audit.gd:
	# the cut floor was cut off from the streets). Bake with the neighbours' pieces too.
	var nav_cut_st := SurfaceTool.new()
	nav_cut_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nav_cut_faces: PackedVector3Array = _rail.build(nav_cut_st, Rect2(chunk_ox, chunk_oz, cs, cs).grow(NAV_BORDER_M + 6.0),
		Color.WHITE, Color.WHITE, Color.WHITE)
	var nav_cut: StaticBody3D = null
	if not nav_cut_faces.is_empty():
		nav_cut = StaticBody3D.new()
		nav_cut.collision_layer = LAYER_WORLD
		var ncs := CollisionShape3D.new()
		var nshape := ConcavePolygonShape3D.new()
		nshape.set_faces(nav_cut_faces)
		ncs.shape = nshape
		nav_cut.add_child(ncs)
		chunk_root.add_child(nav_cut)
	NavigationMeshGenerator.parse_source_geometry_data(navmesh, source, chunk_root)
	if nav_cut:
		chunk_root.remove_child(nav_cut)
		nav_cut.free()
	# After the parse, which starts the source data afresh.
	for h: Dictionary in _nav_heroes:
		var o: Vector3 = h.xform.origin
		if not chunk_rect.has_point(Vector2(o.x, o.z)) and chunk_rect.grow(HERO_REACH_M).has_point(Vector2(o.x, o.z)):
			_add_hero_obstructions(source, h, chunk_root)
	for f: Dictionary in _footprints:
		if chunk_rect.intersects(f.rect):
			source.add_projected_obstruction(f.pts, -0.5, 40.0, false)
	for o: Dictionary in _landmark_obstacles:
		if chunk_rect.grow(NAV_BORDER_M).intersects(o.rect):
			source.add_projected_obstruction(o.pts, -0.5, o.h, false)
	for b: StaticBody3D in masses:
		if b.get_meta("surface") == &"metal":
			var c: Vector3 = b.position
			var r: float = NAV_POST_CLEAR_M * 0.5
			source.add_projected_obstruction(PackedVector3Array([c + Vector3(-r, 0, -r), c + Vector3(r, 0, -r),
				c + Vector3(r, 0, r), c + Vector3(-r, 0, r)]), -0.5, 6.0, false)
		elif b.get_meta("surface") == RoutePlacer.SURF_ROUTE_KIT and b.get_meta("nav_obstruct", false) \
				and b.transform.origin.y - ((b.get_child(0) as CollisionShape3D).shape as BoxShape3D).size.y * 0.5 < NAV_OVERHEAD_M:
			# (a piece hung on a wall above head height, a window AC unit, leaves the ground under it walkable)
			# A ground-level piece (fence, bin, pallet, ground AC unit): carve its own footprint,
			# same as a building, so NPCs and the player's navmesh routing go around it. A
			# fire-escape landing (nav_obstruct false, set in route_placer.gd) is overhead instead
			# -- it stays out of the parse above but gets no obstruction, so the ground it floats
			# over stays walkable. A fence's gap has no collider at all, so it's already open.
			var box: BoxShape3D = (b.get_child(0) as CollisionShape3D).shape
			var g: Transform3D = b.transform
			var pts := PackedVector3Array()
			# Inset a little: two of these can sit close together (a fence and its step aid, a
			# dumpster and a can), and an exact or near-exact shared edge is what the engine's
			# "edges tried to occupy the same map rasterization space" warning is about.
			var hx: float = maxf(0.1, box.size.x * 0.5 - 0.1)
			var hz: float = maxf(0.1, box.size.z * 0.5 - 0.1)
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				pts.append(g * Vector3(k.x * hx, 0.0, k.y * hz))
			source.add_projected_obstruction(pts, -0.5, box.size.y + 1.0, false)
	NavigationMeshGenerator.bake_from_source_geometry_data(navmesh, source)
	for t: Node3D in temp_heroes:
		chunk_root.remove_child(t)
		t.free()
	for b: StaticBody3D in masses:
		if b.get_meta(&"nav_only", false):
			b.free()
		else:
			collision_root.add_child(b)
	nav_baked = navmesh.get_vertices().size() > 0
	self.root.remove_child(chunk_root)

	_set_owners(chunk_root, chunk_root)
	# After the bake and the owner pass: the hero scripts build their geometry in _ready, and only
	# the instance itself belongs in the chunk file.
	for h: Dictionary in heroes:
		var inst: Node3D = (load(h.scene) as PackedScene).instantiate()
		inst.transform = h.xform
		inst.set("spawn_extras", false) # the city brings its own rig and player
		chunk_root.add_child(inst)
		inst.owner = chunk_root
	if not kit_houses.is_empty():
		_add_kit_houses(chunk_root, kit_houses, far_count, far_st, ix, iz, tuning)
	for br: Node3D in _rail.build_bridges(chunk_rect, ROAD_TOP_M):   # after the bake: their parapets are in the cut's own faces
		for part: MeshInstance3D in br.find_children("*", "MeshInstance3D", true, false):
			var path: String = "res://scenes/world/chunks/%s_%s.res" % [br.name, part.name]
			ResourceSaver.save(part.mesh, path)
			part.mesh.take_over_path(path)
		chunk_root.add_child(br)
		br.owner = chunk_root
		_set_owners(br, chunk_root)
	for pr: Dictionary in _route.chunk_props(ix, iz) + _street_kit.chunk_props(ix, iz): # street kit models: instances, like heroes
		var inst: Node3D = (load(pr.scene) as PackedScene).instantiate()
		inst.transform = pr.xform
		chunk_root.add_child(inst)
		inst.owner = chunk_root
	var scene_path: String = "res://scenes/world/chunks/chunk_%d_%d_base.tscn" % [ix, iz]
	var packed := PackedScene.new()
	packed.pack(chunk_root)
	ResourceSaver.save(packed, scene_path)
	chunk_root.queue_free()

	return {"ix": ix, "iz": iz,
		"bounds": {"x0": chunk_ox, "z0": chunk_oz, "x1": chunk_ox + cs, "z1": chunk_oz + cs},
		"scene": scene_path, "building_ids": building_ids, "nav_baked": nav_baked}


## Hero scenes put their origin on a lot corner with +X along the long side; the hero entry says
## which local Z edge faces the street. The street is whichever long edge has more street pixels.
## The city's one material (shaders/world_surface.gdshader), saved once and shared by every chunk.
func _surface_material(tuning: WorldBuildTuning) -> ShaderMaterial:
	if _material:
		return _material
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/world_surface.gdshader")
	for k: String in SURFACE_TEXTURES:
		_material.set_shader_parameter(k, load("res://assets/textures/%s.png" % SURFACE_TEXTURES[k]))
	_walls = _wall_array(tuning)
	_material.set_shader_parameter("wall_layers", _walls)
	_material.set_shader_parameter("floor_base_m", tuning.curb_h)
	_material.set_shader_parameter("curb_foot_m", ROAD_TOP_M + tuning.gutter_flow_m)
	_material.set_shader_parameter("gutter_w_m", tuning.gutter_w_m)
	_material.set_shader_parameter("ground_floor_h", tuning.ground_floor_h)
	_material.set_shader_parameter("upper_floor_h", tuning.upper_floor_h)
	_material.set_shader_parameter("bay_m", tuning.bay_m)
	_material.set_shader_parameter("lit_window_share", tuning.lit_window_share)
	_material.set_shader_parameter("lit_by_hour", tuning.lit_by_hour)
	ResourceSaver.save(_material, MATERIAL_PATH)
	_material = load(MATERIAL_PATH)
	return _material


## The decal kit's one material: alpha blended, no depth write, so decals never fight the ground.
func _grime_material() -> StandardMaterial3D:
	if _decal_material:
		return _decal_material
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/decal_grime_atlas.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	ResourceSaver.save(m, DECAL_MATERIAL_PATH)
	_decal_material = load(DECAL_MATERIAL_PATH)
	return _decal_material


## A district's front recipe for a roll in [0, 1), by weight (WorldBuildTuning.district_wall_recipes).
func _pick_recipe(tuning: WorldBuildTuning, district: String, roll: float) -> Dictionary:
	var list: Array = tuning.district_wall_recipes.get(district, [])
	if list.is_empty():
		return {"body": "concrete_block", "base": "concrete_block", "top": "concrete_block", "side": "concrete_block"}
	var total: float = 0.0
	for r: Dictionary in list:
		total += float(r.get("w", 1))
	var t: float = roll * total
	for r: Dictionary in list:
		t -= float(r.get("w", 1))
		if t < 0.0:
			return r
	return list[-1]


## A recipe as a wall vertex colour; side_only paints every part in the side material.
func _wall_color(tuning: WorldBuildTuning, recipe: Dictionary, shade: float, side_only: bool) -> Color:
	var layer := func(key: String) -> int:
		var i: int = tuning.wall_layers.find(String(recipe.get("side" if side_only else key, "concrete_block")))
		assert(i >= 0, "wall material not in wall_layers: %s" % recipe)
		return maxi(i, 0)
	return WorldMeshBuilder.wall_color(shade, layer.call("body"), layer.call("base"), layer.call("top"),
		recipe.get("boarded", false) and not side_only)


## The wall materials as one texture array (shader parameter wall_layers). A headless run can't save a
## Texture2DArray it built (no pixels are kept without a renderer), so the layers are stacked into one
## strip PNG that Godot's importer slices into the array; the import runs here when the strip changed.
func _wall_array(tuning: WorldBuildTuning) -> TextureLayered:
	var n: int = tuning.wall_layers.size()
	var strip := Image.create(WALL_LAYER_PX, WALL_LAYER_PX * n, false, Image.FORMAT_RGB8)
	for i in n:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/%s.png" % tuning.wall_layers[i]))
		assert(img != null and img.get_size() == Vector2i(WALL_LAYER_PX, WALL_LAYER_PX), "wall layer %s" % tuning.wall_layers[i])
		img.convert(Image.FORMAT_RGB8)
		strip.blit_rect(img, Rect2i(0, 0, WALL_LAYER_PX, WALL_LAYER_PX), Vector2i(0, WALL_LAYER_PX * i))
	var png: String = ProjectSettings.globalize_path(WALL_STRIP_PATH)
	var old := Image.load_from_file(png) if FileAccess.file_exists(png) else null
	var changed: bool = old == null or old.get_data() != strip.get_data()
	if changed:
		strip.save_png(png)
	var imp := FileAccess.open(png + ".import", FileAccess.READ)
	var settings_ok: bool = imp != null and imp.get_as_text().contains("slices/vertical=%d" % n)
	if imp:
		imp.close()   # Windows: the import below cannot replace a file still open here
	if not settings_ok:
		var f := FileAccess.open(png + ".import", FileAccess.WRITE)
		f.store_string("[remap]

importer=\"2d_array_texture\"
type=\"CompressedTexture2DArray\"

[params]

"
			+ "compress/mode=0
mipmaps/generate=true
slices/horizontal=1
slices/vertical=%d
" % n)
		f.close()
	if changed or not settings_ok:
		var out: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"], out, true)
		print("wall layers: %d stacked and reimported" % n)
	var arr: TextureLayered = ResourceLoader.load(WALL_STRIP_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	assert(arr != null and arr.get_layers() == n, "wall layer strip did not import as a %d-layer array" % n)
	return arr


## One material per graffiti atlas, shared by every chunk; it samples the wall textures so paint takes the wall.
func _graffiti_material(atlas: int) -> ShaderMaterial:
	if _graffiti_materials.has(atlas):
		return _graffiti_materials[atlas]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/graffiti.gdshader")
	m.set_shader_parameter("atlas", load(Graffiti.ATLAS_PATH % _graffiti.atlases[atlas]))
	m.set_shader_parameter("wall_layers", _walls)
	m.set_shader_parameter("ground_floor_top_m", float(_material.get_shader_parameter("floor_base_m")) + float(_material.get_shader_parameter("ground_floor_h")))
	var path: String = GRAFFITI_MATERIAL_DIR + _graffiti.atlases[atlas].get_basename() + ".tres"
	DirAccess.make_dir_recursive_absolute(GRAFFITI_MATERIAL_DIR)
	ResourceSaver.save(m, path)
	_graffiti_materials[atlas] = load(path)
	return _graffiti_materials[atlas]


## One material per wall-paper atlas; same shader as graffiti but flatter (paper doesn't take the
## wall's colour the way wet paint does, and it has no raised edge to speak of).
func _paper_material(atlas: int) -> ShaderMaterial:
	if _paper_materials.has(atlas):
		return _paper_materials[atlas]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/graffiti.gdshader")
	m.set_shader_parameter("atlas", load(WallPaper.ATLAS_PATH % _paper.atlases[atlas]))
	m.set_shader_parameter("wall_show", 0.08)
	m.set_shader_parameter("relief", 0.25)
	m.set_shader_parameter("edge_shadow", 0.3)
	m.set_shader_parameter("wall_layers", _walls)
	m.set_shader_parameter("ground_floor_top_m", float(_material.get_shader_parameter("floor_base_m")) + float(_material.get_shader_parameter("ground_floor_h")))
	var path: String = PAPER_MATERIAL_DIR + _paper.atlases[atlas].get_basename() + ".tres"
	DirAccess.make_dir_recursive_absolute(PAPER_MATERIAL_DIR)
	ResourceSaver.save(m, path)
	_paper_materials[atlas] = load(path)
	return _paper_materials[atlas]


## True when p, just outside a wall, is on or near the sidewalk: the wall fronts a street.
## True if p is inside some other lot's building (a wall there is hidden, a party wall).
func _in_other_footprint(lot_id: String, p: Vector2) -> bool:
	for f: Dictionary in _footprints:
		if String(f.get("id", "")) != lot_id and (f.rect as Rect2).grow(0.1).has_point(p) and _rect_contains(p, f.pts, 0.1):
			return true
	return false


func _street_facing(p: Vector3) -> bool:
	return _curbs.distance_at(int((p.x - _curbs.origin.x) / _curbs.cell), int((p.z - _curbs.origin.y) / _curbs.cell)) < _building_line + 1.0


## True when a fire escape's whole volume at this wall (landing + ladders, out to
## FIRE_ESCAPE_CHECK_DEPTH_M, which covers the 1.2 m landing and the ~1.3 m bin under the drop
## ladder) clears every OTHER building's footprint, grown by FIRE_ESCAPE_CLEARANCE_M for the eave/
## overhang a whitebox mass doesn't model. _footprints is filled before any fire escape is offered
## (the lot loop that builds it runs before the pre-pass in _build(), both before chunk building).
func _fire_escape_clear(lot_id: String, base: Vector3, normal: Vector3, along: Vector3, bay_w: float) -> bool:
	# A sparse grid, not just the 4 corners: a neighbour's rect can cross through the MIDDLE of
	# this depth range while clearing both the near and far edge, which a corners-only test misses.
	var corners: Array[Vector2] = []
	for s: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for d: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var p3: Vector3 = base + along * (bay_w * s) + normal * (FIRE_ESCAPE_CHECK_DEPTH_M * d)
			corners.append(Vector2(p3.x, p3.z))
	for f: Dictionary in _footprints:
		# Skip by lot id, not by "does this footprint's rect happen to contain my own wall point":
		# a rowhouse back can sit hard against a big neighbour's real wall (not just its AABB), so a
		# geometric self-test can mistake that neighbour for "self" and never test it at all.
		if String(f.get("id", "")) == lot_id:
			continue
		for c: Vector2 in corners:
			if _rect_contains(c, f.pts, FIRE_ESCAPE_CLEARANCE_M):
				return false
	return true


## True if p falls within a building's real rotated footprint (its 4 corners, in local axes),
## grown by margin -- precise, unlike the footprint's own AABB (f.rect), which a tightly-packed
## rotated row inflates past its neighbours.
func _rect_contains(p: Vector2, pts: PackedVector3Array, margin: float) -> bool:
	var c: Vector2 = (Vector2(pts[0].x, pts[0].z) + Vector2(pts[2].x, pts[2].z)) * 0.5
	var ax1: Vector2 = Vector2(pts[1].x, pts[1].z) - Vector2(pts[0].x, pts[0].z)
	var ax2: Vector2 = Vector2(pts[3].x, pts[3].z) - Vector2(pts[0].x, pts[0].z)
	var rel: Vector2 = p - c
	return absf(rel.dot(ax1.normalized())) <= ax1.length() * 0.5 + margin \
		and absf(rel.dot(ax2.normalized())) <= ax2.length() * 0.5 + margin


## Top of the road ("road") or sidewalk ("walk") at x, z, or NAN where that surface isn't.
func _surface_y(img: Image, m_per_px: float, x: float, z: float, want: String, tuning: WorldBuildTuning, building_line: float) -> float:
	if not _is_land(img, int(x / m_per_px), int(z / m_per_px)) or _rail.cuts_ground(Vector2(x, z)):
		return NAN
	var dist: float = _curbs.distance_at(int((x - _curbs.origin.x) / _curbs.cell), int((z - _curbs.origin.y) / _curbs.cell))
	var v: float = minf(dist - _curbs.road_m, minf(_rail.walk_edge(Vector2(x, z)), _lane_edge(Vector2(x, z))))
	if want == "road":
		return ROAD_TOP_M if v < -0.3 else NAN
	return tuning.curb_h if v > 0.3 and dist < building_line - 0.3 else NAN


func _add_hero_obstructions(source: NavigationMeshSourceGeometryData3D, h: Dictionary, parent: Node3D) -> void:
	var t: Node3D = (load(h.scene) as PackedScene).instantiate()
	t.transform = h.xform
	t.set("spawn_extras", false)
	parent.add_child(t)
	for c: CollisionShape3D in t.find_children("*", "CollisionShape3D", true, false):
		var box := c.shape as BoxShape3D
		var g: Transform3D = c.global_transform
		if box == null or (g * Vector3(0.0, box.size.y * 0.5, 0.0)).y < HERO_SOLID_M:
			continue
		var pts := PackedVector3Array()
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(g * Vector3(k.x * box.size.x * 0.5, 0.0, k.y * box.size.z * 0.5))
		source.add_projected_obstruction(pts, -0.5, 40.0, false)
	parent.remove_child(t)
	t.free()


func _hero_transform(img: Image, m_per_px: float, lot: Dictionary, tuning: WorldBuildTuning, hero: Dictionary) -> Dictionary:
	var a: float = deg_to_rad(float(lot.angle_deg))
	var x_axis := Vector3(cos(a), 0.0, sin(a)) ## image x east, image y south = world +z
	var z_axis: Vector3 = x_axis.cross(Vector3.UP)
	var c := Vector3(float(lot.cx), 0.0, float(lot.cy)) * m_per_px
	var hw: float = float(lot.width_m) / 2.0
	var street_plus: bool = _street_distance(c + z_axis * (hw + 3.0), x_axis, float(lot.length_m)) 		< _street_distance(c - z_axis * (hw + 3.0), x_axis, float(lot.length_m))
	if hero.has("back_faces") and _place_centres.has(hero.back_faces):
		var t: Vector2 = _place_centres[hero.back_faces]
		street_plus = (Vector3(t.x, 0.0, t.y) * m_per_px - c).dot(z_axis) < 0.0
	if street_plus != (int(hero.street_z) > 0):
		x_axis = -x_axis
		z_axis = -z_axis
	var back_z: float = hw - float(hero.back_m) # back edge on the lot line
	if hero.has("depth_m"):
		back_z = float(hero.depth_m) - float(hero.back_m) - hw # street edge on the lot line instead
	var origin: Vector3 = c - x_axis * float(lot.length_m) / 2.0 - z_axis * back_z + Vector3.UP * (tuning.curb_h + HERO_LIFT_M)
	return {"scene": hero.scene, "xform": Transform3D(Basis(x_axis, Vector3.UP, z_axis), origin),
		"nav_walls": hero.get("nav_walls", false)}


## Mean distance to the nearest street along a line: the street side of a lot is the nearer one.
func _street_distance(mid: Vector3, along: Vector3, length: float) -> float:
	var total: float = 0.0
	for i in 21:
		var p: Vector3 = mid + along * length * (float(i) / 20.0 - 0.5)
		total += _curbs.distance_at(int((p.x - _curbs.origin.x) / _curbs.cell), int((p.z - _curbs.origin.y) / _curbs.cell))
	return total / 21.0


## The front lengths a lot is split into, along its length: kit lots by RowhousePicker.split_run
## (mixed 7, 8.5 and 10 m kit widths), other rowhouse lots by rowhouse_width_m, the rest whole. The
## occupancy pre-claim, the route pre-pass and the chunk build all split through here.
func _front_lengths(lot: Dictionary, district_name: String, tuning: WorldBuildTuning) -> Array[float]:
	var length_m: float = float(lot.length_m)
	var out: Array[float] = []
	if _is_kit_lot(lot, district_name, tuning):
		return RowhousePicker.split_run(length_m, hash(String(lot.id)))
	var n: int = 1
	if district_name in tuning.rowhouse_districts and not lot.has("place"):
		n = maxi(1, roundi(length_m / tuning.rowhouse_width_m))
	for k in n:
		out.append(length_m / n)
	return out


## Front k's centre along the lot, from the lot's centre.
func _front_offset(lengths: Array[float], k: int, length_m: float) -> float:
	var x: float = -length_m * 0.5
	for i in k:
		x += lengths[i]
	return x + lengths[k] * 0.5


func _is_kit_lot(lot: Dictionary, district_name: String, tuning: WorldBuildTuning) -> bool:
	return tuning.kit_houses and lot.kind == "building" and not lot.has("place") and not _authored_lots.has(String(lot.id)) \
		and district_name in tuning.rowhouse_districts and float(lot.width_m) >= tuning.kit_min_depth_m


## Builds the chunk's kit houses (HouseAssembler) under "Houses", their meshes saved beside the
## chunk so the scene file stays small, every drawn part ending at kit_near_m; the old boxes go in
## "FarHouses", starting there. Called after the nav bake: the footprints already block the navmesh.
func _add_kit_houses(chunk_root: Node3D, kit_houses: Array[Dictionary], far_count: int, far_st: SurfaceTool,
		ix: int, iz: int, tuning: WorldBuildTuning) -> void:
	var dir: String = "res://scenes/world/chunks/houses_%d_%d/" % [ix, iz]
	DirAccess.make_dir_recursive_absolute(dir)
	var houses := Node3D.new()
	houses.name = "Houses"
	chunk_root.add_child(houses)
	houses.owner = chunk_root
	var n: int = 0
	# loaded here, not named: HouseAssembler reaches the interiors and the player, which need the
	# autoloads, and those don't exist yet when this script compiles (see volume_area.gd)
	var assembler: Script = load("res://scripts/util/house_assembler.gd")
	for kh: Dictionary in kit_houses:
		var h: Node3D = assembler.call("build", kh.spec)
		h.name = String(kh.spec.building_id)
		h.transform = kh.xform
		for body: Node in h.find_children("*", "StaticBody3D", true, false):
			body.set_meta("building_id", String(kh.lot))
		for gi: Node in h.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = gi
			g.visibility_range_end = tuning.kit_near_m
			g.visibility_range_end_margin = tuning.kit_fade_m
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			var mi: MeshInstance3D = g as MeshInstance3D
			if mi and mi.mesh is ArrayMesh and mi.mesh.resource_path == "":
				var path: String = dir + "%s_%s_%d.res" % [h.name, mi.name, n]
				n += 1
				ResourceSaver.save(mi.mesh, path)
				mi.mesh.take_over_path(path)
		houses.add_child(h)
		h.owner = chunk_root
		_set_owners(h, chunk_root)
	if far_count > 0:
		var far := MeshInstance3D.new()
		far.name = "FarHouses"
		var fm: ArrayMesh = far_st.commit()
		var path: String = "res://scenes/world/chunks/chunk_%d_%d_far.res" % [ix, iz]
		ResourceSaver.save(fm, path)
		far.mesh = load(path)
		far.set_surface_override_material(0, _surface_material(tuning))
		far.visibility_range_begin = tuning.kit_near_m
		far.visibility_range_begin_margin = tuning.kit_fade_m
		far.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		chunk_root.add_child(far)
		far.owner = chunk_root


func _set_owners(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_set_owners(child, owner)


func _write_index(offset_x: float, offset_z: float, cs: float, chunk_infos: Array, building_index: Dictionary) -> void:
	var chunks: Array = []
	for info in chunk_infos:
		chunks.append({"ix": info.ix, "iz": info.iz, "bounds": info.bounds, "scene": info.scene,
			"building_ids": info.building_ids})
	var data: Dictionary = {"world_offset": {"x": offset_x, "z": offset_z}, "chunk_size_m": cs,
		"chunks": chunks, "buildings": building_index}
	DirAccess.make_dir_recursive_absolute("res://data/world")
	var f := FileAccess.open("res://data/world/chunk_index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


## Counts and one sample location, for GUT and tools/look_compare.gd's rowhouse-back shot; also
## every built fire escape's real geometry, so a block's roof route (scenes/world/blocks/*.tres)
## can be grounded in one instead of a design-sketch guess (design/blocks/*.md "Pass 2").
func _write_route_index() -> void:
	var data: Dictionary = {"counts": _route.counts}
	if not _route.first_fire_escape.is_empty():
		var e: Dictionary = _route.first_fire_escape
		var base: Vector3 = e.base
		var n: Vector3 = e.normal
		data["sample_fire_escape"] = {"wall_x": base.x, "wall_z": base.z, "normal_x": n.x, "normal_z": n.z, "height_m": e.height_m}
	var escapes: Array = []
	for e: Dictionary in _route.all_fire_escapes():
		var base: Vector3 = e.base
		var n: Vector3 = e.normal
		var a: Vector3 = e.along
		escapes.append({"wall_x": base.x, "wall_y": base.y, "wall_z": base.z, "normal_x": n.x, "normal_z": n.z,
			"along_x": a.x, "along_z": a.z, "bay_w": e.bay_w, "height_m": e.height_m, "floors": e.floors,
			"ground_floor_h": e.ground_floor_h, "upper_floor_h": e.upper_floor_h})
	data["fire_escapes"] = escapes
	var f := FileAccess.open("res://data/world/route_kit_index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


## The landmarks in tuning, placed: a lot's centre and axes (its front turned to the street, or to
## face_px), or a base-map point and heading. For data/world/landmarks.json (CityLandmarks).
func _landmark_entries(all_lots: Array, fits: Dictionary, m_per_px: float, tuning: WorldBuildTuning) -> Array:
	var out: Array = []
	for lm: Dictionary in tuning.landmarks:
		var e: Dictionary = {"kind": lm.kind, "spec": lm.get("spec", {}), "pad_m": float(lm.get("pad_m", 0.0))}
		if lm.has("at_px"):
			e["pos"] = [float(lm.at_px[0]) * m_per_px, tuning.curb_h, float(lm.at_px[1]) * m_per_px]
			e["yaw"] = deg_to_rad(float(lm.get("yaw_deg", 0.0)))
			out.append(e)
			continue
		var lot: Dictionary = {}
		for l: Dictionary in all_lots:
			if String(l.get("place", "")) == String(lm.place):
				lot = l.duplicate()
		if lot.is_empty():
			printerr("landmark place not on the map: ", lm.place)
			continue
		if fits.has(lot.id) and not fits[lot.id].get("dropped", false):
			var f: Dictionary = fits[lot.id]
			lot.cx = float(f.cx_m) / m_per_px
			lot.cy = float(f.cz_m) / m_per_px
			lot.length_m = f.length_m
			lot.width_m = f.width_m
			lot.angle_deg = f.angle_deg
		var a: float = deg_to_rad(float(lot.angle_deg))
		var x_axis := Vector3(cos(a), 0.0, sin(a))
		var z_axis: Vector3 = x_axis.cross(Vector3.UP)
		var c := Vector3(float(lot.cx), 0.0, float(lot.cy)) * m_per_px
		var flip: bool
		if lm.has("face_px"):
			var t := Vector3(float(lm.face_px[0]), 0.0, float(lm.face_px[1])) * m_per_px
			flip = (t - c).dot(z_axis) < 0.0
		else:
			var hw: float = float(lot.width_m) * 0.5
			flip = _street_distance(c + z_axis * (hw + 3.0), x_axis, float(lot.length_m)) \
				> _street_distance(c - z_axis * (hw + 3.0), x_axis, float(lot.length_m))
		if flip:
			z_axis = -z_axis
		e["pos"] = [c.x, tuning.curb_h, c.z]
		e["yaw"] = atan2(z_axis.x, z_axis.z)
		e["place"] = lm.place
		e["lot"] = {"length_m": float(lot.length_m), "width_m": float(lot.width_m)}
		out.append(e)
	return out


## Landmarks whose yard is walkable (tuning landmarks "nav": "colliders"): their own colliders
## become navmesh obstructions instead of the whole lot, and their "yard_rect" (local x0, z0, w, d)
## is kept clear of props and pole boards.
func _landmark_setup(entries: Array, tuning: WorldBuildTuning) -> void:
	var cl := CityLandmarks.new()
	for e: Dictionary in entries:
		if not _landmark_nav.has(String(e.get("place", ""))):
			continue
		var n: Node3D = cl.build_entry(e)
		root.add_child(n)
		for cs: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
			var box := cs.shape as BoxShape3D
			if box == null or minf(box.size.x, box.size.z) < 0.25 or box.size.y < 0.5:
				continue
			var g: Transform3D = cs.global_transform
			var pts := PackedVector3Array()
			var rect := Rect2(Vector2(g.origin.x, g.origin.z), Vector2.ZERO)
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p3: Vector3 = g * Vector3(k.x * box.size.x * 0.5, 0.0, k.y * box.size.z * 0.5)
				pts.append(Vector3(p3.x, 0.0, p3.z))
				rect = rect.expand(Vector2(p3.x, p3.z))
			_landmark_obstacles.append({"rect": rect, "pts": pts, "h": g.origin.y + box.size.y * 0.5 + 1.0})
		root.remove_child(n)
		n.free()
		for lm: Dictionary in tuning.landmarks:
			if String(lm.get("place", "")) == String(e.place) and lm.has("yard_rect"):
				var r: Array = lm.yard_rect
				var b := Basis(Vector3.UP, float(e.yaw))
				var o := Vector3(float(e.pos[0]), 0.0, float(e.pos[2]))
				var c3: Vector3 = o + b * Vector3(float(r[0]) + float(r[2]) * 0.5, 0.0, float(r[1]) + float(r[3]) * 0.5)
				var poly := PackedVector2Array()
				for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var p3: Vector3 = o + b * Vector3(float(r[0]) + float(r[2]) * k.x, 0.0, float(r[1]) + float(r[3]) * k.y)
					poly.append(Vector2(p3.x, p3.z))
				_landmark_yards.append({"center": Vector2(c3.x, c3.z), "half": Vector2(float(r[2]), float(r[3])) * 0.5,
					"yaw": atan2(b.x.z, b.x.x), "poly": poly})
	cl.free()
	print("landmark yards: %d, landmark nav obstacles: %d" % [_landmark_yards.size(), _landmark_obstacles.size()])


func _in_landmark_yard(p: Vector2) -> bool:
	return _landmark_yards.any(func(y: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(p, y.poly))


## Ground height on a yard or open lot (curb height, like the sidewalk mask that covers them), or
## NAN on water, in the rail cut, or within 2 m of a road.
func _lot_ground(img: Image, m_per_px: float, x: float, z: float, tuning: WorldBuildTuning) -> float:
	if not _is_land(img, int(x / m_per_px), int(z / m_per_px)) or _rail.cuts_ground(Vector2(x, z)):
		return NAN
	var dist: float = _curbs.distance_at(int((x - _curbs.origin.x) / _curbs.cell), int((z - _curbs.origin.y) / _curbs.cell))
	if dist < _curbs.road_m + 2.0 or _lane_edge(Vector2(x, z)) < 1.0:
		return NAN
	return tuning.curb_h
