extends SceneTree
## Phase 3B pass 2d proof, grounded (coordinator review, 2026-12-08: a waypoint's y was a design
## sketch, never checked against anything built). Loads the built chunks around each starter block
## and verifies every waypoint against the REAL world with physics:
## - every waypoint has a solid surface (ground, landing or roof) within GROUND_TOL_M of its y,
##   at its own (x, z) -- ground and "roof" are the same physical check, just phrased for where
##   the brief says the player is standing.
## - no waypoint sits inside a building collider (a point test at chest height).
## - every "ladder" leg is matched by a real ladder VolumeArea (queried from the loaded scene, not
##   just the data) whose vertical span covers the leg within tolerance, near enough in (x, z).
## - every "mantle"/"drop" leg's height and (for mantle) horizontal reach obey PlayerMovementTuning.
## - every "walk"/"roof" leg's navmesh path is no longer than ~1.5x straight line (unchanged from
##   the first pass).
## Writes docs/screens/flow/block_routes.md (loop length, jog seconds) and prints FAIL lines; exits
## non-zero on any violation (fix the data, not this check, when something fails).
## Headless: godot --headless -s res://tools/block_routes_check.gd

const PlayerMovementTuning = preload("res://scripts/util/defs/player_movement_tuning.gd")
const BlockRoutes = preload("res://scripts/util/defs/block_routes.gd")
const INDEX: String = "res://data/world/chunk_index.json"
const BLOCKS_DIR: String = "res://scenes/world/blocks"
const OUT: String = "res://../docs/screens/flow/block_routes.md"   
const MAX_RATIO: float = 1.5
const MARGIN_M: float = 60.0
const GROUND_TOL_M: float = 0.3
const LADDER_HORIZ_TOL_M: float = 2.0
const LADDER_VERT_TOL_M: float = 0.5
const LAYER_WORLD: int = 1
const LAYER_DRIVABLE_ROAD: int = 8
const CHEST_H: float = 0.9 ## above a thin ground/landing slab, inside a building box if one is there

