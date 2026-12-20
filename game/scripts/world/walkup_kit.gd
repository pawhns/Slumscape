class_name WalkupKit
extends RefCounted
## The pieces a walk-up's interior is built from, shared by row houses (InteriorAssembler) and the
## Carver Arms: switchback stairs, partition walls with doorways and hinged doors, and furniture
## placed from room templates. Everything is placed through a Frame, the plan's u (across) and d
## (back from the street) axes in the building's space, so one layout serves mirrored houses and
## both halves of the Carver Arms.
##
## A storey's stair (tuning "Stairs and halls"): flight A climbs the outer lane (u 0 to lane) from
## the floor landing at d = fz to a half landing at the back; flight B returns up the inner lane to
## the next floor at d = fz. A solid divider runs between the lanes. Steps are drawn; each flight
## collides as one ramp through its nosings.


class Frame:
	var origin: Vector3
	var u_dir: Vector3
	var d_dir: Vector3

	func _init(o: Vector3, u: Vector3, d: Vector3) -> void:
		origin = o
		u_dir = u
		d_dir = d

	func p(u: float, y: float, d: float) -> Vector3:
		return origin + u_dir * u + d_dir * d + Vector3.UP * y

	## A frame whose u = 0 sits at this one's u = du (same directions).
	func shifted(du: float) -> Frame:
		return Frame.new(p(du, 0.0, 0.0), u_dir, d_dir)

	func box(shell: ShellMesh, u0: float, y0: float, d0: float, u1: float, y1: float, d1: float, color: Color, collide: bool = true) -> void:
		shell.add_span(p(u0, y0, d0), p(u1, y1, d1), color, collide)


## Steps per flight (two flights a storey) so no riser in the tallest storey passes the tuning.
static func flight_steps(tallest_storey: float, t: HouseInteriorTuning) -> int:
	return maxi(2, ceili(tallest_storey / (2.0 * t.riser_max_m) - 0.0001))


## Front of the flights (fz) to the back of the half landing.
static func core_length(m: int, t: HouseInteriorTuning) -> float:
	return (m - 1) * t.tread_m + t.half_landing_m


static func core_width(t: HouseInteriorTuning) -> float:
	return t.lane_m * 2.0 + t.divider_m


## One storey's two flights and half landing, from floor y up `storey` metres. solid: steps go
## down to y (a ground floor, nothing below); otherwise each step is a thick block (a sawtooth soffit).
static func flights(shell: ShellMesh, f: Frame, y: float, storey: float, m: int, fz: float, t: HouseInteriorTuning, solid: bool, solid_b: bool = solid) -> void:
	var r: float = storey / (2.0 * m)
	var tr: float = t.tread_m
	var a0: float = 0.0
	var a1: float = t.lane_m
	var b0: float = t.lane_m + t.divider_m
	var b1: float = b0 + t.lane_m
	var c: Color = t.stair_color
	for i: int in range(1, m):   # flight A, up the outer lane toward the back
		var top: float = y + i * r
		f.box(shell, a0, y if solid else top - r - 0.15, fz + (i - 1) * tr, a1, top, fz + i * tr, c, false)
	var hl: float = y + m * r   # half landing, both lanes
	f.box(shell, a0, hl - 0.2, fz + (m - 1) * tr, b1, hl, fz + core_length(m, t), c)
	for j: int in range(1, m):   # flight B, up the inner lane toward the front
		var top: float = hl + j * r
		f.box(shell, b0, y if solid_b else top - r - 0.15, fz + (m - 1 - j) * tr, b1, top, fz + (m - j) * tr, c, false)
	var mid_a: float = (a0 + a1) * 0.5
	var mid_b: float = (b0 + b1) * 0.5
	shell.ramp(f.p(mid_a, y, fz - tr), f.p(mid_a, hl, fz + (m - 1) * tr), t.lane_m)
	shell.ramp(f.p(mid_b, hl, fz + m * tr), f.p(mid_b, y + storey, fz), t.lane_m)


