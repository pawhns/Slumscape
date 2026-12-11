class_name ShellMesh
extends RefCounted
## Graybox interior pieces merged into one mesh (one draw call) and one StaticBody3D with a shape
## per solid box. Walls, slabs, stair steps and landings of a floor all go into one of these.
## Stair steps are drawn but not collided: each flight gets one sloped ramp shape instead, so the
## player walks up smoothly instead of stepping on every riser.

var st := SurfaceTool.new()
var body := StaticBody3D.new()
var _any: bool = false


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


## An axis-aligned box: size, centre, colour; collide false draws it only.
func add(size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> void:
	if size.x <= 0.0005 or size.y <= 0.0005 or size.z <= 0.0005:
		return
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
	_any = true
	if collide:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.position = pos
		body.add_child(col)


## Same, from two opposite corners.
func add_span(a: Vector3, b: Vector3, color: Color, collide: bool = true) -> void:
	add((b - a).abs(), (a + b) * 0.5, color, collide)


## An invisible sloped plate whose top runs from `from` to `to` (the stair's nosing line), `width`
## across. Used as a flight's collision.
func ramp(from: Vector3, to: Vector3, width: float) -> void:
	var run: Vector3 = to - from
	var fwd: Vector3 = run.normalized()
	var side: Vector3 = Vector3.UP.cross(Vector3(run.x, 0, run.z)).normalized()
	var up: Vector3 = fwd.cross(side).normalized()
	if up.y < 0.0:
		up = -up
		side = -side
	var thick: float = 0.1
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thick, run.length())
	col.shape = shape
	col.transform = Transform3D(Basis(side, up, fwd), (from + to) * 0.5 - up * thick * 0.5)
	body.add_child(col)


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