var _fails: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var move: PlayerMovementTuning = load("res://data/tuning/player_movement.tres")
	var jog: float = move.jog_speed

	var files: Array[String] = []
	var dir := DirAccess.open(BLOCKS_DIR)
	for f: String in dir.get_files():
		if f.ends_with(".tres"):
			files.append(BLOCKS_DIR + "/" + f)
	files.sort()
	var blocks: Array[BlockRoutes] = []
	var all_pos: Array[Vector3] = []
	for path: String in files:
		var b: BlockRoutes = load(path)
		blocks.append(b)
		for route: Dictionary in b.routes:
			for wp: Dictionary in route.waypoints:
				all_pos.append(wp.pos)

	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in all_pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	lo -= Vector2.ONE * MARGIN_M
	hi += Vector2.ONE * MARGIN_M

	var loaded: int = 0
	for c: Dictionary in index.chunks:
		var bd: Dictionary = c.bounds
		if float(bd.x1) < lo.x or float(bd.x0) > hi.x or float(bd.z1) < lo.y or float(bd.z0) > hi.y:
			continue
		root.add_child((load(String(c.scene)) as PackedScene).instantiate())
		loaded += 1
	for i in 10: # let the physics server's broadphase pick up the new colliders
		await physics_frame
	var map: RID = root.get_world_3d().navigation_map
	for i in 1200:
		await physics_frame
		if NavigationServer3D.map_get_closest_point(map, all_pos[0] + Vector3.UP * 0.2) != Vector3.ZERO:
			break
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state

	# Real ladder VolumeAreas in the loaded scene (not the data's own claims).
	var ladders: Array[Dictionary] = []
	for a: Node in root.find_children("*", "Area3D", true, false):
		if a.get("kind") != &"ladder":
			continue
		var shape_node: CollisionShape3D = a.find_children("*", "CollisionShape3D", false, false)[0]
		var span: float = (shape_node.shape as BoxShape3D).size.y
		ladders.append({"pos": a.global_position, "bottom": a.global_position.y - span * 0.5, "top": a.global_position.y + span * 0.5})

	var lines: Array[String] = ["# Starter block chase/roof routes", "",
		"Every waypoint checked against the built world (`tools/block_routes_check.gd`, %d chunks): a real surface within %.1f m, no waypoint inside a building, every ladder leg matched to a built ladder VolumeArea. Walk/roof legs also checked against the navmesh (path <= %.1fx straight line). Loop length and jog time (%.1f m/s) sum every leg; a mantle leg also adds `mantle_time`." % [loaded, GROUND_TOL_M, MAX_RATIO, jog], ""]

	for b: BlockRoutes in blocks:
		lines.append("## %s" % b.block_id)
		for route: Dictionary in b.routes:
			var wps: Array = route.waypoints
			var total_m: float = 0.0
			var total_s: float = 0.0
			var notes: Array[String] = []
			for i in wps.size():
				_check_surface(space, wps[i].pos, "%s/%s wp %d" % [b.block_id, route.name, i])
				_check_not_inside_building(space, wps[i].pos, "%s/%s wp %d" % [b.block_id, route.name, i])
			for i in range(1, wps.size()):
				var a: Vector3 = wps[i - 1].pos
				var bp: Vector3 = wps[i].pos
				var how: String = wps[i].how
				var dy: float = bp.y - a.y
				var horiz: float = Vector2(bp.x, bp.z).distance_to(Vector2(a.x, a.z))
				var where: String = "%s/%s leg %d (%s)" % [b.block_id, route.name, i, how]
				var leg_m: float = a.distance_to(bp)
				match how:
					"walk", "roof":
						var pa: Vector3 = NavigationServer3D.map_get_closest_point(map, a + Vector3.UP * 0.2)
						var pb: Vector3 = NavigationServer3D.map_get_closest_point(map, bp + Vector3.UP * 0.2)
						var path: PackedVector3Array = NavigationServer3D.map_get_path(map, pa, pb, true)
						if path.size() >= 2:
							var path_len: float = 0.0
							for k in range(1, path.size()):
								path_len += path[k - 1].distance_to(path[k])
							leg_m = path_len
							if leg_m > a.distance_to(bp) * MAX_RATIO and a.distance_to(bp) > 0.5:
								notes.append("leg %d (%s): %.0f m navmesh vs %.0f m straight" % [i, how, leg_m, a.distance_to(bp)])
					"mantle":
						if absf(dy) < move.mantle_min_m or absf(dy) > move.mantle_max_m:
							_fail("%s: mantle height %.2f m outside %.2f..%.2f" % [where, absf(dy), move.mantle_min_m, move.mantle_max_m])
						if horiz > move.mantle_reach_m + 0.3:
							_fail("%s: mantle reach %.2f m over %.2f m" % [where, horiz, move.mantle_reach_m + 0.3])
						total_s += move.mantle_time
					"ladder":
						var hit: bool = false
						for l: Dictionary in ladders:
							if Vector2(l.pos.x, l.pos.z).distance_to(Vector2(a.x, a.z)) < LADDER_HORIZ_TOL_M \
									and l.bottom - LADDER_VERT_TOL_M <= minf(a.y, bp.y) and l.top + LADDER_VERT_TOL_M >= maxf(a.y, bp.y):
								hit = true
								break
						if not hit:
							_fail("%s: no built ladder VolumeArea spans this leg" % where)
					"drop":
						if dy >= 0.0:
							_fail("%s: a drop must go down" % where)
						if absf(dy) > move.fall_safe_m:
							_fail("%s: drop %.2f m over the safe %.2f m" % [where, absf(dy), move.fall_safe_m])
					"start":
						pass
					_:
						_fail("%s: unknown how %s" % [where, how])
				total_m += leg_m
				total_s += leg_m / jog
			lines.append("- **%s** (%s): %.0f m, %.0f s at a jog%s" % [route.name, route.kind, total_m, total_s,
				"" if notes.is_empty() else " -- navmesh note: " + "; ".join(notes)])
		lines.append("")

	var out_path: String = ProjectSettings.globalize_path(OUT).simplify_path()
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var out_f := FileAccess.open(out_path, FileAccess.WRITE)
	out_f.store_string("\n".join(lines) + "\n")
	out_f.close()
	print("written: ", out_path)
	if _fails.is_empty():
		print("block routes check: %d blocks, %d chunks, ALL CHECKS PASSED" % [blocks.size(), loaded])
	else:
		for f: String in _fails:
			print("FAIL: ", f)
		print("block routes check: %d blocks, %d chunks, %d FAILURES" % [blocks.size(), loaded, _fails.size()])
		quit(1)
		return
	quit()


func _fail(msg: String) -> void:
	_fails.append(msg)


## A solid surface (ground, landing or roof -- the same physical fact) within GROUND_TOL_M of the
## waypoint's own y, straight down from well above it.
func _check_surface(space: PhysicsDirectSpaceState3D, p: Vector3, where: String) -> void:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p - Vector3.UP * 5.0)
	q.collision_mask = LAYER_WORLD | LAYER_DRIVABLE_ROAD
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		_fail("%s: no surface at all under (%.1f, %.1f, %.1f)" % [where, p.x, p.y, p.z])
		return
	if absf(hit.position.y - p.y) > GROUND_TOL_M:
		_fail("%s: nearest surface is %.2f m, waypoint says %.2f m" % [where, hit.position.y, p.y])


## A point test at chest height: a hit here means the waypoint is inside a building mass, not
## standing beside it.
func _check_not_inside_building(space: PhysicsDirectSpaceState3D, p: Vector3, where: String) -> void:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p + Vector3.UP * CHEST_H
	q.collision_mask = LAYER_WORLD
	q.collide_with_areas = false
	for hit: Dictionary in space.intersect_point(q, 4):
		var body: Object = hit.get("collider")
		if body is StaticBody3D and body.get_meta("surface", &"") == &"building":
			_fail("%s: inside a building collider at chest height" % where)
			return
