extends RefCounted
## The Rail Cut (01_world.md, Mercer Flats): a trench of tracks under the streets, a shortcut and
## a hiding place. Its line comes from design/map/annotate_v2.py (RAIL_CUT) through
## streets_v2.py, which also keeps buildings off it. Streets cross it on decks; it ramps up to
## street level at both ends so it can be walked into. Used by tools/build_world.gd.

const DEPTH_M: float = 6.0
const RAMP_M: float = 60.0 ## 10% grade from street level to the bottom
const PIECE_M: float = 5.0
const COPING_H: float = 0.15 ## level with the sidewalks
const RAIL_H: float = 1.1 ## railing along the open edges
const TRACK_GAUGE: float = 1.435
const TRACK_SPACING: float = 4.0

var pts: PackedVector2Array ## world xz, clipped to land
var half_w: float
var coping_m: float
var length: float
var _road_m: float
var _curbs: RefCounted ## CurbMesher, for "is this point on a street?"


func _init(meta: Dictionary, curbs: RefCounted, is_land: Callable) -> void:
	_curbs = curbs
	_road_m = float(meta.road_m)
	half_w = float(meta.rail_cut_width_m) * 0.5
	coping_m = float(meta.rail_coping_m)
	var raw := PackedVector2Array()
	for p: Array in meta.rail_cut:
		raw.append(Vector2(float(p[0]), float(p[1])))
	# The line starts on the rail bridge over the river; the cut starts where the ground does.
	var total: float = 0.0
	for i in range(1, raw.size()):
		total += raw[i].distance_to(raw[i - 1])
	var s0: float = 0.0
	while s0 < total and not is_land.call(_at(raw, s0).x, _at(raw, s0).y):
		s0 += 1.0
	pts.append(_at(raw, s0))
	var acc: float = 0.0
	for i in range(1, raw.size()):
		acc += raw[i].distance_to(raw[i - 1])
		if acc > s0:
			pts.append(raw[i])
	for i in range(1, pts.size()):
		length += pts[i].distance_to(pts[i - 1])


## Distance from the centre line, in metres; INF past either end, where the cut has finished.
func dist(p: Vector2) -> float:
	var best: float = INF
	var last: int = pts.size() - 1
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var ab: Vector2 = pts[i] - a
		var t: float = (p - a).dot(ab) / ab.length_squared()
		if (i == 1 and t < 0.0) or (i == last and t > 1.0):
			continue
		best = minf(best, (a + ab * clampf(t, 0.0, 1.0)).distance_to(p))
	return best


## A street crossing the cut: its road carries on over a deck.
func is_deck(p: Vector2) -> bool:
	return _street_dist(p) < _road_m + 0.5


## No ground here: the trench, or its coping band (which covers the ground's stepped edge).
func cuts_ground(p: Vector2) -> bool:
	return dist(p) < half_w + coping_m and not is_deck(p)


## Signed distance to the edge of the strip where nothing at street level (sidewalks, yards)
## is built: negative inside.
func walk_edge(p: Vector2) -> float:
	return dist(p) - (half_w + coping_m)


func floor_y(s: float) -> float:
	return -DEPTH_M * clampf(minf(s, length - s) / RAMP_M, 0.0, 1.0)


## Builds the pieces of the cut whose midpoints fall in rect; returns their collision faces.
func build(st: SurfaceTool, rect: Rect2, wall: Color, ground: Color, rail: Color) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var s: float = 0.0
	while s < length:
		var s1: float = minf(s + PIECE_M, length)
		var a: Vector2 = _at(pts, s)
		var b: Vector2 = _at(pts, s1)
		if rect.has_point((a + b) * 0.5):
			_piece(st, faces, a, b, floor_y(s), floor_y(s1), wall, ground, rail)
		s = s1
	return faces


