class_name RowhouseInterior
extends RefCounted
## One storey of a row house converted to walk-up flats, the way New York brownstones were cut up:
## a stair hall along the party wall on the front door's side, a switchback stair up through every
## floor (WalkupKit), and one floor-through apartment per storey (ApartmentPlanner) entered from the
## stair landing. Over the ground floor's entry hall each upper storey gets a small "hall bedroom"
## at the street windows, entered from the living room, as in the real conversions. The bedroom
## runs the full width behind the stair.
##
## Plan space (WalkupKit.Frame): u from the inner face of the door-side party wall across the
## house, d from the back face of the interior's front wall toward the back. Stair hall u 0 to
## core width, its wall just past that; the apartment beyond.

const TOP_RAIL_M: float = 0.05
const LINING_M: float = 0.005 ## wall lining inside a house body: its inner face is 1 cm past the plan's edge
const ROOF_GAP_M: float = 0.03 ## top ceiling stops this far under top_y, below the body's roof deck


## Builds storey i of levels (InteriorAssembler.floor_levels) as a unit node named
## "<house_id>_f<floor>": "shell" (walls, slabs, stairs, fixed furniture: one mesh), "rooms"
## (movable furniture), door hinges and a lamp. Everything in house space.
static func build_floor(house_id: StringName, house: Node3D, levels: Array[Dictionary], i: int, t: HouseInteriorTuning) -> Node3D:
	var lv: Dictionary = levels[i]
	var top_floor: bool = i == levels.size() - 1
	var unit_id := StringName("%s_f%d" % [house_id, lv.floor])
	var unit := Node3D.new()
	unit.name = String(unit_id)
	var g: Dictionary = geometry(house, levels, t)
	var f: WalkupKit.Frame = g.frame
	var y: float = lv.y
	var top: float = lv.ceil
	var cw: float = WalkupKit.core_width(t)
	var pw: float = t.partition_m
	var fz: float = g.fz
	var ls: float = fz - t.floor_landing_m
	var ce: float = g.ce
	var width: float = g.width
	var depth: float = g.depth
	var side: float = g.side
	var col: Color = InteriorAssembler.WALL_COLOR.lerp(Color(0.82, 0.78, 0.7), (hash(unit_id) % 100) / 100.0 * 0.6)
	var shell := ShellMesh.new()
	# slab, with the stairwell open above the storey below. With a house body (HouseMass) around it,
	# everything stays inside the body's inner faces: the body is the outside, the interior only
	# lines it, so no slab edge or wall face reaches the brick.
	var body: bool = house.has_meta("depth_m")
	var out: float = LINING_M if body else side   # how far walls and slabs reach past the plan's edges
	var sl: float = t.slab_m
	var d_front: float = -t.wall_m
	var d_back: float = depth + out
	var u0: float = -out
	var u1: float = width + out
	var cellar: bool = i == 0 and has_basement(house, levels, t)
	if i == 0 and not cellar:
		f.box(shell, u0, y - sl, d_front, u1, y, d_back, InteriorAssembler.FLOOR_COLOR)
	elif i == 0:   # open over the cellar stair, which runs down the inner lane
		var b0: float = t.lane_m + t.divider_m
		f.box(shell, u0, y - sl, d_front, u1, y, fz, InteriorAssembler.FLOOR_COLOR)
		f.box(shell, u0, y - sl, ce, u1, y, d_back, InteriorAssembler.FLOOR_COLOR)
		f.box(shell, u0, y - sl, fz, b0, y, ce, InteriorAssembler.FLOOR_COLOR)
		f.box(shell, cw, y - sl, fz, u1, y, ce, InteriorAssembler.FLOOR_COLOR)
	else:
		f.box(shell, u0, y - sl, d_front, u1, y, fz, InteriorAssembler.FLOOR_COLOR)
		f.box(shell, u0, y - sl, ce, u1, y, d_back, InteriorAssembler.FLOOR_COLOR)
		f.box(shell, cw, y - sl, fz, u1, y, ce, InteriorAssembler.FLOOR_COLOR)
	if top_floor:   # under the roof deck, which the body draws a hair below top_y
		var ct: float = top + sl - ROOF_GAP_M
		var hatch: Rect2 = _hatch_in_plan(house, f)
		if hatch.has_area():   # open under the roof hatch, with a fixed ladder up to it
			f.box(shell, u0, top, d_front, u1, ct, hatch.position.y, InteriorAssembler.CEILING_COLOR)
			f.box(shell, u0, top, hatch.end.y, u1, ct, d_back, InteriorAssembler.CEILING_COLOR)
			f.box(shell, u0, top, hatch.position.y, hatch.position.x, ct, hatch.end.y, InteriorAssembler.CEILING_COLOR)
			f.box(shell, hatch.end.x, top, hatch.position.y, u1, ct, hatch.end.y, InteriorAssembler.CEILING_COLOR)
			_hatch_ladder(shell, unit, f, hatch, y, float(house.get_meta("top_y", ct)) + RoofHatch.CURB_H, t)
		else:
			f.box(shell, u0, top, d_front, u1, ct, d_back, InteriorAssembler.CEILING_COLOR)
	# party walls and back wall (a lining inside a body, full walls without one), open at the body's
	# rear and side windows on this floor
	var outer: Dictionary = _body_holes(house, lv.floor)
	OuterLining.side(shell, f, outer, u0, 0.0, d_front, d_back, y, top, col)
	OuterLining.side(shell, f, outer, width, u1, d_front, d_back, y, top, col)
	OuterLining.back(shell, f, outer, 0.0, width, depth, d_back, y, top, col)
	OuterLining.fire_windows(unit, house, outer)
	var x0: float = -float(house.get_meta("width", 7.0)) * 0.5 + side
	var front_z: float = -t.facade_back_m
	InteriorAssembler.front_wall(shell, lv.holes, x0, x0 + width, y, top, front_z - t.wall_m * 0.5, t.wall_m, col)
	if not house.has_node("front_door"):
		for hole: Dictionary in lv.holes:
			if hole.door:   # the facade's leaf is one-sided: a house with no hung leaf gets a shut one's back
				var dh: float = minf(hole.top, top) - hole.bottom
				shell.add(Vector3(hole.w, dh, InteriorAssembler.DOOR_BACK_M), Vector3(hole.x, hole.bottom + dh * 0.5, front_z - t.wall_m * 0.5), InteriorAssembler.DOOR_COLOR)
	# the stair hall: divider between the flights, back wall, flights, the hall's wall with the
	# apartment's front door on the landing
	f.box(shell, t.lane_m, y, fz, t.lane_m + t.divider_m, top, fz + (g.m - 1) * t.tread_m, t.hall_color)
	WalkupKit.wall(shell, unit, f, Vector2(0, ce + pw * 0.5), Vector2(cw, ce + pw * 0.5), y, top, [], t.hall_color, t)
	if not top_floor:
		var storey: float = levels[i + 1].y - y
		WalkupKit.flights(shell, f, y, storey, g.m, fz, t, i == 0, i == 0 and not cellar)
	else:   # nothing climbs from the top floor: a rail across the open outer lane
		f.box(shell, 0, y, fz, t.lane_m, y + t.rail_h_m, fz + TOP_RAIL_M, t.stair_color)
	if cellar:   # the cellar door, across the inner lane under the flight up
		var b0: float = t.lane_m + t.divider_m
		WalkupKit.leaf(unit, f, Vector2(b0, fz), Vector2.RIGHT, t.lane_m, y, t, false).get_parent().name = "cellar_door"
	var entry_d: float = (ls + fz) * 0.5
	var hall_doors: Array = [{"at": entry_d, "w": t.entry_door_w_m, "leaf": true}]
	var rooms: Array = []
	var variant: StringName = plan_variant(house_id, house, levels, i, t)
	if i > 0:   # the hall bedroom over the entry, its door into the living room
		hall_doors.append({"at": ls * 0.5, "w": t.door_w_m, "leaf": true})
		if variant == &"split":   # the front studio is entered through it, from the landing's inner side
			var fd: Array = [{"at": split_door_u(t), "w": t.entry_door_w_m, "leaf": true}]
			WalkupKit.wall(shell, unit, f, Vector2(0, ls), Vector2(cw, ls), y, top, fd, t.hall_color, t, split_door_u(t))
		else:
			WalkupKit.wall(shell, unit, f, Vector2(0, ls), Vector2(cw, ls), y, top, [], t.hall_color, t)
		rooms.append({"key": "hall_room", "template": &"bedroom", "rect": Rect2(0, 0, cw, ls - pw * 0.5),
			"flat": "front" if variant == &"split" else ""})
	var hall_wall: Dictionary = {"a": Vector2(cw + pw * 0.5, 0), "b": Vector2(cw + pw * 0.5, ce), "doors": hall_doors}
	WalkupKit.wall(shell, unit, f, hall_wall.a, hall_wall.b, y, top, hall_doors, t.hall_color, t, entry_d)
	# the apartment
	var off: float = cw + pw
	var opts: Dictionary = {"fz": fz, "bz": ce + pw * 0.5}
	var raw: Dictionary
	if variant == &"split":
		raw = ApartmentPlanner.split(width - off, depth, entry_d, ls, t, opts)
	else:
		if variant == &"parlor":
			opts["front_open_w"] = t.parlor_open_m.x
			opts["back_open_w"] = t.parlor_open_m.y
		raw = ApartmentPlanner.railroad(width - off, depth, entry_d, t, opts)
	var plan: Dictionary = WalkupKit.shift_plan(raw, off)
	for wl: Dictionary in plan.walls:
		WalkupKit.wall(shell, unit, f, wl.a, wl.b, y, top, wl.doors, col, t)
	for room: Dictionary in plan.rooms:
		if room.key == "bedroom":   # runs on behind the stair hall to the party wall
			var r: Rect2 = room.rect
			room.rect = Rect2(0, r.position.y + pw * 0.5, r.end.x, r.size.y - pw * 0.5)
		rooms.append(room)
	var walls: Array = plan.walls.duplicate()
	walls.append(hall_wall)
	var clear: Array[Rect2] = ApartmentPlanner.clearances(walls, t)
	for r: Rect2 in OuterLining.fire_window_clearances(house, outer, f, depth, t.door_clear_m):
		clear.append(r)   # a way to the fire escape: nothing stands under its window
	var rooms_node := Node3D.new()
	rooms_node.name = "rooms"
	unit.add_child(rooms_node)
	WalkupKit.furnish(shell, rooms_node, f, unit_id, rooms, clear, y, t, {}, walls,
		OuterLining.window_spans(outer, f, y, width, depth), OuterLining.front_spans(lv.holes, f, y),
		OuterLining.rear_door_clearances(outer, f, depth, t.door_clear_m))
	# hall life: the entry's mailboxes and buzzer, a mat and number at the flat door, a landing bulb
	if i == 0:
		var flats: int = 0
		for k: int in levels.size():
			flats += 2 if plan_variant(house_id, house, levels, k, t) == &"split" else 1
		HallDressing.entry(shell, f, y, flats, ls, t, unit)
	HallDressing.flat_door(shell, f, cw + pw * 0.5, y, entry_d, t.entry_door_w_m, i * 2 + 1, t)
	if variant == &"split":
		HallDressing.mat(shell, f, split_door_u(t) - 0.36, ls + 0.06, split_door_u(t) + 0.36, ls + 0.5, y, i * 2 + 2, t)
	HallDressing.bulb(shell, unit, f, cw * 0.5, (ls + fz) * 0.5 if i > 0 else fz * 0.5, top, t)
	unit.add_child(shell.commit("shell"))
	var lamp := OmniLight3D.new()
	lamp.name = "lamp"
	lamp.position = f.p(off + (width - off) * 0.5, top - t.lamp_drop_m, fz * 0.5)
	lamp.light_color = t.lamp_color
	lamp.light_energy = t.lamp_energy
	lamp.omni_range = t.lamp_range_m
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = t.lamp_fade_begin_m
	lamp.distance_fade_length = 5.0
	unit.add_child(lamp)
	# frame and clearances too, so a study can map plan space to the house and check walk lines
	unit.set_meta("plan", {"rooms": rooms, "walls": walls, "fz": fz, "ce": ce, "variant": variant,
		"frame": [f.origin, f.u_dir, f.d_dir], "y": y, "clear": clear})
	return unit


