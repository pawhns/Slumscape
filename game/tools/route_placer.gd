class_name RoutePlacer
extends RefCounted
## Phase 3B pass 2b/2c: the whitebox route kit (fence, bins, rowhouse rear fire escape) and its
## city-wide seeded placement. Built into the chunk mesh/colliders/nav obstructions the same way
## tools/build_world.gd builds lamp posts (scripts/util/lamp_posts.gd): one RNG roll per rowhouse
## back wall, offered during the building loop, then baked per chunk.
## 01_world.md "Every district is a small world"; 10_art_direction.md "Building the city" pass 2.
##
## Mantle/ladder rules this kit must keep (03_player_and_controls.md, PlayerMovementTuning):
## - fence_h (1.9) is above mantle_max_m (1.6): every fenced back gets a gap OR a step aid
##   (trash can / pallet, both within mantle_min..mantle_max) beside it.
## - the drop ladder's bottom rung sits drop_ladder_reach_m above the bin under it, which must
##   be <= mantle_reach_m (0.7) so a player standing on the bin can reach it.
## - the last ladder onto the roof lands within roof_step_max_m (1.6) of the roof edge, horizontally
##   (ladders are climbed, not mantled, so no vertical limit applies to them).
##
## Nav rule: ground pieces (dumpster, trash can, pallet, fence, ground AC unit) carve the navmesh
## the way buildings do, tagged "nav_obstruct" for tools/build_world.gd's bake to projected-obstruct.
## Overhead pieces (fire-escape landings) are kept out of the parse (an elevated slab must not
## read as ground) but get no obstruction, so the ground under them stays walkable.

const SURF_ROUTE_KIT: StringName = &"route_kit" ## kept off the parsed navmesh (an elevated landing must not read as ground); "nav_obstruct" meta says which of these also carve a hole
const RUNG_SPACING_M: float = 0.3
const RAIL_T: float = 0.06 ## rail/rung box thickness
const LADDER_COLOR: Color = Color(0.35, 0.37, 0.4) ## unused by the rust shader branch (surface 7 takes its texture), kept for the tag
## Keeps a whole back's items (and the nav obstructions they carve) inside one chunk's own bake,
## the same reason scripts/util/lamp_posts.gd keeps posts clear of a chunk seam: adjoining chunks'
## navmeshes are baked separately and merged at runtime, and obstruction edges landing right on
## that seam is exactly what Godot's "edges tried to occupy the same map rasterization space"
## warning is about (seen in tests/unit/test_streaming.gd once ground clutter began obstructing).
const SEAM_CLEAR_M: float = 3.0

var _tuning: RouteKitTuning
var _rng := RandomNumberGenerator.new()
var _cs: float
var _origin: Vector2
var _lane_edge: Callable ## Vector2 (x, z) -> signed distance to the nearest alley/driveway edge
var _street_facing: Callable ## Vector3 -> true near a street/sidewalk: never place or fence there
## (lot_id, base, normal, along, bay_w) -> true if the fire escape's whole volume (landing +
## ladders + the bin under the drop ladder) is clear of every OTHER building's mass/overhang.
var _mass_clear: Callable
var _occ: Occupancy ## shared registry (scripts/util/occupancy.gd): ground clutter claims its footprint
var _by_chunk: Dictionary = {} ## Vector2i chunk -> Array[Dictionary] of placed items
var _building: Vector2i ## the chunk build_chunk is filling
var _chunk_props: Dictionary = {} ## Vector2i chunk -> Array of {scene, xform}: street kit models
var counts: Dictionary = {"fire_escape": 0, "fire_escape_rejected": 0, "fence": 0, "dumpster": 0, "trash_can": 0, "ac_unit": 0, "pallet": 0}
var first_fire_escape: Dictionary = {} ## for tools/look_compare.gd and data/world/route_kit_index.json
## Every anonymous rowhouse back wall in the launch area (lot_id, base, normal, along, length_m,
## height_m, floors), registered by tools/build_world.gd's pre-pass before any chunk mesh is built,
## so tools/block_routes_loader.gd can ground a hand-placed block kit piece in a REAL wall instead
## of a point nobody built (the pass-2d fix: a fictional pos is a design sketch, not a route).
var all_backs: Array[Dictionary] = []


