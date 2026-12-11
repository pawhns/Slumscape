class_name ApartmentPlanner
extends RefCounted
## Lays out one floor-through apartment in a rectangle, the way New York walk-up flats run: the
## living room across the street windows, the kitchen in the middle with the bathroom beside the
## stair wall, the bedroom at the back. Rooms connect in a line (the "railroad" flat), so a
## visitor walks living room, kitchen, bedroom. Pure layout, no nodes, so it is unit tested.
##
## Plan space: u across the apartment from the entry wall (u = 0, where the door from the stair
## hall is) to w; d from the front (street) wall, d = 0, to the back wall, d = depth.
## Returns {rooms: [{key, template, rect: Rect2(u, d, du, dd)}], walls: [{a: Vector2, b: Vector2,
## doors: [{at, w, leaf}]}], entry: {at, w}}. A wall runs from a to b (u, d); a door's `at` is its
## centre measured from a.


## opts: fz (living room depth, else from the tuning), bz (where the bedroom starts, else from the
## tuning). The entry door sits on the u = 0 wall at entry_d, inside the living room.
static func railroad(w: float, depth: float, entry_d: float, t: HouseInteriorTuning, opts: Dictionary = {}) -> Dictionary:
	var fz: float = float(opts.get("fz", clampf(depth * 0.36, t.front_room_m.x, t.front_room_m.y)))
	var bz: float = float(opts.get("bz", depth - clampf(depth * 0.3, t.back_room_min_m, 4.2)))
	bz = clampf(bz, fz + 1.8, depth - t.back_room_min_m)
	var bw: float = minf(t.bath_m.x, w * 0.4)
	var bath_d: float = minf(t.bath_m.y, bz - fz)   # deep as it can be, never past the kitchen's front
	var b0: float = bz - bath_d
	var kitchen_u: float = bw + t.partition_m * 0.5
	var rooms: Array[Dictionary] = [
		{"key": "living", "template": &"living_room", "rect": Rect2(0, 0, w, fz)},
		{"key": "kitchen", "template": &"kitchen", "rect": Rect2(kitchen_u, fz, w - kitchen_u, bz - fz)},
		{"key": "bath", "template": &"bathroom", "rect": Rect2(0, b0, bw, bz - b0)},
		{"key": "bedroom", "template": &"bedroom", "rect": Rect2(0, bz, w, depth - bz)},
	]
	var dw: float = t.door_w_m
	var walls: Array[Dictionary] = [
		# living to kitchen: a cased opening at the bath side, the line you walk through the flat
		{"a": Vector2(0, fz), "b": Vector2(w, fz), "doors": [{"at": bw + 0.15 + dw * 0.5, "w": dw, "leaf": false}]},
		# kitchen to bedroom, a real door, mid kitchen
		{"a": Vector2(0, bz), "b": Vector2(w, bz), "doors": [{"at": (kitchen_u + w) * 0.5, "w": dw, "leaf": true}]},
		# the bathroom's side wall, door into the kitchen
		{"a": Vector2(bw, b0), "b": Vector2(bw, bz), "doors": [{"at": (bz - b0) * 0.5, "w": minf(dw, bz - b0 - 0.2), "leaf": true}]},
	]
	if b0 - fz > 0.01:
		walls.append({"a": Vector2(0, b0), "b": Vector2(bw, b0), "doors": []})
	return {"rooms": rooms, "walls": walls, "entry": {"at": entry_d, "w": t.entry_door_w_m}}


## Doorway clearances: a rect each side of every door, where no furniture may stand.
static func clearances(walls: Array, t: HouseInteriorTuning) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for wl: Dictionary in walls:
		var a: Vector2 = wl.a
		var b: Vector2 = wl.b
		var dir: Vector2 = (b - a).normalized()
		var n := Vector2(-dir.y, dir.x)
		for dr: Dictionary in wl.doors:
			var c: Vector2 = a + dir * float(dr.at)
			var half: Vector2 = dir * (float(dr.w) * 0.5 + 0.1)
			var p0: Vector2 = c - half - n * t.door_clear_m
			var p1: Vector2 = c + half + n * t.door_clear_m
			out.append(Rect2(p0, Vector2.ZERO).expand(p1))
	return out