## Where a split floor's front studio door sits on the landing's front wall: the inner side, so
## the outer side stays free for the roof ladder on the top floor.
static func split_door_u(t: HouseInteriorTuning) -> float:
	return WalkupKit.core_width(t) - t.entry_door_w_m * 0.5 - 0.1


## The roof hatch over the top landing's outer side, against the landing's front wall, in house x/z
## (z0 the most negative z). HouseAssembler hands this to the body (spec roof_hatch) for every
## house with a building id, before the body sets depth_m: depth comes in as an argument.
static func hatch_rect(house: Node3D, depth: float) -> Rect2:
	house.set_meta("depth_m", depth)
	var t: HouseInteriorTuning = load(InteriorAssembler.TUNING_PATH)
	var levels: Array[Dictionary] = InteriorAssembler.floor_levels(house, t)
	if levels.is_empty():
		return Rect2()
	var g: Dictionary = geometry(house, levels, t)
	var f: WalkupKit.Frame = g.frame
	var ls: float = g.fz - t.floor_landing_m
	var a: Vector3 = f.p(t.hatch_m.x, 0, ls + t.partition_m * 0.5 + 0.02)
	var b: Vector3 = f.p(t.hatch_m.x + t.hatch_m.y, 0, ls + t.partition_m * 0.5 + 0.02 + t.hatch_m.y)
	return Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z))


