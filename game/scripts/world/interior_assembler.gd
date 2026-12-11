class_name InteriorAssembler
extends RefCounted
## Builds a minor interior unit from room templates, seeded by unit id so a visit always
## finds the same layout. 11_technical_architecture.md, World streaming: "minor interiors are
## assembled from room templates, seeded by building id... their state is stored in the
## building record." Graybox only: furniture is boxes until models exist.
## ponytail: no internal room-dividing walls, just a floor/furniture zone per template and one
## perimeter with a front door. Add walls when a unit needs to feel separated room to room.

const TEMPLATE_DIR: String = "res://data/interiors/room_templates/"
const WALL_COLOR: Color = Color(0.58, 0.54, 0.46)
const FLOOR_COLOR: Color = Color(0.5, 0.42, 0.32)
const CEILING_COLOR: Color = Color(0.86, 0.85, 0.8)
const DOOR_COLOR: Color = Color(0.4, 0.26, 0.15)
const DOOR_BACK_M: float = 0.05
const WALL_H: float = 2.9 ## floor top to the slab above (3.0 m floors, 0.2 m slabs centred on each level)
const GAP: float = 0.6 ## spacing between the 2x2 room grid cells
const TUNING_PATH: String = "res://data/tuning/house_interiors.tres"

static var _templates: Array[RoomTemplate] = []


## Builds the unit under parent at local origin, furnishes it from the four templates,
## and restores any saved furniture transform from record.interior_state[unit_id].
## `fit` is the slot the unit must stay inside (x by z, metres): rooms shrink to fit it.
static func build_unit(unit_id: StringName, parent: Node, record: BuildingRecord, fit: Vector2 = Vector2(INF, INF)) -> Node3D:
	var root := Node3D.new()
	root.name = String(unit_id)
	parent.add_child(root)
	var size: Vector2 = _furnish(root, unit_id, fit)
	_perimeter(root, Vector3(size.x, WALL_H, size.y))
	restore_state(root, unit_id, record)
	return root


## Builds a row house's interior behind its facade (HouseAssembler.build), one unit per floor that has
## windows, so the street sees real rooms through the glass. 11_technical_architecture.md, World
## streaming, "Seeing in through windows": the front wall has openings exactly where the facade's
## windows and door are (the house's "anchors" meta, from rowhouse_anchors.json), and every floor sits
## where the facade puts it: the parlor at the door's sill, upper floors on their module line, each
## ceiling one slab under the next floor. The facade is a one-sided shell, so this front wall is also
## what stops the sky showing through the bricks from inside. Units are named "<house_id>_f<floor>"
## and their furniture comes back from record.interior_state like any other unit.
## Returns the "interior" node, a child of the house.
static func build_house(house_id: StringName, house: Node3D, record: BuildingRecord, tuning: HouseInteriorTuning = null) -> Node3D:
	if tuning == null:
		tuning = load(TUNING_PATH)
	var root := Node3D.new()
	root.name = "interior"
	house.add_child(root)
	var w: float = float(house.get_meta("width", 7.0))
	var side: float = side_wall(house, tuning)
	var x0: float = -w * 0.5 + side
	var x1: float = w * 0.5 - side
	var front_z: float = -tuning.facade_back_m
	var depth: float = inner_depth(house, tuning)
	var back_z: float = front_z - tuning.wall_m - depth
	var has_leaf: bool = house.get_node_or_null("front_door") != null
	var levels: Array[Dictionary] = floor_levels(house, tuning)
	for i: int in levels.size():
		var lv: Dictionary = levels[i]
		var unit_id := StringName("%s_f%d" % [house_id, lv.floor])
		var unit := Node3D.new()
		unit.name = String(unit_id)
		root.add_child(unit)
		var shell := _Shell.new()
		var y: float = lv.y
		var top: float = lv.ceil
		var col: Color = WALL_COLOR.lerp(Color(0.82, 0.78, 0.7), (hash(unit_id) % 100) / 100.0 * 0.6)
		var mid_z: float = (front_z + back_z) * 0.5
		var span_z: float = front_z - back_z
		shell.add(Vector3(w, tuning.slab_m, span_z), Vector3(0, y - tuning.slab_m * 0.5, mid_z), FLOOR_COLOR)
		if i == levels.size() - 1:
			shell.add(Vector3(w, tuning.slab_m, span_z), Vector3(0, top + tuning.slab_m * 0.5, mid_z), CEILING_COLOR)
		var wall_h: float = top - y
		shell.add(Vector3(side, wall_h, span_z), Vector3(x0 - side * 0.5, y + wall_h * 0.5, mid_z), col)
		shell.add(Vector3(side, wall_h, span_z), Vector3(x1 + side * 0.5, y + wall_h * 0.5, mid_z), col)
		shell.add(Vector3(x1 - x0, wall_h, side), Vector3(0, y + wall_h * 0.5, back_z + side * 0.5), col)
		_front_wall(shell, lv.holes, x0, x1, y, top, front_z - tuning.wall_m * 0.5, tuning.wall_m, col)
		for hole: Dictionary in lv.holes:
			# The facade's door leaf is one-sided, so from the hall you would see the street through it.
			# A house without a hung leaf (HouseDoor) gets the back of a shut one in the opening.
			if hole.door and not has_leaf:
				var dh: float = minf(hole.top, top) - hole.bottom
				shell.add(Vector3(hole.w, dh, DOOR_BACK_M), Vector3(hole.x, hole.bottom + dh * 0.5, front_z - tuning.wall_m * 0.5), DOOR_COLOR)
		unit.add_child(shell.commit("shell"))
		var rooms := Node3D.new()
		rooms.name = "rooms"
		unit.add_child(rooms)
		var fit := Vector2(x1 - x0, depth - side - tuning.front_clear_m)
		var size: Vector2 = _furnish(rooms, unit_id, fit)
		rooms.position = Vector3(x0 + (fit.x - size.x) * 0.5, y, back_z + side)
		restore_state(rooms, unit_id, record)
		var lamp := OmniLight3D.new()
		lamp.name = "lamp"
		lamp.position = Vector3(0, top - tuning.lamp_drop_m, front_z - depth * 0.35)
		lamp.light_color = tuning.lamp_color
		lamp.light_energy = tuning.lamp_energy
		lamp.omni_range = tuning.lamp_range_m
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = tuning.lamp_fade_begin_m
		lamp.distance_fade_length = 5.0
		unit.add_child(lamp)
	return root


