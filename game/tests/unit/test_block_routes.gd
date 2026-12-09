extends GutTest
## Phase 3B pass 2d proof: every starter block's hand-authored route data
## (game/scenes/world/blocks/*.tres, scripts/util/defs/block_routes.gd) obeys the Phase 2
## movement metrics (PlayerMovementTuning) on every leg, and every chase loop closes.
## Checked as pure data, the way test_route_kit.gd checks the seeded kit's own metrics, so this
## runs without building the world.

const DIR: String = "res://scenes/world/blocks"
const WorldBuildTuning = preload("res://scripts/util/defs/world_build_tuning.gd")
const HORIZ_SLACK_M: float = 0.3 ## added to mantle_reach_m: a step aid isn't glued to the wall
const CLOSE_ENOUGH_M: float = 2.0 ## a chase loop's last waypoint back near its first

var move: PlayerMovementTuning = load("res://data/tuning/player_movement.tres")
var world_tuning: WorldBuildTuning = load("res://data/tuning/world_build.tres")


func _block_files() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(DIR)
	for f: String in dir.get_files():
		if f.ends_with(".tres"):
			out.append(DIR + "/" + f)
	out.sort()
	return out


## Every fire_escape kit piece's total climbable height (ground to roof), by its own floors field,
## so a "ladder" leg can be checked against something a kit piece can actually reach.
func _fire_escape_spans(block: BlockRoutes) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for piece: Dictionary in block.kit_pieces:
		if String(piece.kind) == "fire_escape":
			var floors: int = int(piece.get("floors", 2))
			var height_m: float = world_tuning.ground_floor_h + maxi(0, floors - 1) * world_tuning.upper_floor_h
			out.append({"pos": piece.pos, "height_m": height_m})
	return out


func test_every_block_file_loads() -> void:
	var files: Array[String] = _block_files()
	assert_eq(files.size(), 3, "mercer_lucky, mercer_dorsey and harbor_motor_inn")
	for path: String in files:
		var block: BlockRoutes = load(path)
		assert_not_null(block, path)
		assert_false(String(block.block_id).is_empty(), path)


func test_every_leg_obeys_its_how() -> void:
	for path: String in _block_files():
		var block: BlockRoutes = load(path)
		var escapes: Array[Dictionary] = _fire_escape_spans(block)
		for route: Dictionary in block.routes:
			var wps: Array = route.waypoints
			for i in range(1, wps.size()):
				var a: Vector3 = wps[i - 1].pos
				var b: Vector3 = wps[i].pos
				var how: String = wps[i].how
				var dy: float = b.y - a.y
				var horiz: float = Vector2(b.x, b.z).distance_to(Vector2(a.x, a.z))
				var where: String = "%s/%s leg %d (%s)" % [block.block_id, route.name, i, how]
				match how:
					"walk", "roof":
						# Real ground is not flat: a short hop must stay level, but a walk of real
						# length can climb a gentle real slope or step (checked against the built
						# world in tools/block_routes_check.gd, not re-derived here).
						var tol: float = 0.3 if horiz < 1.5 else move.mantle_max_m
						assert_lt(absf(dy), tol + 0.001, "%s: same level" % where)
					"mantle":
						assert_between(absf(dy), move.mantle_min_m, move.mantle_max_m, "%s: mantle height" % where)
						assert_lte(horiz, move.mantle_reach_m + HORIZ_SLACK_M, "%s: mantle reach" % where)
					"ladder":
						# These blocks place one fire escape per climb, so the nearest one is enough.
						var near: Array[Dictionary] = escapes.filter(func(e: Dictionary) -> bool:
							return Vector2(e.pos.x, e.pos.z).distance_to(Vector2(a.x, a.z)) < 2.0 \
								or Vector2(e.pos.x, e.pos.z).distance_to(Vector2(b.x, b.z)) < 2.0)
						assert_false(near.is_empty(), "%s: a fire_escape kit piece near this ladder" % where)
						if not near.is_empty():
							assert_lte(absf(dy), float(near[0].height_m) + 0.5, "%s: within the fire escape's height" % where)
					"drop":
						assert_lt(dy, 0.0, "%s: a drop goes down" % where)
						assert_lte(absf(dy), move.fall_safe_m, "%s: within a safe drop" % where)
					_:
						fail_test("%s: unknown how %s" % [where, how])


func test_chase_loops_close() -> void:
	for path: String in _block_files():
		var block: BlockRoutes = load(path)
		for route: Dictionary in block.routes:
			if String(route.kind) != "chase_loop":
				continue
			var wps: Array = route.waypoints
			var first: Vector3 = wps[0].pos
			var last: Vector3 = wps.back().pos
			assert_lte(Vector2(first.x, first.z).distance_to(Vector2(last.x, last.z)), CLOSE_ENOUGH_M,
				"%s/%s: the loop closes back near its start" % [block.block_id, route.name])


func test_every_block_has_hiding_spots() -> void:
	for path: String in _block_files():
		var block: BlockRoutes = load(path)
		assert_gt(block.hiding_spots.size(), 0, String(block.block_id))