## A partition along a to b (plan points, axis-aligned) from y to top, with doorways. A door with
## leaf true gets a hinged Door; entry (true for an apartment's own front door) makes it a locked,
## solid one. Leaves go under `parent`.
static func wall(shell: ShellMesh, parent: Node3D, f: Frame, a: Vector2, b: Vector2, y: float, top: float, doors: Array,
		color: Color, t: HouseInteriorTuning, entry_at: float = -1.0) -> void:
	var length: float = a.distance_to(b)
	var dir: Vector2 = (b - a) / maxf(length, 0.0001)
	var n := Vector2(-dir.y, dir.x) * t.partition_m * 0.5
	var cuts: Array = []
	for dr: Dictionary in doors:
		cuts.append([float(dr.at) - float(dr.w) * 0.5, float(dr.at) + float(dr.w) * 0.5, dr])
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var s: float = 0.0
	for cut: Array in cuts:
		_seg(shell, f, a + dir * s - n, a + dir * cut[0] + n, y, top, color)
		_seg(shell, f, a + dir * cut[0] - n, a + dir * cut[1] + n, y + t.door_h_m, top, color)   # lintel
		var dr: Dictionary = cut[2]
		if dr.get("leaf", false):
			var entry: bool = absf(float(dr.at) - entry_at) < 0.001
			leaf(parent, f, a + dir * cut[0], dir, float(dr.w), y, t, entry)
		s = cut[1]
	_seg(shell, f, a + dir * s - n, b + n, y, top, color)


static func _seg(shell: ShellMesh, f: Frame, p0: Vector2, p1: Vector2, y0: float, y1: float, color: Color) -> void:
	var span: Vector2 = (p1 - p0).abs()
	if y1 - y0 < 0.01 or span.x < 0.01 or span.y < 0.01:
		return
	f.box(shell, p0.x, y0, p0.y, p1.x, y1, p1.y, color)


## A hinged leaf in a doorway: hinge at plan point h, the leaf along plan direction dir, w wide.
static func leaf(parent: Node3D, f: Frame, h: Vector2, dir: Vector2, w: float, y: float, t: HouseInteriorTuning, entry: bool) -> Door:
	var hinge := Node3D.new()
	hinge.name = "door_%d" % parent.get_child_count()
	var p0: Vector3 = f.p(h.x, y, h.y)
	var along: Vector3 = f.p(h.x + dir.x, y, h.y + dir.y) - p0
	var yaw: float = atan2(-along.z, along.x)
	hinge.position = p0
	parent.add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(w * 0.5, (t.door_h_m - 0.03) * 0.5, 0)
	hinge.add_child(slab)
	InteriorAssembler._attach_box(slab, Vector3(w - 0.02, t.door_h_m - 0.03, 0.04),
		Color(0.32, 0.22, 0.14) if entry else Color(0.78, 0.74, 0.66))
	var d := Door.new()
	d.state = &"locked" if entry else &"closed"
	d.material = &"solid" if entry else &"hollow"
	d.closed_angle_deg = rad_to_deg(yaw)
	d.open_angle_deg = rad_to_deg(yaw) + 95.0
	d.ajar_angle_deg = rad_to_deg(yaw) + 18.0
	d.position = Vector3(w - 0.09, 1.0, 0.05)
	hinge.add_child(d)
	hinge.rotation.y = yaw
	return d


