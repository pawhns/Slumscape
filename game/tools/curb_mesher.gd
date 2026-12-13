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
var gutter_w: float = 0.0 ## the gutter pan's width; 0 builds none
var gutter_y_curb: float ## its top at the curb
var gutter_y_lip: float ## its top at the outer edge, over the asphalt
var road_top: float ## the asphalt's top, where the lip face starts
var walk_frame: Callable ## Vector2 -> Array of two Vector4, WalkFrames.at: sidewalk tops get their streets' frames in UV, UV2 and CUSTOM0

var over_pit: Callable ## func(p: Vector2) -> bool: no ground here to lay a gutter on (the Rail Cut)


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
	if gutter_w > 0.0:
		_gutters(st, faces, i0, j0, n, is_land)
	return faces


## The gutter pan: the strip of the street within gutter_w of the curb, falling from a lip over the
## asphalt's edge down to the curb's foot. Follows the street only, so it runs on across driveways.
func _gutters(st: SurfaceTool, faces: PackedVector3Array, i0: int, j0: int, n: int, is_land: Callable) -> void:
	var g := PackedFloat32Array()
	g.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			var p: Vector2 = _node_pos(i0 + i, j0 + j)
			g[j * (n + 1) + i] = distance_at(i0 + i, j0 + j) - road_m if is_land.call(p.x, p.y) and not (over_pit.is_valid() and over_pit.call(p)) else 1.0
	var color: Color = WorldMeshBuilder.surf(WorldMeshBuilder.SURF_GUTTER)
	for j in n:
		for i in n:
			var vals: Array = [g[j * (n + 1) + i], g[j * (n + 1) + i + 1], g[(j + 1) * (n + 1) + i + 1], g[(j + 1) * (n + 1) + i]]
			if vals.max() <= -gutter_w or vals.min() >= 0.0:
				continue
			# [point, distance past the curb (negative on the road), on the lip line]
			var poly: Array = []
			var corners: Array[Vector2] = _corners(i0 + i, j0 + j)
			for k in 4:
				poly.append([corners[k], float(vals[k]), false])
			poly = _keep(poly, -gutter_w, 1.0, true)
			poly = _keep(poly, 0.0, -1.0, false)
			if poly.size() < 3:
				continue
			var pts: Array[Vector3] = []
			var centre := Vector2.ZERO
			for q: Array in poly:
				pts.append(_v3(q[0], lerpf(gutter_y_curb, gutter_y_lip, clampf(-float(q[1]) / gutter_w, 0.0, 1.0))))
				centre += q[0]
			centre /= poly.size()
			for k in range(1, pts.size() - 1):
				var nrm: Vector3 = (pts[k] - pts[0]).cross(pts[k + 1] - pts[0]).normalized()
				_tri(st, faces, pts[0], pts[k], pts[k + 1], nrm if nrm.y > 0.0 else -nrm, color)
			for k in poly.size():
				var k2: int = (k + 1) % poly.size()
				if not (poly[k][2] and poly[k2][2]):
					continue
				var a: Vector2 = poly[k][0]
				var b: Vector2 = poly[k2][0]
				var e := Vector2(b.y - a.y, a.x - b.x).normalized()
				if e.dot((a + b) * 0.5 - centre) < 0.0:
					e = -e
				var out := Vector3(e.x, 0.0, e.y)
				_tri(st, faces, _v3(a, road_top), _v3(b, road_top), _v3(b, gutter_y_lip), out, color)
				_tri(st, faces, _v3(a, road_top), _v3(b, gutter_y_lip), _v3(a, gutter_y_lip), out, color)


## Clips a polygon of [point, value, flag] to the side where (value - at) * sign > 0; new points on
## the cut line take value `at` and `flag`.
func _keep(poly: Array, at: float, sign: float, flag: bool) -> Array:
	var out: Array = []
	for k in poly.size():
		var a: Array = poly[k]
		var b: Array = poly[(k + 1) % poly.size()]
		var fa: float = (float(a[1]) - at) * sign
		var fb: float = (float(b[1]) - at) * sign
		if fa >= 0.0:
			out.append(a)
		if (fa >= 0.0) != (fb >= 0.0):
			out.append([(a[0] as Vector2).lerp(b[0], fa / (fa - fb)), at, flag])
	return out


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
	var other_far: float = 0.0 ## other's far endpoint, along its own direction: clamps it to its segment
	var id: int = roundi(color.a * 255.0)
	if walk_frame.is_valid() and (id == WorldMeshBuilder.SURF_SIDEWALK or id == WorldMeshBuilder.SURF_GUTTER):
		var mid: Vector3 = (a + b + c) / 3.0
		if id == WorldMeshBuilder.SURF_SIDEWALK and n.y <= 0.5:
			mid -= n * 0.1 # the curb face takes the walk's frame, so its joints meet the slab joints
		var both: Array = walk_frame.call(Vector2(mid.x, mid.z))
		frame = both[0]
		# Every walk, curb face and gutter piece carries both streets' frames: the shader takes the
		# nearer per pixel, so a corner switches texture once, along its bisector, never per triangle.
		other = both[1]
		other_far = both[2]
	for p: Vector3 in [a, b, c]:
		var col: Color = color
		if id == WorldMeshBuilder.SURF_GUTTER:
			# How far out from the curb, 0 at the curb's foot to 1 at the lip, read off the pan's own
			# slope: the shader's street frame measures from the centre line, not from this curb.
			col.g = clampf((p.y - gutter_y_curb) / (gutter_y_lip - gutter_y_curb), 0.0, 1.0) if n.y > 0.5 else 1.0
		st.set_color(col)
		st.set_uv(Vector2(frame.x, frame.y))
		st.set_uv2(Vector2(frame.z, frame.w))
		st.set_custom(0, Color(other.x, other.y, other.z, other.w))
		st.set_custom(1, Color(other_far, 0.0, 0.0, 0.0))
		st.set_normal(n)
		st.add_vertex(p)
		faces.append(p)


func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