func _init(tuning: RouteKitTuning, cs: float, origin: Vector2, lane_edge: Callable, street_facing: Callable,
		mass_clear: Callable, occ: Occupancy) -> void:
	_tuning = tuning
	_cs = cs
	_origin = origin
	_lane_edge = lane_edge
	_street_facing = street_facing
	_mass_clear = mass_clear
	_occ = occ


## One rowhouse front's back wall: base (ground point, wall centre, y=0), normal (unit, points
## away from the building into the yard), along (unit, the row direction), the wall's length,
## the building's total height and floor count, and its floor heights (for the fire escape).
func offer_back(lot_id: String, front_idx: int, base: Vector3, normal: Vector3, along: Vector3,
		length_m: float, height_m: float, floors: int, ground_floor_h: float, upper_floor_h: float, bay_m: float) -> void:
	var yard_pt: Vector3 = base + normal * _tuning.yard_depth_m
	# Never on a street or sidewalk (brief: don't block doors/fronts or streets/sidewalks). Also
	# guards a corner lot where _street_facing misjudged which side is the back.
	if _street_facing.call(base) or _street_facing.call(yard_pt):
		return
	if _near_seam(base) or _near_seam(yard_pt):
		return
	_rng.seed = hash("%s_%d" % [lot_id, front_idx]) # same determinism rule as build_world's per-lot rolls
	var key := Vector2i(floori((yard_pt.x - _origin.x) / _cs), floori((yard_pt.z - _origin.y) / _cs))
	var items: Array = _by_chunk.get_or_add(key, [])
	var basis := Basis(along, Vector3.UP, normal) ## local +X along the row, +Z out into the yard

	# The fire escape first: its bin is part of a climb route, clutter fits around it.
	if floors >= 2 and _rng.randf() < _tuning.fire_escape_share:
		var bay_w: float = minf(length_m, 3.0)
		var bin_at: Vector3 = base + normal * (_tuning.dumpster_size.z * 0.5)
		if not _mass_clear.call(lot_id, base, normal, along, bay_w) 				or not _occ.fits(Vector2(bin_at.x, bin_at.z), Vector2(_tuning.dumpster_size.x, _tuning.dumpster_size.z) * 0.5,
					atan2(basis.x.z, basis.x.x), 0.1, "fire_escape"):
			counts.fire_escape_rejected += 1
		else:
			var escape: Dictionary = {"kind": "fire_escape", "base": base, "normal": normal, "along": along, "basis": basis,
				"bay_w": bay_w, "height_m": height_m, "floors": floors,
				"ground_floor_h": ground_floor_h, "upper_floor_h": upper_floor_h}
			items.append(escape)
			_claim_item(escape) # its bin sits under the lowest landing: clutter below must not land on it
			counts.fire_escape += 1
			if first_fire_escape.is_empty():
				first_fire_escape = escape.duplicate()
				first_fire_escape.position = yard_pt


	# A fence can run several metres along the row; a lane crossing near one end, not the centre,
	# must not slip past a single clearance check, so check both ends too.
	var fence_clear: bool = _lane_edge.call(yard_pt.x, yard_pt.z) > 1.5 \
		and _lane_edge.call((yard_pt + along * length_m * 0.5).x, (yard_pt + along * length_m * 0.5).z) > 1.5 \
		and _lane_edge.call((yard_pt - along * length_m * 0.5).x, (yard_pt - along * length_m * 0.5).z) > 1.5
	# A conservative footprint for the WHOLE span (before any gap trims it): a run on the far side
	# of a narrow alley can reach into the opposite row's building, which yard_depth_m alone
	# doesn't guard against (it only measures from this lot's own wall). Only claimed (not just
	# checked) once the roll actually wants a fence here, so a missed roll never pollutes the grid.
	if _rng.randf() < _tuning.fence_share and fence_clear \
			and _claim_ground(yard_pt, Vector3(length_m, _tuning.fence_h, _tuning.fence_thick), basis, "fence"):
		var gap: bool = _rng.randf() < _tuning.fence_gap_chance
		items.append({"kind": "fence", "base": yard_pt, "basis": basis, "along": along, "length": length_m, "gap": gap})
		counts.fence += 1
		if not gap:
			var aid_kind: String = "pallet" if _rng.randi() % 2 == 0 else "trash_can"
			var aid_pos: Vector3 = yard_pt + along * (length_m * 0.5 - 0.6) - normal * 0.4
			var aid_size: Vector3 = _tuning.pallet_stack_size if aid_kind == "pallet" else _tuning.trash_can_size
			if _claim_ground(aid_pos, aid_size, basis, aid_kind):
				items.append({"kind": aid_kind, "pos": aid_pos, "basis": basis})
				counts[aid_kind] += 1

	# Ground clutter now carves the navmesh like a building (see build_world.gd's "nav_obstruct"
	# handling), so each piece needs the same alley/driveway clearance as a fence or it can wall
	# off the one through-route a service alley provides. Each also claims its footprint on the
	# shared Occupancy registry (research doc section 4, priority tier 3) so two of these rolled
	# onto the same back never land on top of each other. AC units are no longer ground clutter
	# here: see offer_ac_window below (research doc section 3: window units are the realistic
	# default for 2000s rowhouses; a ground condenser is rare and noted in docs/IDEAS.md instead).
	var clutter_before: int = counts.dumpster + counts.trash_can + counts.pallet # ac_unit excluded: it's wall-mounted now, no ground footprint
	var dumpster_pos: Vector3 = base + normal * (_tuning.dumpster_size.z * 0.5 + 0.3) + along * (length_m * 0.25)
	if _rng.randf() < _tuning.dumpster_share and _lane_edge.call(dumpster_pos.x, dumpster_pos.z) > 1.5 \
			and _claim_ground(dumpster_pos, _tuning.dumpster_size, basis, "dumpster"):
		items.append({"kind": "dumpster", "pos": dumpster_pos, "basis": basis})
		counts.dumpster += 1
	var can_pos: Vector3 = base + normal * (_tuning.trash_can_size.z * 0.5 + 0.3) - along * (length_m * 0.25)
	if _rng.randf() < _tuning.trash_can_share and _lane_edge.call(can_pos.x, can_pos.z) > 1.5 \
			and _claim_ground(can_pos, _tuning.trash_can_size, basis, "trash_can"):
		items.append({"kind": "trash_can", "pos": can_pos, "basis": basis})
		counts.trash_can += 1
	var pallet_pos: Vector3 = base + normal * (_tuning.pallet_stack_size.z * 0.5 + 0.3) + along * (length_m * 0.4)
	if _rng.randf() < _tuning.pallet_share and _lane_edge.call(pallet_pos.x, pallet_pos.z) > 1.5 \
			and _claim_ground(pallet_pos, _tuning.pallet_stack_size, basis, "pallet"):
		items.append({"kind": "pallet", "pos": pallet_pos, "basis": basis})
		counts.pallet += 1
	var ac_item: Dictionary = _ac_window_item(base, normal, along, length_m, floors, ground_floor_h, upper_floor_h, bay_m)
	if not ac_item.is_empty():
		items.append(ac_item)
		counts.ac_unit += 1

	# The fence (one polygon per run already) keeps its own obstruction so a fence gap stays open.
	# The small clutter pieces (dumpster/can/ac/pallet) get ONE merged obstruction for the whole
	# back instead of one each: several small, closely-spaced obstruction polygons are exactly what
	# triggers Godot's navmesh "edges tried to occupy the same map rasterization space" warning
	# (tests/unit/test_streaming.gd). A single conservative box over the clutter strip still blocks
	# routing through it and costs one polygon, not up to four.
	# Only this back's own clutter counts (items holds the whole chunk), and the box must clear
	# every alley and driveway like the pieces themselves, or it walls off a through-route.
	var has_clutter: bool = counts.dumpster + counts.trash_can + counts.pallet > clutter_before
	var zone_far: Vector3 = base + normal * (_tuning.dumpster_size.z + 0.9)
	for corner: Vector3 in [base - along * length_m * 0.35, base + along * length_m * 0.5,
			zone_far - along * length_m * 0.35, zone_far + along * length_m * 0.5]:
		if _lane_edge.call(corner.x, corner.z) <= 1.5:
			has_clutter = false
	if has_clutter:
		items.append({"kind": "obstruct_zone", "base": base, "basis": basis, "along": along,
			"along_min_m": -length_m * 0.35, "along_max_m": length_m * 0.5,
			"depth_m": _tuning.dumpster_size.z + 0.9, "height_m": _tuning.dumpster_size.y})

	_by_chunk[key] = items