## Furniture from each room's template, kept inside its room and out of every doorway's clearance.
## Fixed pieces go into the shell's mesh; movable ones are RigidBodies under `rooms_node`, named
## "<unit>__<room>__<piece>" so their state saves per unit. rooms: planner rooms in this frame's
## plan space. overrides: room key -> furniture list (hero units), same shape as a template's.
## walls: the planner's walls (so fitted runs sit on the wall faces), windows: [{rect, sill}] in plan
## space that tall pieces keep out of. shut_doors: plan rects in front of the body's shut back doors
## (OuterLining.rear_door_clearances); nightstands keep out of them (beds and fitted runs predate them).
static func furnish(shell: ShellMesh, rooms_node: Node3D, f: Frame, unit_id: StringName, rooms: Array, clear: Array[Rect2],
		y: float, t: HouseInteriorTuning, overrides: Dictionary = {}, walls: Array = [], windows: Array = [],
		front_windows: Array = [], shut_doors: Array[Rect2] = []) -> void:
	var inset: float = t.partition_m * 0.5 + 0.05
	var bounds: Rect2 = (rooms[0].rect as Rect2) if not rooms.is_empty() else Rect2()
	for room: Dictionary in rooms:   # the flat's outline: an edge on it is an outer wall
		bounds = bounds.merge(room.rect)
	var heat := FlatRadiators.new()   # every flat ends up with a radiator, if not in its kitchen then elsewhere
	for room: Dictionary in rooms:
		var r: Rect2 = room.rect
		if room.get("template", &"") == &"" and not overrides.has(room.key):
			continue   # a corridor: nothing stands in it
		var pieces: Array = overrides.get(room.key, [])
		if pieces.is_empty() and not overrides.has(room.key):
			var tpl: RoomTemplate = load(InteriorAssembler.TEMPLATE_DIR + String(room.template) + ".tres")
			pieces = tpl.furniture
		var taken: Array[Rect2] = clear.duplicate()   # doorways, then each piece placed
		var solid: Array[Rect2] = []   # what stands in a walk line: fitted runs, tables, chairs
		var doors: Array[Vector2] = DiningSet.doors_of(r, clear)
		var aisles: Array[Rect2] = []   # the floor in front of a fitted run
		var beside: Dictionary = {}   # piece name -> {rect, front}: what a later piece stands beside (a bed)
		heat.note(room, taken, solid, doors)   # the lists are shared: finish() sees every piece placed
		for fp: Dictionary in pieces:
			if fp.has("run"):   # fitted pieces in a row on one wall (a kitchen), FixtureRun
				var rw: Array = FixtureRun.walls_of(r, walls, bounds, t.partition_m * 0.5)
				for pl: Dictionary in FixtureRun.place(rw, fp["run"], taken, windows):
					var pc: Dictionary = pl.piece
					var n: Node3D = _piece_facing(String(pc["scene"]), f, pl.u, y, pl.d, pl.front,
						"%s__%s__%s" % [unit_id, room.key, pc["name"]])
					if pc.get("tint", &"") == &"china" and n.has_method("set_tint"):   # the flat's bath enamel
						n.call("set_tint", household_china(unit_id, t))
					rooms_node.add_child(n)
					solid.append(pl.rect)
					if float(fp.get("aisle", 0.0)) > 0.0:   # a table keeps out of the floor you work on
						aisles.append(DiningSet.ahead(pl.rect, pl.front, float(fp["aisle"])))
				continue
			if fp.has("dining"):   # a table and its chairs, DiningSet, in the flat's dinette colour
				var spec: Dictionary = fp["dining"]
				var dinette: Color = household_dinette(unit_id, t)
				var k: int = 0
				# a leaf's swing side keeps its full clearance from a table, the other side and open
				# doorways only a step's
				var t_taken: Array[Rect2] = DiningSet.table_clearances(taken, walls, t.door_clear_m,
					float(spec.get("open_clear", t.door_clear_m)), f.u_dir, f.d_dir)
				for pl: Dictionary in DiningSet.place(r, inset, spec, t_taken, solid, doors, hash(String(unit_id) + ":dining"), aisles):
					var key: String = pl.piece
					var nm: String = "%s__%s__%s" % [unit_id, room.key, "table" if key == "table" else "chair_%d" % k]
					if key == "chair":
						k += 1
					var n: Node3D = _piece_facing(String(spec[key]["scene"]), f, pl.u, y, pl.d, pl.front, nm)
					n.basis = n.basis.rotated(Vector3.UP, float(pl.yaw))
					if n.has_method("set_tint"):
						n.call("set_tint", dinette)
					rooms_node.add_child(n)
					# later wall pieces (the radiator) keep clear of it: a square over its turned footprint
					var ps: Vector3 = spec[key]["size"]
					var e: float = maxf(ps.x, ps.z)
					solid.append(Rect2(pl.u - e * 0.5, pl.d - e * 0.5, e, e))
				continue
			if fp.has("bedside"):   # beside the bed's head, one or a pair, BedsideFit, in the flat's wood
				BedsideFit.add(rooms_node, f, unit_id, room, fp, beside, inset, taken, solid, doors,
					windows + front_windows, y, t, shut_doors)
				continue
			if fp.has("radiator"):   # under a window, FlatRadiators (RadiatorFit), in the flat's paint
				heat.room(rooms_node, f, unit_id, room, bounds, fp["radiator"], windows + front_windows, taken, solid,
					doors, y, t, String(fp["name"]))
				continue
			var size: Vector3 = fp["size"]
			var fit := Vector2(r.size.x - inset * 2.0, r.size.y - inset * 2.0)
			var sx: float = size.x
			var sz: float = size.z
			if sx > fit.x or sz > fit.y:
				if sz <= fit.x and sx <= fit.y:   # turned a quarter it fits
					sx = size.z
					sz = size.x
				else:
					continue
			# the template's spot first, then mirrored across and along the room, if a doorway needs it
			var base: Vector2 = fp["rel"]
			var placed: bool = false
			var u: float = 0.0
			var d: float = 0.0
			# keep_path: the piece must leave a walk line between the room's doorways (DiningSet.connected)
			var keep_path: bool = bool(fp.get("keep_path", false))
			for rel: Vector2 in [base, Vector2(1.0 - base.x, base.y), Vector2(base.x, 1.0 - base.y), Vector2.ONE - base]:
				u = clampf(r.position.x + rel.x * r.size.x, r.position.x + inset + sx * 0.5, r.end.x - inset - sx * 0.5)
				d = clampf(r.position.y + rel.y * r.size.y, r.position.y + inset + sz * 0.5, r.end.y - inset - sz * 0.5)
				var foot := Rect2(u - sx * 0.5, d - sz * 0.5, sx, sz)
				if not taken.any(func(c: Rect2) -> bool: return c.intersects(foot)):
					if keep_path:
						var blocks: Array[Rect2] = solid.duplicate()
						blocks.append(foot)
						if not DiningSet.connected(r, inset - 0.05, blocks, doors):
							continue
					taken.append(foot)
					placed = true
					break
			if not placed:
				continue
			var c3: Color = fp["color"]
			if fp.has("scene"):   # a modelled piece: its back to the nearer wall, tinted for the household
				# a sofa backs onto a wall along its long side; a bed (head_to_wall) puts its short head end there
				var face_d: bool = (sx >= sz) != bool(fp.get("head_to_wall", false))
				var snapped: Vector2 = _snap_to_wall(r, u, d, sx, sz, inset, taken, face_d)
				u = snapped.x
				d = snapped.y
				solid.append(taken[taken.size() - 1])
				beside[String(fp["name"])] = {"rect": taken[taken.size() - 1], "front": _front_of(r, u, d, face_d)}
				var tint: Color = c3 if overrides.has(room.key) else household_fabric(unit_id, t, c3, String(fp.get("tint_key", "fabric")))
				rooms_node.add_child(_piece(fp, f, r, u, y, d, face_d, tint, "%s__%s__%s" % [unit_id, room.key, fp["name"]]))
			elif fp.get("movable", false):
				var body := RigidBody3D.new()
				body.name = "%s__%s__%s" % [unit_id, room.key, fp["name"]]
				body.position = f.p(u, y + size.y * 0.5, d)   # rooms_node sits at the frame's space origin
				body.collision_layer = 1
				InteriorAssembler._attach_box(body, Vector3(sx, size.y, sz), c3)
				rooms_node.add_child(body)
			else:
				f.box(shell, u - sx * 0.5, y, d - sz * 0.5, u + sx * 0.5, y + size.y, d + sz * 0.5, c3)
	heat.finish(rooms_node, f, unit_id, bounds, windows + front_windows, y, t, "radiator")