func _piece(st: SurfaceTool, faces: PackedVector3Array, a: Vector2, b: Vector2, ya: float, yb: float,
		wall: Color, ground: Color, rail: Color) -> void:
	var d: Vector2 = (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	# Overlap the next piece a little so bends leave no slit in the walls.
	var a2: Vector2 = a - d * 0.3
	var b2: Vector2 = b + d * 0.3
	_quad(st, faces, _v(a2 - n * half_w, ya), _v(b2 - n * half_w, yb), _v(b2 + n * half_w, yb), _v(a2 + n * half_w, ya), Vector3.UP, ground)
	for side: float in [-1.0, 1.0]:
		var o: Vector2 = n * side * half_w
		var inward := Vector3(-n.x * side, 0.0, -n.y * side)
		_quad(st, faces, _v(a2 + o, ya), _v(b2 + o, yb), _v(b2 + o, COPING_H), _v(a2 + o, COPING_H), inward, wall)
		var edge: Vector2 = n * side * (half_w + coping_m * 0.5)
		if is_deck(a + edge) and is_deck(b + edge) and is_deck((a + b) * 0.5 + edge):
			continue # the street's own deck carries on here; a piece only partly under it keeps its coping
		var o2: Vector2 = n * side * (half_w + coping_m)
		_quad(st, faces, _v(a2 + o, COPING_H), _v(b2 + o, COPING_H), _v(b2 + o2, COPING_H), _v(a2 + o2, COPING_H), Vector3.UP, wall)
		_quad(st, faces, _v(a2 + o2, COPING_H), _v(b2 + o2, COPING_H), _v(b2 + o2, 0.0), _v(a2 + o2, 0.0), -inward, wall)
		# Railing on the lip: a solid whitebox panel, chain-link later.
		_quad(st, faces, _v(a + o, COPING_H), _v(b + o, COPING_H), _v(b + o, COPING_H + RAIL_H), _v(a + o, COPING_H + RAIL_H), -inward, rail)
		_quad(st, faces, _v(a + o, COPING_H), _v(b + o, COPING_H), _v(b + o, COPING_H + RAIL_H), _v(a + o, COPING_H + RAIL_H), inward, rail)
	# Under a street: the deck's underside, so the road overhead isn't paper thin.
	if is_deck((a + b) * 0.5):
		var no_hit := PackedVector3Array()
		_quad(st, no_hit, _v(a2 - n * half_w, -0.8), _v(b2 - n * half_w, -0.8), _v(b2 + n * half_w, -0.8), _v(a2 + n * half_w, -0.8), Vector3.DOWN, wall)
	# Two tracks, visual only so they don't trip anyone.
	var no_collision := PackedVector3Array()
	for t: float in [-TRACK_SPACING * 0.5, TRACK_SPACING * 0.5]:
		for r: float in [-TRACK_GAUGE * 0.5, TRACK_GAUGE * 0.5]:
			var c: Vector2 = n * (t + r)
			var w: Vector2 = n * 0.05
			_quad(st, no_collision, _v(a + c - w, ya + 0.15), _v(b + c - w, yb + 0.15), _v(b + c + w, yb + 0.15), _v(a + c + w, ya + 0.15), Vector3.UP, rail)


func _street_dist(p: Vector2) -> float:
	var c: Vector2 = (p - _curbs.origin) / _curbs.cell
	return _curbs.distance_at(int(c.x), int(c.y))


func _at(line: PackedVector2Array, s: float) -> Vector2:
	for i in range(1, line.size()):
		var l: float = line[i].distance_to(line[i - 1])
		if s <= l or i == line.size() - 1:
			return line[i - 1].lerp(line[i], clampf(s / l, 0.0, 1.0))
		s -= l
	return line[line.size() - 1]


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Godot's front face is clockwise: triangles counter-clockwise about n are flipped.
func _quad(st: SurfaceTool, faces: PackedVector3Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, color: Color) -> void:
	for tri: Array in [[p0, p1, p2], [p0, p2, p3]]:
		var t0: Vector3 = tri[0]
		var t1: Vector3 = tri[1]
		var t2: Vector3 = tri[2]
		if (t1 - t0).cross(t2 - t0).dot(n) > 0.0:
			var tmp: Vector3 = t1
			t1 = t2
			t2 = tmp
		for p: Vector3 in [t0, t1, t2]:
			st.set_color(color)
			st.set_normal(n)
			st.add_vertex(p)
			faces.append(p)
