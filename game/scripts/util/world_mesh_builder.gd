class_name WorldMeshBuilder
extends RefCounted
## Appends flat-shaded, vertex-colored boxes to a SurfaceTool and/or a StaticBody3D collision
## node. Shared by tools/build_world.gd (chunk geometry) so each chunk ends up as one merged
## mesh instead of one node per lot. Winding below is outward CCW, verified by hand (see
## docs/PROGRESS.md Phase 3 note); Godot's front face is clockwise, so each quad is emitted reversed.

const _FACES: Array = [
	# [vertex indices into the 8-corner cube, outward normal]
	[[0, 4, 7, 3], Vector3(-1, 0, 0)],
	[[1, 2, 6, 5], Vector3(1, 0, 0)],
	[[0, 1, 5, 4], Vector3(0, -1, 0)],
	[[3, 7, 6, 2], Vector3(0, 1, 0)],
	[[0, 3, 2, 1], Vector3(0, 0, -1)],
	[[4, 5, 6, 7], Vector3(0, 0, 1)],
]


## Adds one box, local size `size` (full extents), placed at `center` and rotated by `basis`,
## to `st` with flat per-face normals and a single flat `color`.
static func add_box(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis, color: Color) -> void:
	var h: Vector3 = size * 0.5
	var corners: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	for i in corners.size():
		corners[i] = center + basis * corners[i]
	for face in _FACES:
		var idx: Array = face[0]
		var n: Vector3 = (basis * face[1]).normalized()
		var a: Vector3 = corners[idx[0]]
		var b: Vector3 = corners[idx[1]]
		var c: Vector3 = corners[idx[2]]
		var d: Vector3 = corners[idx[3]]
		for v in [a, c, b, a, d, c]:
			st.set_color(color)
			st.set_normal(n)
			st.add_vertex(v)


## A StaticBody3D with one BoxShape3D, for collision only (render goes through add_box above).
static func make_collider(center: Vector3, size: Vector3, basis: Basis, layer: int, mask: int, surface: StringName, meta_key: String = "", meta_value: Variant = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(basis, center)
	body.collision_layer = layer
	body.collision_mask = mask
	body.set_meta("surface", surface)
	if meta_key != "":
		body.set_meta(meta_key, meta_value)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body