## True (and claims) when a ground footprint clears the shared Occupancy registry: building
## footprints and every other piece of clutter already placed this build. basis.x is the item's
## along-axis and basis.z its facing, matching how _box() draws it.
func _claim_ground(pos: Vector3, size: Vector3, basis: Basis, kind: String) -> bool:
	var center := Vector2(pos.x, pos.z) # callers already pass the item's own centre (as _box() expects)
	var yaw: float = atan2(basis.x.z, basis.x.x) # local +X world direction -> yaw (see build_world.gd's angle-convention note)
	var half := Vector2(size.x, size.z) * 0.5
	if not _occ.fits(center, half, yaw, 0.1, kind):
		return false
	_occ.claim(center, half, yaw, 0.1, kind)
	return true


## One AC unit (research doc section 3: window units are the realistic default for 2000s East
## Coast rowhouses) on this wall, at a random eligible upper-floor window bay, or {} if the roll
## misses, the wall is too narrow for a bay, there's only a ground floor, or the chosen window
## already has one (claimed on the Occupancy wall layer, so a poster/graffiti pass offered on the
## SAME wall afterwards would also see it -- though in practice graffiti/wall_paper pick bay
## BOUNDARIES, not bay centres, so the two never compete for the same window).
func _ac_window_item(base: Vector3, normal: Vector3, along: Vector3, width_m: float, floors: int,
		ground_floor_h: float, upper_floor_h: float, bay_m: float) -> Dictionary:
	if floors < 2 or width_m < bay_m or _rng.randf() >= _tuning.ac_unit_share:
		return {}
	var bays: int = maxi(1, floori(width_m / bay_m))
	var bay_i: int = _rng.randi_range(0, bays - 1)
	var floor_i: int = _rng.randi_range(1, floors - 1) # 2nd floor (index 1) and up
	var along_m: float = (float(bay_i) + 0.5) * width_m / float(bays) - width_m * 0.5
	var sill_h: float = ground_floor_h + float(floor_i - 1) * upper_floor_h + upper_floor_h * 0.5
	var half_w: float = bay_m * 0.4
	var key: String = Occupancy.wall_key(base, normal)
	if not _occ.fits_wall(key, along_m - half_w, along_m + half_w, sill_h - 0.3, sill_h + 0.3):
		return {}
	_occ.claim_wall(key, along_m - half_w, along_m + half_w, sill_h - 0.3, sill_h + 0.3)
	var pos: Vector3 = base + along * along_m + Vector3.UP * (sill_h - _tuning.ac_unit_size.y * 0.5) \
		+ normal * (_tuning.ac_unit_size.z * 0.5)
	return {"kind": "ac_unit", "pos": pos, "basis": Basis(along, Vector3.UP, normal)}