## How thick the interior's side and back walls are: its own, or, when the house has a body behind
## it (HouseMass), a centimetre past that body's walls so their faces never fight.
static func side_wall(house: Node3D, tuning: HouseInteriorTuning) -> float:
	if house.has_meta("depth_m"):
		var mt: Resource = load(HouseMass.TUNING_PATH)
		return maxf(tuning.party_wall_m, float(mt.get("wall_m")) + 0.01)
	return tuning.party_wall_m


## Front wall's back face to the back wall's outer face: the house body's depth when it has one.
static func inner_depth(house: Node3D, tuning: HouseInteriorTuning) -> float:
	if house.has_meta("depth_m"):
		return float(house.get_meta("depth_m")) - tuning.facade_back_m - tuning.wall_m
	return tuning.depth_m


## Writes every floor's furniture into the record. Call before the house's interior is freed.
static func save_house(house_id: StringName, house: Node3D, record: BuildingRecord) -> void:
	var root: Node = house.get_node_or_null("interior")
	if root == null:
		return
	for unit: Node in root.get_children():
		var rooms: Node3D = unit.get_node_or_null("rooms")
		if rooms:
			save_state(rooms, StringName(unit.name), record)


## The house's floors as the facade has them: {floor, y (floor top), ceil (ceiling), holes}, lowest
## first. A floor is a module with windows above grade; basements and the mansard attic are left out.
## holes are the front wall's openings on that floor: {x, w, bottom, top}, house space.
static func floor_levels(house: Node3D, tuning: HouseInteriorTuning) -> Array[Dictionary]:
	var by_floor: Dictionary = {}
	for a: Dictionary in house.get_meta("anchors", []):
		if (a.kind != "window" and a.kind != "door") or (a.level != "ground" and a.level != "upper"):
			continue
		var f: int = a.floor
		if not by_floor.has(f):
			by_floor[f] = {"floor": f, "y": INF, "door_y": INF, "holes": []}
		var lv: Dictionary = by_floor[f]
		var bottom: float = (a.o as Vector3).y
		if a.kind == "door":
			lv.door_y = minf(lv.door_y, bottom)
		else:
			lv.y = minf(lv.y, bottom - (tuning.parlor_sill_m if a.level == "ground" else tuning.upper_sill_m))
		var x: float = (a.o as Vector3).x
		var hw: float = float(a.w)
		if a.kind == "door" and a.has("leaf_w"):
			# only as wide as the leaf: the frame's jambs are solid, and a gap beside a shut door
			# would show the street (the facade is one-sided)
			var l0: float = ((a.o as Vector3) + (a.right as Vector3) * float(a.leaf_x)).x
			var l1: float = ((a.o as Vector3) + (a.right as Vector3) * (float(a.leaf_x) + float(a.leaf_w))).x
			x = (l0 + l1) * 0.5
			hw = absf(l1 - l0)
		lv.holes.append({"x": x, "w": hw, "bottom": bottom, "top": bottom + float(a.h), "door": a.kind == "door"})
	var floors: Array = by_floor.keys()
	floors.sort()
	var out: Array[Dictionary] = []
	for f: int in floors:
		var lv: Dictionary = by_floor[f]
		if lv.door_y < INF:
			lv.y = lv.door_y   # you walk in level with the parlor floor
		lv.erase("door_y")
		out.append(lv)
	var top_y: float = float(house.get_meta("top_y", 0.0))
	for i: int in out.size():
		var next_y: float = out[i + 1].y if i + 1 < out.size() else top_y
		out[i].ceil = next_y - tuning.slab_m
	return out


