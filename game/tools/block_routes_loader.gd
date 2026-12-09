class_name BlockRoutesLoader
extends RefCounted
## Phase 3B pass 2d: loads the starter blocks' hand-placed route-kit pieces
## (game/scenes/world/blocks/*.tres, scripts/util/defs/block_routes.gd) into a RoutePlacer, so
## tools/build_world.gd builds them the same way as the seeded route kit (same geometry, colliders,
## nav carving, ladders). Kept out of build_world.gd (already ~790 lines) per the task's own limit.
##
## Grounding fix (coordinator review, 2026-12-08): a fire escape's position in the data was a
## design sketch, not a built wall -- one landed inside the Carver Arms, another had no building
## within 12 m. Every fire_escape kit piece now resolves to the nearest REAL rowhouse back wall
## RoutePlacer.register_back() found in build_world.gd's pre-pass (real base, normal, floors,
## height); its own yaw/floors/length_m are dropped, not trusted. Every other piece's yaw now lines
## up with that same nearest wall's "along" direction instead of a blanket angle in the data.

const RoutePlacer = preload("res://tools/route_placer.gd")
const WorldBuildTuning = preload("res://scripts/util/defs/world_build_tuning.gd")
const BLOCKS_DIR: String = "res://scenes/world/blocks"
const MAX_WALL_SNAP_M: float = 25.0 ## a yaw/fire-escape resolution further than this from its pos is a data bug, not a wall


static func load_all() -> Array[BlockRoutes]:
	var out: Array[BlockRoutes] = []
	var dir := DirAccess.open(BLOCKS_DIR)
	if dir == null:
		return out
	for f: String in dir.get_files():
		if f.ends_with(".tres"):
			out.append(load(BLOCKS_DIR + "/" + f) as BlockRoutes)
	return out


## Feeds every block's kit_pieces into the route placer as guaranteed placements, now grounded in
## RoutePlacer.all_backs (populated by build_world.gd's pre-pass). Returns what each piece resolved
## to (block_id -> Array of {kind, pos, lot_id, base, normal, height_m, floors}), written to
## data/world/block_routes_resolved.json so tools/block_routes_check.gd can verify waypoints
## against the SAME real walls, not re-derive them.
static func place_all(route: RoutePlacer, world_tuning: WorldBuildTuning) -> Dictionary:
	var resolved: Dictionary = {}
	for block: BlockRoutes in load_all():
		var pieces: Array = []
		for piece: Dictionary in block.kit_pieces:
			var built: Dictionary = _build_item(piece, route, world_tuning)
			if built.is_empty():
				printerr("block_routes_loader: %s kit piece %s at %s had no nearby wall to ground on" %
					[String(block.block_id), piece.kind, piece.pos])
				continue
			route.place_fixed(built.item)
			pieces.append(built.record)
		resolved[String(block.block_id)] = pieces
	return resolved


## yaw_deg in the data is gone: every piece's facing now comes from the nearest real back wall
## within MAX_WALL_SNAP_M (its "along" direction), or +X (yaw 0, free-standing) if none is that
## close. fire_escape additionally drops floors/length_m from the data and uses the wall's own
## base/normal/floors/height_m outright -- it IS that wall's fire escape, not a piece near it.
static func _build_item(piece: Dictionary, route: RoutePlacer, world_tuning: WorldBuildTuning) -> Dictionary:
	var pos: Vector3 = piece.get("pos", Vector3.ZERO)
	var near: Dictionary = route.nearest_back(pos)
	var has_wall: bool = not near.is_empty() and Vector2(near.base.x, near.base.z).distance_to(Vector2(pos.x, pos.z)) <= MAX_WALL_SNAP_M

	if String(piece.kind) == "fire_escape":
		if not has_wall:
			return {}
		var item: Dictionary = {"kind": "fire_escape", "base": near.base, "normal": near.normal, "along": near.along,
			"basis": Basis(near.along, Vector3.UP, near.normal), "bay_w": minf(near.length_m, 3.0),
			"height_m": near.height_m, "floors": near.floors,
			"ground_floor_h": world_tuning.ground_floor_h, "upper_floor_h": world_tuning.upper_floor_h}
		var record: Dictionary = {"kind": "fire_escape", "lot_id": near.lot_id, "base": _v3(near.base),
			"normal": _v3(near.normal), "height_m": near.height_m, "floors": near.floors}
		return {"item": item, "record": record}

	var along: Vector3 = near.along if has_wall else Vector3.RIGHT
	var normal: Vector3 = near.normal if has_wall else Vector3.FORWARD
	var basis := Basis(along, Vector3.UP, normal)
	var item: Dictionary
	match String(piece.kind):
		"fence":
			item = {"kind": "fence", "base": pos, "basis": basis, "along": along,
				"length": float(piece.get("length_m", 3.0)), "gap": bool(piece.get("gap", true))}
		_: # dumpster, trash_can, ac_unit, pallet: a plain box, built from its own kit size
			item = {"kind": String(piece.kind), "pos": pos, "basis": basis}
	var record: Dictionary = {"kind": String(piece.kind), "pos": _v3(pos), "yaw_deg": rad_to_deg(atan2(along.z, along.x)),
		"snapped_to": (near.lot_id if has_wall else "")}
	return {"item": item, "record": record}


static func _v3(v: Vector3) -> Dictionary:
	return {"x": v.x, "y": v.y, "z": v.z}
