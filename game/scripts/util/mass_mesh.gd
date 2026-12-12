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
## The last wall()'s grid lines (its own and its holes' edges), so what fills a hole can split its
## edges on the same lines and share the wall's corners (no T-junction cracks round a window).
var last_us: Array[float] = []
var last_vs: Array[float] = []
## Heights every wall() splits at as well as its own: the walls that meet at a building's corners
## then share their corner vertices.
var shared_vs: Array[float] = []
## Multiplied into every vertex colour drawn while set (a demolished neighbour's room paint).
var tint: Color = Color.WHITE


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
		colors.append(Color(shade * tint.r, shade * tint.g, shade * tint.b))


## A wall rectangle with rectangular holes (windows, doors) cut out: the face is split on the holes'
## edges and only the pieces outside every hole are kept. Holes are Rect2(u0, v0, w, h). top is the
## wall's top (m), which the shader runs rain streaks down from.
func wall(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		cell: int, holes: Array = [], shade: float = 1.0, top: float = 0.0, lift: float = 0.0) -> void:
	var us: Array[float] = [u0, u1]
	var vs: Array[float] = [v0, v1]
	for c: float in shared_vs:
		if c > v0 + 0.001 and c < v1 - 0.001:
			vs.append(c)
	for h: Rect2 in holes:   # (a hole may reach past this rectangle: only its edges inside it split it)
		for c: float in [h.position.x, h.end.x]:
			if c > u0 and c < u1:
				us.append(c)
		for c: float in [h.position.y, h.end.y]:
			if c > v0 and c < v1:
				vs.append(c)
	us = _unique(us)
	vs = _unique(vs)
	last_us = us
	last_vs = vs
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if us[i + 1] - us[i] < 0.001 or vs[j + 1] - vs[j] < 0.001:
				continue
			var mid := Vector2((us[i] + us[i + 1]) * 0.5, (vs[j] + vs[j + 1]) * 0.5)
			var inside: bool = false
			for h: Rect2 in holes:
				inside = inside or h.has_point(mid)
			if not inside:
				rect(o, u, v, n, us[i], us[i + 1], vs[j], vs[j + 1], cell, shade, top, lift)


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


## A straight round pipe from a to b (radius r): see tube().
func pipe(a: Vector3, b: Vector3, r: float, cell: int, cap: bool = true, shade: float = 1.0) -> void:
	tube([a, b], [r, r], cell, cap, shade)