## The front wall in columns: wherever an opening spans, wall below and above it; elsewhere full height.
## holes: {x, w, bottom, top, door}.
static func _front_wall(shell: _Shell, holes: Array, x0: float, x1: float, y: float, top: float, z: float, t: float, col: Color) -> void:
	var cuts: Array[float] = [x0, x1]
	for hole: Dictionary in holes:
		cuts.append(clampf(hole.x - hole.w * 0.5, x0, x1))
		cuts.append(clampf(hole.x + hole.w * 0.5, x0, x1))
	cuts.sort()
	for i: int in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.001:
			continue
		var mid: float = (a + b) * 0.5
		var gaps: Array = []   # [bottom, top] of every opening over this column, lowest first
		for hole: Dictionary in holes:
			if absf(mid - float(hole.x)) < float(hole.w) * 0.5:
				gaps.append([clampf(hole.bottom, y, top), clampf(hole.top, y, top)])
		gaps.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		gaps.append([top, top])
		var from: float = y
		for g: Array in gaps:
			if g[0] - from > 0.001:
				shell.add(Vector3(b - a, g[0] - from, t), Vector3(mid, (from + g[0]) * 0.5, z), col)
			from = maxf(from, g[1])


## Lays the 2x2 room grid out from root's origin toward +x and +z, rooms shrunk to `fit`, seeded by
## unit id. Returns the grid's footprint (x by z).
static func _furnish(root: Node3D, unit_id: StringName, fit: Vector2) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(unit_id)
	var templates: Array[RoomTemplate] = _load_templates()
	var cell_x: float = 0.0
	var cell_z: float = 0.0
	var row_h: float = 0.0
	var max_x: float = 0.0
	for i: int in templates.size():
		var t: RoomTemplate = templates[i]
		# Rolled first, then clamped, so a unit with no fit is the same as before.
		var w: float = minf(rng.randf_range(t.size_min.x, t.size_max.x), (fit.x - GAP) * 0.5)
		var d: float = minf(rng.randf_range(t.size_min.y, t.size_max.y), (fit.y - GAP) * 0.5)
		if i % 2 == 0 and i > 0:
			cell_z += row_h + GAP
			cell_x = 0.0
			row_h = 0.0
		_room(root, Vector3(cell_x, 0, cell_z), Vector3(w, WALL_H, d), t, unit_id)
		cell_x += w + GAP
		row_h = maxf(row_h, d)
		max_x = maxf(max_x, cell_x - GAP)
	return Vector2(max_x, cell_z + row_h)


## Call before the unit node is freed: writes every movable's current transform into the record.
static func save_state(root: Node3D, unit_id: StringName, record: BuildingRecord) -> void:
	var state: Dictionary = {}
	for body: Node in root.find_children("*", "RigidBody3D", true, false):
		state[body.name] = {"pos": [body.position.x, body.position.y, body.position.z], "rot_y": body.rotation.y}
	record.interior_state[String(unit_id)] = state


