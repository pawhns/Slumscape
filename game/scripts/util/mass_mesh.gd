class_name MassMesh
extends RefCounted
## Collects the quads of a house's body for HouseMass into one surface for house_mass.gdshader:
## UV in metres on the face (so bricks run on across faces), UV2 = (atlas cell, window id), COLOR a
## baked shade.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var colors := PackedColorArray()


## A rectangle on a plane: origin o, axes u (along) and v (up the face), outward normal n, from
## (u0, v0) to (u1, v1) in metres. The texture runs on the absolute u, v, so neighbours line up.
func rect(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		cell: int, shade: float = 1.0, wid: float = 0.0, lift: float = 0.0) -> void:
	var p := func(a: float, b: float) -> Vector3: return o + u * a + v * b + n * lift
	var a: Vector3 = p.call(u0, v0)
	var b: Vector3 = p.call(u1, v0)
	var c: Vector3 = p.call(u1, v1)
	var d: Vector3 = p.call(u0, v1)
	# Godot's front faces wind clockwise seen from the front: a, c, b and a, d, c with u x v = n
	var flip: bool = u.cross(v).dot(n) < 0.0
	var tri: Array = [[a, Vector2(u0, v0)], [d, Vector2(u0, v1)], [c, Vector2(u1, v1)], [b, Vector2(u1, v0)]]
	if flip:
		tri.reverse()
	for k: Array in [tri[0], tri[1], tri[2], tri[0], tri[2], tri[3]]:
		verts.append(k[0])
		normals.append(n)
		uvs.append(k[1])
		uv2s.append(Vector2(cell, wid))
		colors.append(Color(shade, shade, shade))


## A wall rectangle with rectangular holes (windows, doors) cut out: the face is split on the holes'
## edges and only the pieces outside every hole are kept. Holes are Rect2(u0, v0, w, h). top is the
## wall's top (m), which the shader runs rain streaks down from.
func wall(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		cell: int, holes: Array = [], shade: float = 1.0, top: float = 0.0) -> void:
	var us: Array[float] = [u0, u1]
	var vs: Array[float] = [v0, v1]
	for h: Rect2 in holes:
		us.append_array([h.position.x, h.end.x])
		vs.append_array([h.position.y, h.end.y])
	us.sort()
	vs.sort()
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if us[i + 1] - us[i] < 0.001 or vs[j + 1] - vs[j] < 0.001:
				continue
			var mid := Vector2((us[i] + us[i + 1]) * 0.5, (vs[j] + vs[j + 1]) * 0.5)
			var inside: bool = false
			for h: Rect2 in holes:
				inside = inside or h.has_point(mid)
			if not inside:
				rect(o, u, v, n, us[i], us[i + 1], vs[j], vs[j + 1], cell, shade, top)


## An axis-aligned box's visible faces (all but those in skip: "-x", "+x", "-y", "+y", "-z", "+z").
func box(lo: Vector3, hi: Vector3, cell: int, skip: Array = [], shade: float = 1.0) -> void:
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	if not skip.has("+y"):
		rect(Vector3(0, hi.y, 0), X, -Z, Y, lo.x, hi.x, -hi.z, -lo.z, cell, shade)
	if not skip.has("-y"):
		rect(Vector3(0, lo.y, 0), X, Z, -Y, lo.x, hi.x, lo.z, hi.z, cell, shade * 0.6)
	if not skip.has("+x"):
		rect(Vector3(hi.x, 0, 0), -Z, Y, X, -hi.z, -lo.z, lo.y, hi.y, cell, shade * 0.9)
	if not skip.has("-x"):
		rect(Vector3(lo.x, 0, 0), Z, Y, -X, lo.z, hi.z, lo.y, hi.y, cell, shade * 0.9)
	if not skip.has("+z"):
		rect(Vector3(0, 0, hi.z), X, Y, Z, lo.x, hi.x, lo.y, hi.y, cell, shade)
	if not skip.has("-z"):
		rect(Vector3(0, 0, lo.z), -X, Y, -Z, -hi.x, -lo.x, lo.y, hi.y, cell, shade * 0.8)


## A six-sided pipe from a to b (radius r): the PS2 way to draw a round pipe. UV runs round it and
## along it in metres; cap closes the top end.
func pipe(a: Vector3, b: Vector3, r: float, cell: int, cap: bool = true, shade: float = 1.0) -> void:
	var ax: Vector3 = (b - a).normalized()
	var side: Vector3 = Vector3.FORWARD if absf(ax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var e1: Vector3 = ax.cross(side).normalized()
	var e2: Vector3 = ax.cross(e1).normalized()
	var length: float = a.distance_to(b)
	var ring: Array[Vector3] = []
	for k in 6:
		var ang: float = TAU * k / 6.0
		ring.append(e1 * cos(ang) + e2 * sin(ang))
	var arc: float = TAU * r / 6.0
	for k in 6:
		var d0: Vector3 = ring[k]
		var d1: Vector3 = ring[(k + 1) % 6]
		var n: Vector3 = (d0 + d1).normalized()
		_tri4(a + d0 * r, a + d1 * r, b + d1 * r, b + d0 * r, n,
			Vector2(k * arc, 0.0), Vector2((k + 1) * arc, length), cell, shade * (0.75 + 0.25 * maxf(n.y, n.dot(Vector3.BACK))))
	if cap:
		for k in 6:
			_tri(b, b + ring[(k + 1) % 6] * r, b + ring[k] * r, ax, cell, shade)


## A quad from four corners (in order round it) with a UV rectangle, wound to face n.
func _tri4(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, uv0: Vector2, uv1: Vector2, cell: int, shade: float) -> void:
	var q: Array = [[p0, Vector2(uv0.x, uv0.y)], [p1, Vector2(uv1.x, uv0.y)], [p2, Vector2(uv1.x, uv1.y)], [p3, Vector2(uv0.x, uv1.y)]]
	if (p1 - p0).cross(p3 - p0).dot(n) > 0.0:
		q.reverse()   # Godot's front faces wind clockwise seen from the front
	for k: Array in [q[0], q[1], q[2], q[0], q[2], q[3]]:
		verts.append(k[0])
		normals.append(n)
		uvs.append(k[1])
		uv2s.append(Vector2(cell, 0.0))
		colors.append(Color(shade, shade, shade))


func _tri(p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, cell: int, shade: float) -> void:
	var t: Array = [p0, p1, p2]
	if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
		t = [p0, p2, p1]
	for p: Vector3 in t:
		verts.append(p)
		normals.append(n)
		uvs.append(Vector2(p.x + p.z, p.y))
		uv2s.append(Vector2(cell, 0.0))
		colors.append(Color(shade, shade, shade))


func is_empty() -> bool:
	return verts.is_empty()


func commit(mat: Material) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colors
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_tangents()   # house_mass.gdshader draws the brick joints as a normal map along UV
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	m.surface_set_material(0, mat)
	m.surface_set_name(0, "mass")
	return m