## Public entry for a street-facing wall (build_world.gd's main loop calls graffiti/wall_paper the
## same way): eligible is true only for districts and building kinds that plausibly have window
## units (rowhouse/residential upper floors; passed in, not decided here, since the district list
## already lives in WorldBuildTuning and this script has no reason to duplicate it).
func offer_ac_window(chunk: Vector2i, base: Vector3, normal: Vector3, along: Vector3, width_m: float,
		floors: int, ground_floor_h: float, upper_floor_h: float, bay_m: float, eligible: bool) -> void:
	if not eligible:
		return
	_rng.seed = hash(base) # deterministic per wall; offer_back reseeds per lot/front the same way
	var item: Dictionary = _ac_window_item(base, normal, along, width_m, floors, ground_floor_h, upper_floor_h, bay_m)
	if item.is_empty():
		return
	_by_chunk.get_or_add(chunk, []).append(item)
	counts.ac_unit += 1


## Records one real rowhouse back wall, independent of whether the seeded kit ends up placing
## anything on it (that's still an RNG roll in offer_back). Called from build_world.gd's pre-pass,
## once per lot per non-street side, before any chunk is built.
func register_back(lot_id: String, base: Vector3, normal: Vector3, along: Vector3, length_m: float,
		height_m: float, floors: int) -> void:
	all_backs.append({"lot_id": lot_id, "base": base, "normal": normal, "along": along,
		"length_m": length_m, "height_m": height_m, "floors": floors})


