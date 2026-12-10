class_name WorldMeshBuilder
extends RefCounted
## Appends flat-shaded, vertex-colored boxes to a SurfaceTool and/or a StaticBody3D collision
## node. Shared by tools/build_world.gd (chunk geometry) so each chunk ends up as one merged
## mesh instead of one node per lot. Winding below is outward CCW, verified by hand (see
## docs/PROGRESS.md Phase 3 note); Godot's front face is clockwise, so each quad is emitted reversed.

## Surface types, carried in vertex COLOR.a for shaders/world_surface.gdshader.
const SURF_ASPHALT: int = 1
const SURF_SIDEWALK: int = 2
const SURF_CONCRETE: int = 3
const SURF_DETAIL: int = 4 ## keeps its own colour, takes grain from concrete (yards, gravel)
const SURF_LAMP: int = 5 ## lamp heads: glow with practical_glow
const SURF_GUTTER: int = 6 ## the concrete gutter pan along the curb (CurbMesher)
const SURF_RUST: int = 7 ## painted steel gone to rust: fire escape landings and ladders
const SURF_PAINT: int = 8 ## road paint (lines, crosswalks): its own colour with the concrete's grain, never a yard texture
const SURF_WALL: int = 10 ## building walls and roofs; ids 11 to 14 are kept free (older per-texture wall ids)
const FACE_NEG_Z: int = 4 ## _FACES index of the local -z face
const FACE_POS_Z: int = 5

const _FACES: Array = [
	# [vertex indices into the 8-corner cube, outward normal]
	[[0, 4, 7, 3], Vector3(-1, 0, 0)],
	[[1, 2, 6, 5], Vector3(1, 0, 0)],
	[[0, 1, 5, 4], Vector3(0, -1, 0)],
	[[3, 7, 6, 2], Vector3(0, 1, 0)],
	[[0, 3, 2, 1], Vector3(0, 0, -1)],
	[[4, 5, 6, 7], Vector3(0, 0, 1)],
]


## A vertex colour for a textured surface: grey shade (0.5 is the texture as baked) and type in alpha.
static func surf(id: int, shade: float = 0.5) -> Color:
	return Color(shade, shade, shade, id / 255.0)


## A wall's vertex colour: grey shade in r, then its parts as wall_layers indices packed four bits
## each: g = body * 16 + base, b = top * 16 + flags (1: ground floor boarded over). See world_surface.gdshader.
static func wall_color(shade: float, body: int, base: int, top: int, boarded: bool) -> Color:
	return Color(shade, (body * 16 + base) / 255.0, (top * 16 + (1 if boarded else 0)) / 255.0, SURF_WALL / 255.0)


## A plain colour tagged with a surface type that keeps it (SURF_DETAIL).
static func tagged(color: Color, id: int) -> Color:
	return Color(color.r, color.g, color.b, id / 255.0)


## Adds one box, local size `size` (full extents), placed at `center` and rotated by `basis`,
## to `st` with flat per-face normals and a single flat `color`.
## face_colors (optional): _FACES index -> colour for that face instead of `color`.
static func add_box(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis, color: Color, face_colors: Dictionary = {}) -> void:
	var h: Vector3 = size * 0.5
	var corners: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	for i in corners.size():
		corners[i] = center + basis * corners[i]
	for fi in _FACES.size():
		var face: Array = _FACES[fi]
		var col: Color = face_colors.get(fi, color)
		var idx: Array = face[0]
		var n: Vector3 = (basis * face[1]).normalized()
		var a: Vector3 = corners[idx[0]]
		var b: Vector3 = corners[idx[1]]
		var c: Vector3 = corners[idx[2]]
		var d: Vector3 = corners[idx[3]]
		# Face-local metres (UV: along the face from its left edge as seen from outside, and up
		# from its bottom; UV2: the face's width and height) so walls can lay out windows.
		var t: Vector3 = Vector3.UP.cross(n).normalized() if absf(n.y) < 0.5 else Vector3.RIGHT
		var u0: float = INF
		var u1: float = -INF
		var y0: float = INF
		var y1: float = -INF
		for v: Vector3 in [a, b, c, d]:
			u0 = minf(u0, v.dot(t))
			u1 = maxf(u1, v.dot(t))
			y0 = minf(y0, v.y)
			y1 = maxf(y1, v.y)
		for v: Vector3 in [a, c, b, a, d, c]:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(v.dot(t) - u0, v.y - y0))
			st.set_uv2(Vector2(u1 - u0, y1 - y0))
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