static func restore_state(root: Node3D, unit_id: StringName, record: BuildingRecord) -> void:
	var state: Dictionary = record.interior_state.get(String(unit_id), {})
	for body: Node in root.find_children("*", "RigidBody3D", true, false):
		if not state.has(body.name):
			continue
		var s: Dictionary = state[body.name]
		var p: Array = s["pos"]
		body.position = Vector3(p[0], p[1], p[2])
		body.rotation.y = s["rot_y"]


static func _load_templates() -> Array[RoomTemplate]:
	if _templates.is_empty():
		for id: String in [&"kitchen", &"bedroom", &"living_room", &"bathroom"]:
			_templates.append(load(TEMPLATE_DIR + id + ".tres"))
	return _templates


static func _room(root: Node3D, origin: Vector3, size: Vector3, t: RoomTemplate, unit_id: StringName) -> void:
	_box(root, size.x, 0.04, size.z, origin + Vector3(size.x * 0.5, 0.02, size.z * 0.5), FLOOR_COLOR)
	for f: Dictionary in t.furniture:
		var fsize: Vector3 = f["size"]
		# Kept inside the room's walls (0.1 thick) however small the room rolled.
		var px: float = clampf(f["rel"].x * size.x, fsize.x * 0.5 + 0.1, maxf(size.x - fsize.x * 0.5 - 0.1, fsize.x * 0.5 + 0.1))
		var pz: float = clampf(f["rel"].y * size.z, fsize.z * 0.5 + 0.1, maxf(size.z - fsize.z * 0.5 - 0.1, fsize.z * 0.5 + 0.1))
		var pos: Vector3 = origin + Vector3(px, fsize.y * 0.5, pz)
		if f["movable"]:
			var body := RigidBody3D.new()
			body.name = "%s__%s" % [unit_id, f["name"]]
			body.position = pos
			body.collision_layer = 1
			_attach_box(body, fsize, f["color"])
			root.add_child(body)
		else:
			_box(root, fsize.x, fsize.y, fsize.z, pos, f["color"])


## Outer walls with one door gap (south wall, centered) so the unit is walkable and lockable later.
static func _perimeter(root: Node3D, size: Vector3) -> void:
	var door_w: float = 1.0
	var half: float = size.x * 0.5
	# North, west, east: full-length walls. South: two jambs flanking the door gap.
	_box(root, size.x, WALL_H, 0.2, Vector3(half, WALL_H * 0.5, 0), WALL_COLOR)
	_box(root, 0.2, WALL_H, size.z, Vector3(0, WALL_H * 0.5, size.z * 0.5), WALL_COLOR)
	_box(root, 0.2, WALL_H, size.z, Vector3(size.x, WALL_H * 0.5, size.z * 0.5), WALL_COLOR)
	var jamb_w: float = half - door_w * 0.5
	_box(root, jamb_w, WALL_H, 0.2, Vector3(jamb_w * 0.5, WALL_H * 0.5, size.z), WALL_COLOR)
	_box(root, jamb_w, WALL_H, 0.2, Vector3(size.x - jamb_w * 0.5, WALL_H * 0.5, size.z), WALL_COLOR)
	var hinge := Node3D.new()
	hinge.position = Vector3(half - door_w * 0.5, 0, size.z)
	root.add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(door_w * 0.5, WALL_H * 0.5, 0)
	hinge.add_child(slab)
	_attach_box(slab, Vector3(door_w, WALL_H - 0.5, 0.05), Color(0.4, 0.26, 0.15))
	var d := Door.new()
	d.state = &"closed"
	d.material = &"hollow"
	d.position = Vector3(door_w * 0.85, WALL_H * 0.5, 0.06)
	hinge.add_child(d)


static func _box(parent: Node, sx: float, sy: float, sz: float, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	_attach_box(body, Vector3(sx, sy, sz), color)
	return body


static func _attach_box(body: Node3D, size: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	m.material_override = mat
	body.add_child(m)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)


## A house floor's shell boxes merged into one mesh (one draw call) and one body with a shape per box.
class _Shell:
	var st := SurfaceTool.new()
	var body := StaticBody3D.new()
	var _any: bool = false

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func add(size: Vector3, pos: Vector3, color: Color) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		var arrays: Array = bm.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for k: int in index:
			st.set_color(color)
			st.set_normal(normals[k])
			st.add_vertex(verts[k] + pos)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.position = pos
		body.add_child(col)
		_any = true

	func commit(node_name: String) -> StaticBody3D:
		body.name = node_name
		if _any:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 1.0
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			body.add_child(mi)
		return body