## The hatch the body actually cut (house meta roof_hatch, x/z) in plan u/d.
static func _hatch_in_plan(house: Node3D, f: WalkupKit.Frame) -> Rect2:
	var r: Rect2 = house.get_meta("roof_hatch", Rect2())
	if not r.has_area():
		return Rect2()
	var a: Vector3 = Vector3(r.position.x, 0, r.position.y) - f.origin
	var b: Vector3 = Vector3(r.end.x, 0, r.end.y) - f.origin
	var ua: float = a.dot(f.u_dir)
	var ub: float = b.dot(f.u_dir)
	var da: float = a.dot(f.d_dir)
	var db: float = b.dot(f.d_dir)
	return Rect2(minf(ua, ub), minf(da, db), absf(ub - ua), absf(db - da))


## A fixed steel ladder up the landing's front wall to the hatch: stiles and rungs drawn, a ladder
## volume to climb by. y1 is the top of the hatch's curb.
static func _hatch_ladder(shell: ShellMesh, unit: Node3D, f: WalkupKit.Frame, hatch: Rect2, y: float, y1: float, t: HouseInteriorTuning) -> void:
	var d: float = hatch.position.y + 0.15
	var w: float = minf(0.45, hatch.size.x - 0.2)
	var uc: float = hatch.get_center().x
	var iron := Color(0.22, 0.22, 0.24)
	for s: float in [-1.0, 1.0]:
		var su: float = uc + s * w * 0.5
		f.box(shell, su - 0.01, y, d - 0.03, su + 0.01, y1 + 0.9, d + 0.03, iron, false)
		f.box(shell, su - 0.01, y + 1.4, hatch.position.y - 0.05, su + 0.01, y + 1.43, d, iron, false)   # wall bracket
	var r: float = y + 0.3
	while r < y1 - 0.05:
		f.box(shell, uc - w * 0.5, r - 0.012, d - 0.012, uc + w * 0.5, r + 0.012, d + 0.012, iron, false)
		r += 0.3
	var area := VolumeArea.new()
	area.kind = &"ladder"
	area.name = "roof_ladder"
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w + 0.1, y1 - y + 0.6, 0.7)
	cs.shape = sh
	area.add_child(cs)
	area.position = f.p(uc, (y + y1) * 0.5 + 0.3, d + 0.25)
	unit.add_child(area)