## Moves a placed footprint (the last one in taken) back against the nearer wall across d when
## face_d (else across u), if nothing else is in the way there. Returns the new plan centre.
static func _snap_to_wall(r: Rect2, u: float, d: float, sx: float, sz: float, inset: float, taken: Array[Rect2], face_d: bool) -> Vector2:
	var to := Vector2(u, d)
	if face_d:
		to.y = r.position.y + inset + sz * 0.5 if d - r.position.y < r.end.y - d else r.end.y - inset - sz * 0.5
	else:
		to.x = r.position.x + inset + sx * 0.5 if u - r.position.x < r.end.x - u else r.end.x - inset - sx * 0.5
	var foot := Rect2(to.x - sx * 0.5, to.y - sz * 0.5, sx, sz)
	var others: Array[Rect2] = taken.slice(0, taken.size() - 1)
	if others.any(func(c: Rect2) -> bool: return c.intersects(foot)):
		return Vector2(u, d)
	taken[taken.size() - 1] = foot
	return to


## The household's upholstery colour: one per flat, picked from the tuning by its id.
## key: another key picks another colour from the same list (the armchair's "armchair": it matches
## the sofa only sometimes, as a secondhand chair would).
static func household_fabric(unit_id: StringName, t: HouseInteriorTuning, fallback: Color, key: String = "fabric") -> Color:
	if t.fabric_colors.is_empty():
		return fallback
	return t.fabric_colors[household_pick(unit_id, key, t.fabric_colors.size())]


## The household's dinette laminate and vinyl (table and chairs), one per flat.
static func household_dinette(unit_id: StringName, t: HouseInteriorTuning) -> Color:
	if t.dinette_colors.is_empty():
		return Color.WHITE
	return t.dinette_colors[household_pick(unit_id, "dinette", t.dinette_colors.size())]


## One of n for this flat and key, the same every visit. The string hash alone is not enough: taken
## modulo a short list it gave every floor of a building the same pick (and the sofa and armchair the
## same colour), so it seeds a generator, which mixes it.
static func household_pick(unit_id: StringName, key: String, n: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(unit_id) + ":" + key)
	return rng.randi_range(0, n - 1)


