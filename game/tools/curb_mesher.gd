extends RefCounted
## Raised sidewalks with smooth curbs for one chunk, from design/map/streets_v2.py's street
## distance field: marching squares on the field's 0.5 m grid, so curbs follow the street at any
## angle instead of stepping along map pixels. Used by tools/build_world.gd.

var field: Image
var origin: Vector2
var cell: float
var step: float
var road_m: float
var yard_m: float ## past this distance from the street the raised ground is yard, not sidewalk
var walk_frame: Callable ## Vector2 -> Array of two Vector4, WalkFrames.at: sidewalk tops get their streets' frames in UV, UV2 and CUSTOM0


func _init(meta: Dictionary, image: Image) -> void:
	field = image
	origin = Vector2(float(meta.origin.x), float(meta.origin.z))
	cell = float(meta.cell_m)
	step = float(meta.step_m)
	road_m = float(meta.road_m)
	yard_m = float(meta.building_line_m) + 0.5


## Distance to the nearest street pixel at a field node, in metres.
func distance_at(i: int, j: int) -> float:
	return field.get_pixel(clampi(i, 0, field.get_width() - 1), clampi(j, 0, field.get_height() - 1)).r8 * step


## Builds the chunk's sidewalks into st; returns the same triangles as collision faces.
## is_land(x, z) keeps sidewalks off the water. cut(x, z) is the signed distance (metres) to the
## nearest alley, driveway or Rail Cut edge, negative inside: those edges come out as smooth as curbs.
func build(st: SurfaceTool, ox: float, oz: float, cs: float, curb_h: float, color: Color, yard: Color, is_land: Callable,
		cut: Callable) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var i0: int = roundi((ox - origin.x) / cell)
	var j0: int = roundi((oz - origin.y) / cell)
	var n: int = roundi(cs / cell)
	# Node values: positive is sidewalk. Water nodes are forced outside.
	var v := PackedFloat32Array()
	v.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			var p: Vector2 = _node_pos(i0 + i, j0 + j)
			v[j * (n + 1) + i] = minf(distance_at(i0 + i, j0 + j) - road_m, cut.call(p.x, p.y)) if is_land.call(p.x, p.y) else -1.0
	var yard_v: float = yard_m - road_m
	for j in n:
		var run_start: int = -1
		var run_yard: bool = false
		for i in n + 1:
			var full: bool = i < n and v[j * (n + 1) + i] > 0.0 and v[j * (n + 1) + i + 1] > 0.0 \
				and v[(j + 1) * (n + 1) + i] > 0.0 and v[(j + 1) * (n + 1) + i + 1] > 0.0
			var quad: Array = []
			if i < n:
				quad = [v[j * (n + 1) + i], v[j * (n + 1) + i + 1], v[(j + 1) * (n + 1) + i + 1], v[(j + 1) * (n + 1) + i]]
			var yards: int = 0
			if full:
				for q: float in quad:
					yards += 1 if q > yard_v else 0
			var is_yard: bool = yards == 4
			var split: bool = full and yards > 0 and yards < 4
			if run_start >= 0 and (not full or split or is_yard != run_yard):
				var a: Vector2 = _node_pos(i0 + run_start, j0 + j)
				var b: Vector2 = _node_pos(i0 + i, j0 + j + 1)
				_quad_top(st, faces, a, b, curb_h, yard if run_yard else color)
				run_start = -1
			if split:
				# Where sidewalk turns to yard: both parts cut along the same smooth line, no step.
				var corners: Array[Vector2] = _corners(i0 + i, j0 + j)
				var above: Array = []
				var below: Array = []
				for q: float in quad:
					above.append(q - yard_v)
					below.append(yard_v - q)
				_fan(st, faces, _clip(corners, above)[0], curb_h, yard)
				_fan(st, faces, _clip(corners, below)[0], curb_h, color)
				continue
			if full:
				if run_start < 0:
					run_start = i
					run_yard = is_yard
				continue
			if i < n:
				_mixed_cell(st, faces, i0 + i, j0 + j, quad, curb_h, color)
	return faces