## The body's rear and side openings on facade floor fl (house meta mass_anchors), each as
## {o, w, h, kind}: what the lining has to leave open.
static func _body_holes(house: Node3D, fl: int) -> Dictionary:
	var out: Dictionary = {"rear": [], "side": []}
	for a: Dictionary in house.get_meta("mass_anchors", []):
		if int(a.floor) != fl:
			continue
		out[a.level].append(a)
	return out


## How storey i is cut up, the same every time for this house: a stoop house's parlor floor may
## stay a double parlor (wide openings, no leaf to the back room); an upper floor may be split into
## a front studio and a rear flat; otherwise one railroad flat.
static func plan_variant(house_id: StringName, house: Node3D, levels: Array[Dictionary], i: int, t: HouseInteriorTuning) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:plan:%d" % [house_id, i])
	var roll: float = rng.randf()
	if i == 0:
		return &"parlor" if has_basement(house, levels, t) and roll < t.parlor_chance else &"railroad"
	return &"split" if roll < t.split_chance else &"railroad"


## Where everything goes in this house: the plan frame (stair side = the front door's side), the
## inside width and depth, how many steps a flight has (sized by the tallest storey) and where the
## flights start (fz) and the stair hall ends (ce), leaving the bedroom its minimum depth.
static func geometry(house: Node3D, levels: Array[Dictionary], t: HouseInteriorTuning) -> Dictionary:
	var side: float = InteriorAssembler.side_wall(house, t)
	var w: float = float(house.get_meta("width", 7.0))
	var door_x: float = -1.0
	for a: Dictionary in house.get_meta("anchors", []):
		if a.kind == "door" and a.level == "ground":
			door_x = (a.o as Vector3).x
	var d0: float = -t.facade_back_m - t.wall_m   # house z of plan d = 0
	var frame: WalkupKit.Frame
	if door_x <= 0.0:
		frame = WalkupKit.Frame.new(Vector3(-w * 0.5 + side, 0, d0), Vector3.RIGHT, Vector3.FORWARD)
	else:
		frame = WalkupKit.Frame.new(Vector3(w * 0.5 - side, 0, d0), Vector3.LEFT, Vector3.FORWARD)
	var depth: float = InteriorAssembler.inner_depth(house, t) - side
	var tallest: float = 0.0
	for i: int in levels.size() - 1:
		tallest = maxf(tallest, levels[i + 1].y - levels[i].y)
	var m: int = WalkupKit.flight_steps(maxf(tallest, 2.8), t)
	var length: float = WalkupKit.core_length(m, t)
	var fz: float = clampf(depth - length - t.back_room_min_m, t.floor_landing_m + 2.0, t.front_room_m.y)
	return {"frame": frame, "side": side, "width": w - side * 2.0, "depth": depth, "m": m, "fz": fz, "ce": fz + length}


