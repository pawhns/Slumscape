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


## A split plan's bath door: its centre this far from the end of the wall it is in.
const BATH_DOOR_END_M: float = 0.55


## opts: fz (living room depth, else from the tuning), bz (where the bedroom starts, else from the
## tuning), front_open_w (a wider opening from the living room to the kitchen), back_open_w (the
## bedroom's doorway left open at this width, no leaf: a parlor floor's pocket-door opening). The
## entry door sits on the u = 0 wall at entry_d, inside the living room.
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
	var fw: float = minf(float(opts.get("front_open_w", dw)), w - bw - 0.45)
	var back_open: bool = opts.has("back_open_w")
	var bk_w: float = minf(float(opts.get("back_open_w", dw)), w - kitchen_u - 0.3)
	var walls: Array[Dictionary] = [
		# living to kitchen: a cased opening at the bath side, the line you walk through the flat
		{"a": Vector2(0, fz), "b": Vector2(w, fz), "doors": [{"at": bw + 0.15 + fw * 0.5, "w": fw, "leaf": false}]},
		# kitchen to bedroom, a real door mid kitchen (or the parlor's wide opening)
		{"a": Vector2(0, bz), "b": Vector2(w, bz), "doors": [{"at": (kitchen_u + w) * 0.5, "w": bk_w, "leaf": not back_open}]},
		# the bathroom's side wall, door into the kitchen
		{"a": Vector2(bw, b0), "b": Vector2(bw, bz), "doors": [{"at": (bz - b0) * 0.5, "w": minf(dw, bz - b0 - 0.2), "leaf": true}]},
	]
	if b0 - fz > 0.01:
		walls.append({"a": Vector2(0, b0), "b": Vector2(bw, b0), "doors": []})
	return {"rooms": rooms, "walls": walls, "entry": {"at": entry_d, "w": t.entry_door_w_m}}


## A floor cut into two flats, as rooming-house conversions did: a front studio at the street
## windows (living room with a kitchen along its back, its own bathroom), entered through the hall
## bedroom from the landing (the caller hangs that door), and a rear flat reached down a private
## corridor beside the stair hall from the entry door at entry_d (kitchen and bathroom, bedroom
## across the back). ls is where the landing starts (the corridor's front end); fz and bz as for
## railroad. Room keys are unique per floor and "flat" says which flat a room is in (FlatRadiators
## heats each). The corridor has no template (nothing furnished).
static func split(w: float, depth: float, entry_d: float, ls: float, t: HouseInteriorTuning, opts: Dictionary = {}) -> Dictionary:
	var fz: float = float(opts.get("fz", clampf(depth * 0.36, t.front_room_m.x, t.front_room_m.y)))
	var bz: float = float(opts.get("bz", depth - clampf(depth * 0.3, t.back_room_min_m, 4.2)))
	bz = clampf(bz, fz + 1.8, depth - t.back_room_min_m)
	var pw: float = t.partition_m
	var cor: float = t.corridor_m
	var sp: float = clampf(fz + 0.6, fz, bz - 1.8)   # the line between the two flats
	var bw: float = minf(t.bath_m.x, w * 0.35)
	# front bath beside its kitchen, against the split wall: deeper than the kitchen, so a toilet and
	# a basin both clear its door; the living room stops at its front wall
	var fb_d: float = minf(maxf(t.front_bath_d_m, 1.5), sp - ls)
	var rb_d: float = minf(t.bath_m.y, bz - sp)      # rear bath, the other side of it
	var dw: float = t.door_w_m
	var cu: float = cor + pw * 0.5                    # the corridor wall's line
	var rooms: Array[Dictionary] = [
		{"key": "living", "flat": "front", "template": &"living_room", "rect": Rect2(cu, 0, w - cu, sp - maxf(1.5, fb_d))},
		{"key": "front_kitchen", "flat": "front", "template": &"kitchen", "rect": Rect2(cu, sp - 1.5, w - bw - cu - pw * 0.5, 1.5)},
		{"key": "front_bath", "flat": "front", "template": &"bathroom", "rect": Rect2(w - bw, sp - fb_d, bw, fb_d)},
		{"key": "corridor", "flat": "rear", "template": &"", "rect": Rect2(0, ls, cor, sp - ls)},
		{"key": "kitchen", "flat": "rear", "template": &"kitchen", "rect": Rect2(0, sp, w - bw - pw * 0.5, bz - sp)},
		{"key": "bath", "flat": "rear", "template": &"bathroom", "rect": Rect2(w - bw, sp, bw, rb_d)},
		{"key": "bedroom", "flat": "rear", "template": &"bedroom", "rect": Rect2(0, bz, w, depth - bz)},
	]
	var walls: Array[Dictionary] = [
		# the corridor: closed off from the front studio along its length and at its front end
		{"a": Vector2(0, ls), "b": Vector2(cu, ls), "doors": []},
		{"a": Vector2(cu, ls), "b": Vector2(cu, sp), "doors": []},
		# between the flats: the corridor runs on through into the rear kitchen
		{"a": Vector2(0, sp), "b": Vector2(w, sp), "doors": [{"at": cor * 0.5, "w": minf(dw, cor - 0.1), "leaf": false}]},
		# front bath (its door toward the kitchen's back end, as the rear bath's, leaving a wall to fit)
		{"a": Vector2(w - bw, sp - fb_d), "b": Vector2(w - bw, sp), "doors": [{"at": maxf(fb_d * 0.5, fb_d - BATH_DOOR_END_M), "w": minf(dw, fb_d - 0.2), "leaf": true}]},
		{"a": Vector2(w - bw, sp - fb_d), "b": Vector2(w, sp - fb_d), "doors": []},
		# rear bath, its door near the split line end: a narrow bath with a door mid-wall has no wall left
		# for a toilet outside the doorway's clearance
		{"a": Vector2(w - bw, sp), "b": Vector2(w - bw, sp + rb_d), "doors": [{"at": minf(rb_d * 0.5, BATH_DOOR_END_M), "w": minf(dw, rb_d - 0.2), "leaf": true}]},
		# rear kitchen to bedroom
		{"a": Vector2(0, bz), "b": Vector2(w, bz), "doors": [{"at": (w - bw) * 0.5, "w": dw, "leaf": true}]},
	]
	if sp + rb_d < bz - 0.01:
		walls.append({"a": Vector2(w - bw, sp + rb_d), "b": Vector2(w, sp + rb_d), "doors": []})
	return {"rooms": rooms, "walls": walls, "entry": {"at": entry_d, "w": t.entry_door_w_m}, "split": sp}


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