func _node_pos(i: int, j: int) -> Vector2:
	return origin + Vector2(i + 0.5, j + 0.5) * cell


func _corners(i: int, j: int) -> Array[Vector2]:
	return [_node_pos(i, j), _node_pos(i + 1, j), _node_pos(i + 1, j + 1), _node_pos(i, j + 1)]


## Marching squares for one cell: the polygon where vals > 0, and which of its points are cuts.
func _clip(corners: Array[Vector2], vals: Array) -> Array:
	var poly: Array[Vector2] = []
	var is_cut: Array[bool] = []
	for k in 4:
		var va: float = vals[k]
		var vb: float = vals[(k + 1) % 4]
		if va > 0.0:
			poly.append(corners[k])
			is_cut.append(false)
		if (va > 0.0) != (vb > 0.0):
			poly.append(corners[k].lerp(corners[(k + 1) % 4], va / (va - vb)))
			is_cut.append(true)
	return [poly, is_cut]


func _fan(st: SurfaceTool, faces: PackedVector3Array, poly: Array[Vector2], y: float, color: Color) -> void:
	for k in range(1, poly.size() - 1):
		_tri(st, faces, _v3(poly[0], y), _v3(poly[k], y), _v3(poly[k + 1], y), Vector3.UP, color)


## One cell with the curb running through it: the sidewalk part as a fan, plus the curb face.
func _mixed_cell(st: SurfaceTool, faces: PackedVector3Array, i: int, j: int, vals: Array, curb_h: float, color: Color) -> void:
	var clipped: Array = _clip(_corners(i, j), vals)
	var poly: Array[Vector2] = clipped[0]
	var is_cut: Array[bool] = clipped[1]
	if poly.size() < 3:
		return
	var centre := Vector2.ZERO
	for p: Vector2 in poly:
		centre += p
	centre /= poly.size()
	var top: float = curb_h
	_fan(st, faces, poly, top, color)
	for k in poly.size():
		var k2: int = (k + 1) % poly.size()
		if not (is_cut[k] and is_cut[k2]):
			continue
		var a: Vector2 = poly[k]
		var b: Vector2 = poly[k2]
		var nrm := Vector2(b.y - a.y, a.x - b.x).normalized()
		if nrm.dot((a + b) * 0.5 - centre) < 0.0:
			nrm = -nrm
		var out := Vector3(nrm.x, 0.0, nrm.y)
		_tri(st, faces, _v3(a, 0.0), _v3(b, 0.0), _v3(b, top), out, color)
		_tri(st, faces, _v3(a, 0.0), _v3(b, top), _v3(a, top), out, color)


func _quad_top(st: SurfaceTool, faces: PackedVector3Array, a: Vector2, b: Vector2, y: float, color: Color) -> void:
	var p00 := Vector3(a.x, y, a.y)
	var p10 := Vector3(b.x, y, a.y)
	var p11 := Vector3(b.x, y, b.y)
	var p01 := Vector3(a.x, y, b.y)
	_tri(st, faces, p00, p10, p11, Vector3.UP, color)
	_tri(st, faces, p00, p11, p01, Vector3.UP, color)


## Godot's front face is clockwise, so a triangle that is counter-clockwise about n is flipped.
func _tri(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	var frame := Vector4.ZERO
	var other := Vector4.ZERO
	if walk_frame.is_valid() and n.y > 0.5 and roundi(color.a * 255.0) == WorldMeshBuilder.SURF_SIDEWALK:
		var mid: Vector3 = (a + b + c) / 3.0
		var both: Array = walk_frame.call(Vector2(mid.x, mid.z))
		frame = both[0]
		other = both[1]
	for p: Vector3 in [a, b, c]:
		st.set_color(color)
		st.set_uv(Vector2(frame.x, frame.y))
		st.set_uv2(Vector2(frame.z, frame.w))
		st.set_custom(0, Color(other.x, other.y, other.z, other.w))
		st.set_normal(n)
		st.add_vertex(p)
		faces.append(p)


func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