## Stoop houses (parlor floor raised well above grade, front basement windows) have a cellar.
static func has_basement(house: Node3D, levels: Array[Dictionary], t: HouseInteriorTuning) -> bool:
	if levels.is_empty() or levels[0].y < t.basement_min_parlor_m:
		return false
	return house.get_meta("anchors", []).any(func(a: Dictionary) -> bool: return a.kind == "basement")


## The cellar under a stoop house: one open room under the whole house, the front wall open at the
## basement windows, reached by a straight flight down the stair hall's inner lane from the parlor
## floor (behind a door under the main stair). Unit "<house_id>_cellar".
static func build_cellar(house_id: StringName, house: Node3D, levels: Array[Dictionary], t: HouseInteriorTuning) -> Node3D:
	var g: Dictionary = geometry(house, levels, t)
	var f: WalkupKit.Frame = g.frame
	var y0: float = levels[0].y
	var yb: float = y0 - t.basement_storey_m
	var top: float = y0 - t.slab_m
	var unit_id := StringName("%s_cellar" % house_id)
	var unit := Node3D.new()
	unit.name = String(unit_id)
	var shell := ShellMesh.new()
	var body: bool = house.has_meta("depth_m")
	var out: float = LINING_M if body else g.side
	var width: float = g.width
	var depth: float = g.depth
	var col := Color(0.55, 0.52, 0.48)   # whitewashed brick gone grey
	f.box(shell, -out, yb - t.slab_m, -t.wall_m, width + out, yb, depth + out, Color(0.4, 0.39, 0.37))
	f.box(shell, -out, yb, -t.wall_m, 0, top, depth + out, col)
	f.box(shell, width, yb, -t.wall_m, width + out, top, depth + out, col)
	f.box(shell, 0, yb, depth, width, top, depth + out, col)
	var holes: Array = []
	for a: Dictionary in house.get_meta("anchors", []):
		if a.kind == "basement":
			var b: float = (a.o as Vector3).y
			holes.append({"x": (a.o as Vector3).x, "w": float(a.w), "bottom": b, "top": b + float(a.h), "door": false})
	var x0: float = -float(house.get_meta("width", 7.0)) * 0.5 + g.side
	InteriorAssembler.front_wall(shell, holes, x0, x0 + width, yb, top, -t.facade_back_m - t.wall_m * 0.5, t.wall_m, col)
	var end_d: float = WalkupKit.flight_down(shell, f, y0, t.basement_storey_m, g.fz, t)
	# the stairwell's sides down here: the divider carried down, and the lane's outer wall
	var b0: float = t.lane_m + t.divider_m
	f.box(shell, t.lane_m, yb, g.fz, b0, top, end_d, t.hall_color)
	f.box(shell, WalkupKit.core_width(t), yb, g.fz, WalkupKit.core_width(t) + t.partition_m, top, end_d, t.hall_color)
	# what a cellar holds: the boiler, the oil tank, a workbench, storage bins
	var c_iron := Color(0.25, 0.24, 0.23)
	f.box(shell, width - 1.6, yb, depth - 1.4, width - 0.4, yb + 1.6, depth - 0.3, c_iron)        # boiler
	f.box(shell, width - 2.9, yb, depth - 1.1, width - 1.9, yb + 1.2, depth - 0.3, Color(0.35, 0.4, 0.33))  # oil tank
	f.box(shell, width - 0.7, yb, 1.2, width - 0.1, yb + 0.9, 3.0, Color(0.45, 0.35, 0.25))      # workbench
	f.box(shell, 0.1, yb, end_d + 1.2, 1.0, yb + 1.0, end_d + 2.4, Color(0.5, 0.42, 0.3))       # storage bins
	unit.add_child(shell.commit("shell"))
	var rooms := Node3D.new()
	rooms.name = "rooms"
	unit.add_child(rooms)
	var bulb := OmniLight3D.new()   # one bare bulb at the stair foot
	bulb.name = "lamp"
	bulb.position = f.p(b0 + 0.5, top - 0.3, end_d + 0.8)
	bulb.light_color = Color(1.0, 0.85, 0.6)
	bulb.light_energy = 0.9
	bulb.omni_range = 5.0
	unit.add_child(bulb)
	unit.set_meta("plan", {"rooms": [{"key": "cellar", "rect": Rect2(0, 0, width, depth)}], "walls": [], "fz": g.fz, "ce": g.ce})
	return unit