## The registered back nearest a point (map distance, ground plane), or {} if none registered yet
## (an empty launch area, or called before the pre-pass -- a caller bug, not a world one).
func nearest_back(point: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	var p2 := Vector2(point.x, point.z)
	for back: Dictionary in all_backs:
		var d: float = Vector2(back.base.x, back.base.z).distance_to(p2)
		if d < best_d:
			best_d = d
			best = back
	return best


## A hand-placed block kit piece (game/scenes/world/blocks/*.tres via tools/block_routes_loader.gd):
## guaranteed, not an RNG offer like offer_back's. item must already carry the shape build_chunk
## expects for its kind (see offer_back above): "pos" or "base" (ground point), "basis", and for
## fire_escape also "normal", "along", "bay_w", "height_m", "floors", "ground_floor_h", "upper_floor_h".
func place_fixed(item: Dictionary) -> void:
	var p: Vector3 = item.get("pos", item.get("base", Vector3.ZERO))
	var key := Vector2i(floori((p.x - _origin.x) / _cs), floori((p.z - _origin.y) / _cs))
	var items: Array = _by_chunk.get_or_add(key, [])
	items.append(item)
	_by_chunk[key] = items
	_claim_item(item) # hand-placed route pieces are gameplay: generated clutter yields to them
	if counts.has(item.kind):
		counts[item.kind] += 1


## Every seeded + hand-placed fire escape actually built, for tools/build_world.gd's data dump
## (data/world/route_kit_index.json) so a roof route can be grounded in a REAL one instead of a
## design-sketch guess.
func all_fire_escapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for items: Array in _by_chunk.values():
		for item: Dictionary in items:
			if item.kind == &"fire_escape":
				out.append(item)
	return out


func _near_seam(p: Vector3) -> bool:
	var fx: float = fposmod(p.x - _origin.x, _cs)
	var fz: float = fposmod(p.z - _origin.y, _cs)
	return minf(minf(fx, _cs - fx), minf(fz, _cs - fz)) < SEAM_CLEAR_M


## Pure geometry for one fire escape, independent of the world build, so tests can check its
## mantle/ladder rules without building the world: landing heights, the drop ladder span over its
## bin, and the last ladder's horizontal offset from the roof edge.
static func layout(height_m: float, floors: int, ground_floor_h: float, upper_floor_h: float,
		tuning: RouteKitTuning) -> Dictionary:
	var landing_ys: Array[float] = []
	for f in range(1, floors):
		landing_ys.append(ground_floor_h + float(f - 1) * upper_floor_h)
	var bin_top_h: float = tuning.dumpster_size.y
	var drop_bottom_h: float = bin_top_h + tuning.drop_ladder_reach_m
	return {"landing_ys": landing_ys, "drop_ladder_bottom_h": drop_bottom_h, "drop_ladder_top_h": landing_ys[0],
		"last_ladder_bottom_h": landing_ys.back(), "last_ladder_top_h": height_m,
		"last_ladder_horizontal_offset_m": tuning.landing_depth_m * 0.5}


## Builds one chunk's offered items into st/colliders (StaticBody3D, surface SURF_ROUTE_KIT) and
## returns the ladder VolumeArea nodes to add under the chunk root (Area3D, no nav interaction).
func build_chunk(ix: int, iz: int, st: SurfaceTool, colliders: Array, layer: int) -> Array[Node3D]:
	_building = Vector2i(ix, iz)
	var ladders: Array[Node3D] = []
	for item: Dictionary in _by_chunk.get(Vector2i(ix, iz), []):
		match item.kind:
			"fence":
				_build_fence(st, colliders, item, layer)
			"fire_escape":
				ladders.append_array(_build_fire_escape(st, colliders, item, layer))
			"dumpster":
				_prop_or_box(st, colliders, item.pos, _tuning.dumpster_size, Color(0.3, 0.35, 0.3), layer, item.basis, false, _tuning.dumpster_scene)
			"trash_can":
				_prop_or_box(st, colliders, item.pos, _tuning.trash_can_size, Color(0.35, 0.33, 0.28), layer, item.basis, false, _tuning.trash_can_scene)
			"ac_unit":
				_prop_or_box(st, colliders, item.pos, _tuning.ac_unit_size, Color(0.55, 0.55, 0.58), layer, item.basis, false, _tuning.ac_unit_scene, true)
			"pallet":
				_prop_or_box(st, colliders, item.pos, _tuning.pallet_stack_size, Color(0.45, 0.36, 0.22), layer, item.basis, false, _tuning.pallet_scene)
			"obstruct_zone":
				_build_obstruct_zone(colliders, item, layer)
	return ladders


## Invisible collider carrying this back's small-clutter nav obstruction (dumpster/can/ac/pallet)
## as one box, instead of one per item (see offer_back). No mesh: never seen, only parsed for the
## bake. Covers only the clutter footprint, not the fence run, so a fence gap stays untouched.
func _build_obstruct_zone(colliders: Array, item: Dictionary, layer: int) -> void:
	var base: Vector3 = item.base
	var basis: Basis = item.basis
	var along: Vector3 = item.along
	var along_mid: float = (item.along_min_m + item.along_max_m) * 0.5
	var along_span: float = item.along_max_m - item.along_min_m
	var center: Vector3 = base + along * along_mid + Vector3.UP * item.height_m * 0.5 \
		+ (basis * Vector3(0, 0, item.depth_m * 0.5))
	var size := Vector3(along_span, item.height_m, item.depth_m)
	var body: StaticBody3D = WorldMeshBuilder.make_collider(center, size, basis, layer, 0, SURF_ROUTE_KIT)
	body.set_meta(&"nav_obstruct", true)
	body.set_meta(&"nav_only", true) # steers the bake only; as a real body it walled off the alley
	colliders.append(body)


## The street kit model where there is one, else the whitebox box; the route collider either way.
## wall_mounted is a hint for tools/placement_check.gd: true for a piece built flush against a
## wall on purpose (a window AC unit), which legitimately overlaps the building mass by design.
func _prop_or_box(st: SurfaceTool, colliders: Array, pos: Vector3, size: Vector3, color: Color, layer: int, basis: Basis, obstructs: bool, scene: String, wall_mounted: bool = false) -> void:
	if scene.is_empty() or not ResourceLoader.exists(scene):
		_box(st, colliders, pos, size, color, layer, basis, obstructs, wall_mounted)
		return
	_box(null, colliders, pos, size, color, layer, basis, obstructs, wall_mounted)
	# Filed under the chunk being built (its geometry and collider live there too), so a bin just
	# over a chunk border still gets drawn.
	_chunk_props.get_or_add(_building, []).append({"scene": scene, "xform": Transform3D(basis, pos)})


## Model instances for this chunk ({scene, xform}), added by build_world after the nav bake.
func chunk_props(ix: int, iz: int) -> Array:
	return _chunk_props.get(Vector2i(ix, iz), [])


func _box(st: SurfaceTool, colliders: Array, pos: Vector3, size: Vector3, color: Color, layer: int, basis: Basis, obstructs: bool, wall_mounted: bool = false) -> void:
	var center: Vector3 = pos + Vector3.UP * size.y * 0.5
	if st:
		WorldMeshBuilder.add_box(st, center, size, basis, WorldMeshBuilder.tagged(color, WorldMeshBuilder.SURF_DETAIL))
	var body: StaticBody3D = WorldMeshBuilder.make_collider(center, size, basis, layer, 0, SURF_ROUTE_KIT)
	body.set_meta(&"nav_obstruct", obstructs)
	body.set_meta(&"wall_mounted", wall_mounted)
	colliders.append(body)


func _build_fence(st: SurfaceTool, colliders: Array, item: Dictionary, layer: int) -> void:
	var base: Vector3 = item.base
	var along: Vector3 = item.along
	var length_m: float = item.length
	var basis: Basis = item.basis
	var run_len: float = length_m if not item.gap else maxf(0.0, length_m - _tuning.fence_gap_w)
	if run_len <= 0.01:
		return
	var center: Vector3 = base + Vector3.UP * _tuning.fence_h * 0.5 + along * (-length_m * 0.5 + run_len * 0.5)
	var size := Vector3(run_len, _tuning.fence_h, _tuning.fence_thick)
	var drawn: bool = run_len >= _tuning.fence_panel_w and ResourceLoader.exists(_tuning.fence_scene) # a shorter run stays a box: a panel would overhang into the gap
	if not drawn:
		WorldMeshBuilder.add_box(st, center, size, basis, WorldMeshBuilder.tagged(Color(0.4, 0.38, 0.32), WorldMeshBuilder.SURF_DETAIL))
	var body: StaticBody3D = WorldMeshBuilder.make_collider(center, size, basis, layer, 0, SURF_ROUTE_KIT)
	body.set_meta(&"nav_obstruct", true) # its own run, one polygon; the gap stays uncarved so it's walkable
	colliders.append(body)
	if not drawn:
		return
	# Chain-link panels at native size (scaling would scale their colliders too): the last one butts
	# against the run's end, overlapping the one before, pushed back a little so the wire doesn't flicker.
	var w: float = _tuning.fence_panel_w
	var start: Vector3 = base + along * (-length_m * 0.5)
	var n: int = maxi(1, ceili(run_len / w - 0.05))
	for i in n:
		var c: float = minf(w * (i + 0.5), run_len - w * 0.5)
		var push: Vector3 = basis.z * (0.02 if i == n - 1 and n > 1 else 0.0)
		_chunk_props.get_or_add(_building, []).append({"scene": _tuning.fence_scene,
			"xform": Transform3D(basis, start + along * c + push)})


## A landing per upper floor on the back wall (at its floor level, flush and level with the wall,
## the window/door above it opening onto it), a ladder between each pair, a drop ladder over a
## dumpster placed under the lowest landing, and a last ladder from the top landing to the roof.
func _build_fire_escape(st: SurfaceTool, colliders: Array, item: Dictionary, layer: int) -> Array[Node3D]:
	var base: Vector3 = item.base
	var normal: Vector3 = item.normal
	var bay_w: float = item.bay_w
	var basis: Basis = item.basis
	var out: float = _tuning.landing_depth_m * 0.5
	# Each ladder stands against the wall-side edge of its hatch, so the climber's body, not the
	# ladder, fills the opening (a ladder up the hatch's middle leaves no room to pass).
	var hatch_half_depth: float = minf(_tuning.hatch_depth_m, _tuning.landing_depth_m - 0.2) * 0.5
	var ladder_out: Vector3 = base + normal * (out - hatch_half_depth)
	var esc: Dictionary = layout(item.height_m, item.floors, item.ground_floor_h, item.upper_floor_h, _tuning)
	var ladders: Array[Node3D] = []

	# The bin the drop ladder lands over: its mantle-able top sits within mantle reach of the rung.
	# A service alley can run right behind a rowhouse, so this still needs the lane clearance check
	# (fences/ground clutter get it in offer_back; this one bin is built here, not there).
	var bin_pos: Vector3 = base + normal * (_tuning.dumpster_size.z * 0.5)
	var bin_obstructs: bool = _lane_edge.call(bin_pos.x, bin_pos.z) > 1.5
	_prop_or_box(st, colliders, bin_pos, _tuning.dumpster_size, Color(0.3, 0.35, 0.3), layer, basis, bin_obstructs, _tuning.dumpster_scene, true) # flush against the wall, under the drop ladder, on purpose
	# Ladders alternate ends of the bay; each comes up through a hatch in the landing it reaches,
	# so a climber never meets the underside of a solid slab.
	var along: Vector3 = basis.x
	var hatch_half: float = _tuning.ladder_w_m * 0.5 + _tuning.hatch_margin_m
	var side_m: float = minf(_tuning.ladder_side_m, bay_w * 0.5 - hatch_half - 0.1)
	var sides: Array[float] = [] ## per landing: which end the ladder reaching it stands at
	for i in esc.landing_ys.size():
		sides.append(side_m if i % 2 == 0 else -side_m)
	ladders.append(_build_ladder(st, ladder_out + along * sides[0], esc.drop_ladder_bottom_h, esc.drop_ladder_top_h, basis))

	for i in esc.landing_ys.size():
		var landing_center: Vector3 = base + normal * out + Vector3.UP * esc.landing_ys[i]
		_build_landing(st, colliders, landing_center, bay_w, sides[i], hatch_half, basis, layer)

	for i in range(1, esc.landing_ys.size()):
		ladders.append(_build_ladder(st, ladder_out + along * sides[i], esc.landing_ys[i - 1], esc.landing_ys[i], basis))

	# The last ladder to the roof starts from the top landing's solid end, away from its hatch.
	ladders.append(_build_ladder(st, ladder_out - along * sides.back(), esc.last_ladder_bottom_h, esc.last_ladder_top_h, basis))
	return ladders


## A landing slab with a hatch at `hatch_at` (metres along the bay from its centre): the slab is
## four boxes round the opening, each its own collider.
func _build_landing(st: SurfaceTool, colliders: Array, center: Vector3, bay_w: float, hatch_at: float,
		hatch_half: float, basis: Basis, layer: int) -> void:
	var d: float = _tuning.landing_depth_m
	var hd: float = minf(_tuning.hatch_depth_m, d - 0.2) * 0.5
	var t: float = 0.15
	var x0: float = -bay_w * 0.5
	var h0: float = hatch_at - hatch_half
	var h1: float = hatch_at + hatch_half
	var parts: Array = [ # [along min, along max, depth min, depth max] in the landing's frame
		[x0, h0, -d * 0.5, d * 0.5], [h1, -x0, -d * 0.5, d * 0.5],
		[h0, h1, -d * 0.5, -hd], [h0, h1, hd, d * 0.5]]
	for p: Array in parts:
		var size := Vector3(p[1] - p[0], t, p[3] - p[2])
		if size.x <= 0.01 or size.z <= 0.01:
			continue
		var c: Vector3 = center + basis * Vector3((p[0] + p[1]) * 0.5, 0.0, (p[2] + p[3]) * 0.5)
		WorldMeshBuilder.add_box(st, c, size, basis, WorldMeshBuilder.tagged(LADDER_COLOR, WorldMeshBuilder.SURF_RUST))
		var body: StaticBody3D = WorldMeshBuilder.make_collider(c, size, basis, layer, 0, SURF_ROUTE_KIT)
		body.set_meta(&"nav_obstruct", false) # overhead: the ground below it stays walkable
		body.set_meta(&"wall_mounted", true) # built flush against the wall on purpose, see _box()
		colliders.append(body)


## A climbable Area3D, oriented to the wall (not world axes, or it reads tilted on a rotated
## building), plus a whitebox ladder mesh: two rails and rungs every ~0.3 m, flush with the wall.
func _build_ladder(st: SurfaceTool, at: Vector3, bottom_h: float, top_h: float, basis: Basis) -> VolumeArea:
	var span: float = maxf(0.2, top_h - bottom_h)
	var w: float = _tuning.ladder_w_m
	var mid: Vector3 = at + Vector3.UP * (bottom_h + span * 0.5)
	var color: Color = WorldMeshBuilder.tagged(LADDER_COLOR, WorldMeshBuilder.SURF_RUST)
	for side: float in [-1.0, 1.0]:
		var rail_c: Vector3 = mid + basis.x * (side * (w * 0.5 - RAIL_T * 0.5))
		WorldMeshBuilder.add_box(st, rail_c, Vector3(RAIL_T, span, RAIL_T), basis, color)
	var y: float = bottom_h + RAIL_T
	while y < top_h - RAIL_T:
		WorldMeshBuilder.add_box(st, at + Vector3.UP * y, Vector3(w, RAIL_T, RAIL_T), basis, color)
		y += RUNG_SPACING_M

	var ladder := VolumeArea.new()
	ladder.kind = &"ladder"
	ladder.transform = Transform3D(basis, mid)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, span, _tuning.ladder_w_m)
	col.shape = shape
	ladder.add_child(col)
	return ladder


## Claims an already-decided item's ground footprint without a fit check (authored block-route
## pieces and fire-escape bins win their spot; everything generated afterwards fits around them).
func _claim_item(item: Dictionary) -> void:
	var basis: Basis = item.get("basis", Basis.IDENTITY)
	var yaw: float = atan2(basis.x.z, basis.x.x)
	var size := Vector3.ZERO
	var pos: Vector3
	match String(item.kind):
		"dumpster":
			size = _tuning.dumpster_size
			pos = item.get("pos", item.get("base", Vector3.ZERO))
		"trash_can":
			size = _tuning.trash_can_size
			pos = item.pos
		"pallet":
			size = _tuning.pallet_stack_size
			pos = item.pos
		"fence":
			size = Vector3(float(item.length), _tuning.fence_h, _tuning.fence_thick)
			pos = item.base
		"fire_escape":
			if not item.has("normal"):
				return
			size = _tuning.dumpster_size
			pos = (item.base as Vector3) + (item.normal as Vector3) * (_tuning.dumpster_size.z * 0.5)
		_:
			return
	_occ.claim(Vector2(pos.x, pos.z), Vector2(size.x, size.z) * 0.5, yaw, 0.1, String(item.kind))