## A roll in [0, 1) for this flat and key, the same every visit (a pair of nightstands or one).
static func household_roll(unit_id: StringName, key: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(unit_id) + ":" + key)
	return rng.randf()


## The household's nightstand wood or paint: one per flat (a pair always matches).
static func household_nightstand(unit_id: StringName, t: HouseInteriorTuning) -> Color:
	if t.nightstand_colors.is_empty():
		return Color.WHITE
	return t.nightstand_colors[household_pick(unit_id, "nightstand_wood", t.nightstand_colors.size())]


## The household's bath enamel: one per flat, so neighbouring flats' baths differ.
static func household_china(unit_id: StringName, t: HouseInteriorTuning) -> Color:
	if t.china_colors.is_empty():
		return Color.WHITE
	return t.china_colors[household_pick(unit_id, "china", t.china_colors.size())]


## The household's radiator paint: one per flat (every radiator in it has had the same painter).
static func household_radiator(unit_id: StringName, t: HouseInteriorTuning) -> Color:
	if t.radiator_colors.is_empty():
		return t.radiator_color
	return t.radiator_colors[household_pick(unit_id, "radiator", t.radiator_colors.size())]


## A modelled piece (fp.scene, a FurniturePiece with its front on +Z) at plan (u, d) on the floor at
## y in room r: facing along d when face_d (else along u), its back against the nearer wall of the room.
static func _piece(fp: Dictionary, f: Frame, r: Rect2, u: float, y: float, d: float, face_d: bool, tint: Color, node_name: String) -> Node3D:
	var n: Node3D = (load(String(fp["scene"])) as PackedScene).instantiate()
	n.name = node_name
	var pf: Vector2 = _front_of(r, u, d, face_d)
	var front: Vector3 = f.u_dir * pf.x + f.d_dir * pf.y
	n.basis = Basis.looking_at(-front, Vector3.UP)
	n.position = f.p(u, y, d)
	if n.has_method("set_tint"):
		n.call("set_tint", tint)
	return n


## The plan direction a wall-backed piece at (u, d) faces: away from the nearer wall across d when
## face_d (else across u).
static func _front_of(r: Rect2, u: float, d: float, face_d: bool) -> Vector2:
	if face_d:
		return Vector2(0, 1) if d - r.position.y < r.end.y - d else Vector2(0, -1)
	return Vector2(1, 0) if u - r.position.x < r.end.x - u else Vector2(-1, 0)


## A modelled piece with its pivot at plan (u, d) on the floor at y, its front (+Z) facing plan
## direction front.
static func _piece_facing(scene: String, f: Frame, u: float, y: float, d: float, front: Vector2, node_name: String) -> Node3D:
	var n: Node3D = (load(scene) as PackedScene).instantiate()
	n.name = node_name
	var fw: Vector3 = f.u_dir * front.x + f.d_dir * front.y
	n.basis = Basis.looking_at(-fw, Vector3.UP)
	n.position = f.p(u, y, d)
	return n


## Rooms and walls from plan space p moved into a frame shifted by du (apartment strip to building).
static func shift_plan(plan: Dictionary, du: float) -> Dictionary:
	var off := Vector2(du, 0)
	var rooms: Array = []
	for room: Dictionary in plan.rooms:
		var r: Dictionary = room.duplicate()
		r.rect = Rect2((room.rect as Rect2).position + off, (room.rect as Rect2).size)
		rooms.append(r)
	var walls: Array = []
	for wl: Dictionary in plan.walls:
		walls.append({"a": (wl.a as Vector2) + off, "b": (wl.b as Vector2) + off, "doors": wl.doors})
	return {"rooms": rooms, "walls": walls, "entry": plan.entry}


## A straight flight down the inner lane from floor y at d = fz toward the back, `drop` metres,
## for the cellar stair under the main one. Returns the d where it reaches the bottom.
static func flight_down(shell: ShellMesh, f: Frame, y: float, drop: float, fz: float, t: HouseInteriorTuning) -> float:
	var n: int = ceili(drop / t.riser_max_m - 0.0001)
	var r: float = drop / n
	var tr: float = t.tread_m
	var b0: float = t.lane_m + t.divider_m
	var b1: float = b0 + t.lane_m
	for i: int in range(1, n):
		var top: float = y - i * r
		f.box(shell, b0, top - r - 0.15, fz + (i - 1) * tr, b1, top, fz + i * tr, t.stair_color, false)
	var mid: float = (b0 + b1) * 0.5
	var end_d: float = fz + (n - 1) * tr
	shell.ramp(f.p(mid, y - drop, end_d + tr), f.p(mid, y, fz), t.lane_m)
	return end_d