## A round tube along a polyline, eight-sided with smooth normals, so it shades round under the
## sun instead of in six flat stripes. Each corner gets one ring on the bisector of its two runs
## (a mitred elbow, like a sheet-metal gooseneck) and the ring frame is carried along the path so
## it never twists. radii gives each point its own radius (hubs, collars, increasers). UV runs
## round the tube and along it in metres. cap closes the last end.
func tube(points: Array, radii: Array, cell: int, cap: bool = false, shade: float = 1.0, sides: int = 8,
		inward: bool = false) -> void:
	var n_pts: int = points.size()
	var dirs: Array[Vector3] = []
	for i in n_pts - 1:
		dirs.append((points[i + 1] - points[i]).normalized())
	var ref: Vector3 = Vector3.FORWARD if absf(dirs[0].dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var e1: Vector3 = dirs[0].cross(ref).normalized()
	var rings: Array = []
	var along: float = 0.0
	for i in n_pts:
		var t_in: Vector3 = dirs[maxi(i - 1, 0)]
		var t_out: Vector3 = dirs[mini(i, n_pts - 2)]
		if i > 0:
			if t_in.dot(t_out) < 0.9999:
				e1 = Quaternion(t_in, t_out) * e1   # carry the frame round the bend, never through it
			e1 = (e1 - t_out * e1.dot(t_out)).normalized()
			along += points[i - 1].distance_to(points[i])
		var e2: Vector3 = t_out.cross(e1).normalized()
		var ring: Array = []
		for k in sides + 1:
			var ang: float = TAU * k / sides
			var d: Vector3 = e1 * cos(ang) + e2 * sin(ang)
			ring.append([points[i] + _mitre(d, t_in, t_out) * float(radii[i]), -d if inward else d, ang * float(radii[i])])
		rings.append([ring, along])
	for i in n_pts - 1:
		var r0: Array = rings[i][0]
		var r1: Array = rings[i + 1][0]
		for k in sides:
			var q: Array = [r0[k], r0[k + 1], r1[k + 1], r1[k]]
			var vs: Array = [rings[i][1], rings[i][1], rings[i + 1][1], rings[i + 1][1]]
			var tris: Array = [[0, 1, 2], [0, 2, 3]]
			for t: Array in tris:
				var ps: Array = []
				for j: int in t:
					ps.append([q[j][0], q[j][1], Vector2(q[j][2], vs[j])])
				_tri_smooth(ps, cell, shade)
	if cap:
		var last: Array = rings[n_pts - 1][0]
		var c: Vector3 = points[n_pts - 1]
		var ax: Vector3 = dirs[n_pts - 2]
		for k in sides:
			_tri(c, last[k][0], last[k + 1][0], ax, cell, shade)


## A flat ring (or a disc, r0 = 0) at c facing along n: closes a collar, strap or hub so it never
## shows hollow, and seals an open pipe end with a dark disc.
func ring_cap(c: Vector3, n: Vector3, r0: float, r1: float, cell: int, shade: float = 1.0, sides: int = 8) -> void:
	var e1: Vector3 = n.cross(Vector3.FORWARD if absf(n.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var e2: Vector3 = n.cross(e1).normalized()
	for k in sides:
		var a0: float = TAU * k / sides
		var a1: float = TAU * (k + 1) / sides
		var d0: Vector3 = e1 * cos(a0) + e2 * sin(a0)
		var d1: Vector3 = e1 * cos(a1) + e2 * sin(a1)
		if r0 <= 0.0:
			_tri(c, c + d0 * r1, c + d1 * r1, n, cell, shade)
		else:
			_tri4(c + d0 * r0, c + d1 * r0, c + d1 * r1, c + d0 * r1, n, Vector2.ZERO, Vector2(0.05, 0.05), cell, shade)


static func _unique(a: Array[float]) -> Array[float]:
	a.sort()
	var out: Array[float] = []
	for x: float in a:
		if out.is_empty() or x - out.back() > 0.001:
			out.append(x)
	return out


## rect() split along u at every cut in cuts_u and along v at every cut in cuts_v that falls inside.
func rect_cut(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		cell: int, shade: float, cuts_u: Array, cuts_v: Array) -> void:
	var us: Array[float] = [u0]
	for c: float in cuts_u:
		if c > minf(u0, u1) + 0.001 and c < maxf(u0, u1) - 0.001:
			us.append(c)
	us.append(u1)
	us = _unique(us)
	var vs: Array[float] = [v0]
	for c: float in cuts_v:
		if c > minf(v0, v1) + 0.001 and c < maxf(v0, v1) - 0.001:
			vs.append(c)
	vs.append(v1)
	vs = _unique(vs)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			rect(o, u, v, n, us[i], us[i + 1], vs[j], vs[j + 1], cell, shade)


## A slab standing off a wall: the rectangle (u0..u1, v0..v1) on the plane o, u, v (normal n) as a
## closed block from lift0 to lift1 off the face: front and four edges, so a frame or flashing has
## thickness instead of being a card floating in front of the wall.
func slab(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		lift0: float, lift1: float, cell: int, shade: float = 1.0) -> void:
	rect(o, u, v, n, u0, u1, v0, v1, cell, shade, 0.0, lift1)
	var b: Vector3 = o + n * lift0
	rect(b + v * v1, u, n, v, u0, u1, 0.0, lift1 - lift0, cell, shade)
	rect(b + v * v0, u, n, -v, u0, u1, 0.0, lift1 - lift0, cell, shade * 0.6)
	rect(b + u * u0, n, v, -u, 0.0, lift1 - lift0, v0, v1, cell, shade * 0.85)
	rect(b + u * u1, n, v, u, 0.0, lift1 - lift0, v0, v1, cell, shade * 0.85)


## A quad from four corners facing n (any orientation).
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, cell: int, shade: float = 1.0) -> void:
	_tri4(p0, p1, p2, p3, n, Vector2.ZERO, Vector2(p0.distance_to(p1), p1.distance_to(p2)), cell, shade)


## Where a ring direction d lands on the mitre plane of a corner from t_in to t_out, as an offset
## from the corner per unit radius.
static func _mitre(d: Vector3, t_in: Vector3, t_out: Vector3) -> Vector3:
	var pn: Vector3 = (t_in + t_out).normalized()   # the mitre plane's normal
	var denom: float = t_out.dot(pn)
	if absf(denom) < 0.2:
		return d
	return d - t_out * (d.dot(pn) / denom)


## A triangle of [position, normal, uv] corners, wound to face the corners' mean normal.
func _tri_smooth(ps: Array, cell: int, shade: float) -> void:
	var n: Vector3 = (ps[0][1] + ps[1][1] + ps[2][1]).normalized()
	if (ps[1][0] - ps[0][0]).cross(ps[2][0] - ps[0][0]).dot(n) > 0.0:
		ps = [ps[0], ps[2], ps[1]]
	for c: Array in ps:
		verts.append(c[0])
		normals.append(c[1])
		uvs.append(c[2])
		uv2s.append(Vector2(cell, 0.0))
		var s: float = shade * (0.8 + 0.2 * maxf(c[1].y, 0.0))
		colors.append(Color(s * tint.r, s * tint.g, s * tint.b))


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
		colors.append(Color(shade * tint.r, shade * tint.g, shade * tint.b))


func _tri(p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, cell: int, shade: float) -> void:
	var t: Array = [p0, p1, p2]
	if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:
		t = [p0, p2, p1]
	for p: Vector3 in t:
		verts.append(p)
		normals.append(n)
		uvs.append(Vector2(p.x + p.z, p.y))
		uv2s.append(Vector2(cell, 0.0))
		colors.append(Color(shade * tint.r, shade * tint.g, shade * tint.b))


func is_empty() -> bool:
	return verts.is_empty()


## One surface "mass", plus "mass_glass" holding the triangles of the cells in split (the rear and
## lot-line glass), so the glass can go see-through on its own like the front's.
func commit(mat: Material, split: Array = []) -> ArrayMesh:
	var m := ArrayMesh.new()
	var keep := PackedInt32Array()
	var moved := PackedInt32Array()
	for i in range(0, verts.size(), 3):
		(moved if split.has(roundi(uv2s[i].x)) else keep).append(i)
	_surface(m, keep, mat, "mass")
	if not moved.is_empty():
		_surface(m, moved, mat, "mass_glass")
	return m


func _surface(m: ArrayMesh, tris: PackedInt32Array, mat: Material, name: String) -> void:
	var sv := PackedVector3Array()
	var sn := PackedVector3Array()
	var su := PackedVector2Array()
	var su2 := PackedVector2Array()
	var sc := PackedColorArray()
	for i: int in tris:
		for j in 3:
			sv.append(verts[i + j])
			sn.append(normals[i + j])
			su.append(uvs[i + j])
			su2.append(uv2s[i + j])
			sc.append(colors[i + j])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sv
	arrays[Mesh.ARRAY_NORMAL] = sn
	arrays[Mesh.ARRAY_TEX_UV] = su
	arrays[Mesh.ARRAY_TEX_UV2] = su2
	arrays[Mesh.ARRAY_COLOR] = sc
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_tangents()   # house_mass.gdshader draws the brick joints as a normal map along UV
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	var k: int = m.get_surface_count() - 1
	m.surface_set_material(k, mat)
	m.surface_set_name(k, name)
