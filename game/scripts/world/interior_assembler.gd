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
const WALL_H: float = 2.9 ## floor top to the slab above (3.0 m floors, 0.2 m slabs centred on each level)
const GAP: float = 0.6 ## spacing between the 2x2 room grid cells

static var _templates: Array[RoomTemplate] = []


## Builds the unit under parent at local origin, furnishes it from the four templates,
## and restores any saved furniture transform from record.interior_state[unit_id].
## `fit` is the slot the unit must stay inside (x by z, metres): rooms shrink to fit it.
static func build_unit(unit_id: StringName, parent: Node, record: BuildingRecord, fit: Vector2 = Vector2(INF, INF)) -> Node3D:
	var root := Node3D.new()
	root.name = String(unit_id)
	parent.add_child(root)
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
	var total_z: float = cell_z + row_h
	_perimeter(root, Vector3(max_x, WALL_H, total_z))
	restore_state(root, unit_id, record)
	return root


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
