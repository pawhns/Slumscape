extends RefCounted
## The Rail Cut (01_world.md, Mercer Flats): a trench of tracks under the streets, a shortcut and
## a hiding place. Its line comes from design/map/annotate_v2.py (RAIL_CUT) through
## streets_v2.py, which also keeps buildings off it. Streets cross it on decks; it ramps up to
## street level at both ends so it can be walked into. Used by tools/build_world.gd.

const RailBridge = preload("res://tools/rail_bridge.gd")
const DEPTH_M: float = 6.0
const RAMP_M: float = 60.0 ## 10% grade from street level to the bottom
const PIECE_M: float = 5.0
const COPING_H: float = 0.15 ## level with the sidewalks
const RAIL_H: float = 1.1 ## railing along the open edges
const TRACK_GAUGE: float = 1.435
const TRACK_SPACING: float = 4.0
## Stairs down the wall beside each street deck over the deep cut (developer go 2026-12-13, after
## tools/area_audit.gd found the floor reachable only from the two end ramps): a flight STAIR_W
## wide against the wall, starting just past the deck, with a gap in the lip railing at its head.
const STAIR_W: float = 1.3
const STAIR_RISE: float = 0.18
const STAIR_RUN: float = 0.28

var pts: PackedVector2Array ## world xz, clipped to land
var half_w: float
var coping_m: float
var length: float
var _road_m: float
var _curbs: RefCounted ## CurbMesher, for "is this point on a street?"
var bridges: Array = [] ## RailBridge at each crossing in WorldBuildTuning.rail_bridges_at; the others keep the plain deck
var stairs: Array = [] ## {s, side}: a flight's head at s along the line, against the wall on side (+1 or -1)


func _init(meta: Dictionary, curbs: RefCounted, is_land: Callable, bridges_at: Array = []) -> void:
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
	for p: Vector2 in bridges_at:
		_add_bridge(meta, p)
	# a flight past each deck over the deep part, on alternate sides
	var on_deck: bool = false
	var k: int = 0
	var sd: float = 0.0
	while sd < length:
		var deck: bool = is_deck(_at(pts, sd))
		if on_deck and not deck and floor_y(sd) < -DEPTH_M + 0.5 and sd + 12.0 < length - RAMP_M:
			var side: float = 1.0 if k % 2 == 0 else -1.0
			var head: float = sd + 1.5
			for b: RailBridge in bridges:   # a skewed bridge reaches further along one wall than the other
				if absf(b.s - sd) < 25.0:
					head = b.s + b.reach(side) + 1.2
			stairs.append({"s": head, "side": side})
			k += 1
		on_deck = deck
		sd += 1.0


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


## The bridge for the street that crosses the cut nearest p (world xz).
func _add_bridge(meta: Dictionary, p: Vector2) -> void:
	var best: float = 8.0
	var found: RailBridge = null
	var acc: float = 0.0
	for i in range(1, pts.size()):
		var d: Vector2 = (pts[i] - pts[i - 1]).normalized()
		for l: Array in meta.lines:
			var a := Vector2(float(l[0]), float(l[1]))
			var b := Vector2(float(l[2]), float(l[3]))
			var x: Variant = Geometry2D.segment_intersects_segment(a, b, pts[i - 1], pts[i])
			if x == null:
				continue
			var s: float = acc + pts[i - 1].distance_to(x)
			if p.distance_to(x) < best:
				best = p.distance_to(x)
				# a street line's own half width is the map's mask; the road and the building line lie past it
				found = RailBridge.new(s, x, d, (b - a).normalized(), float(l[4]) + _road_m,
					float(l[4]) + float(meta.building_line_m), half_w, floor_y(s))
		acc += pts[i].distance_to(pts[i - 1])
	if found:
		bridges.append(found)
	else:
		printerr("no street crosses the Rail Cut near ", p)


## Metres inside a bridge's building lines (negative outside, -INF away from every bridge).
func _on_bridge(p: Vector2) -> float:
	var best: float = -INF
	for b: RailBridge in bridges:
		best = maxf(best, b.walk - b.lateral(p))
	return best


## A street crossing the cut: its road carries on over a deck, and on a bridge its sidewalks too.
func is_deck(p: Vector2) -> bool:
	return _street_dist(p) < _road_m + 0.5 or _on_bridge(p) > 0.0


## No ground here: the trench, or its coping band (which covers the ground's stepped edge).
func cuts_ground(p: Vector2) -> bool:
	return dist(p) < half_w + coping_m and not is_deck(p)


## The same for the asphalt, laid in 1.5 m squares: on a bridge it stops short of the building lines,
## so no square sticks out past the sidewalks that cover its edge.
func cuts_road(p: Vector2) -> bool:
	if dist(p) >= half_w + coping_m:
		return false
	# (a street joining beside the bridge keeps its own road: the bridge's ends well inside 1.2 m)
	return _on_bridge(p) < 1.2 and _street_dist(p) >= _road_m + 0.5


## Signed distance to the edge of the strip where nothing at street level (sidewalks, yards)
## is built: negative inside. A bridge's sidewalks carry on across.
func walk_edge(p: Vector2) -> float:
	return maxf(dist(p) - (half_w + coping_m), _on_bridge(p))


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
			_piece(st, faces, a, b, floor_y(s), floor_y(s1), wall, ground, rail, s, s1)
		s = s1
	for f: Dictionary in stairs:
		var head: Vector2 = _at(pts, float(f.s) + 5.0)
		if rect.has_point(head):
			_stair(st, faces, f, wall, rail)
	for br: RailBridge in bridges:
		if rect.has_point(br.centre):
			faces.append_array(br.faces())
	return faces


## The bridges whose middles fall in rect, as nodes for the chunk.
func build_bridges(rect: Rect2, road_y: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for br: RailBridge in bridges:
		if rect.has_point(br.centre):
			out.append(br.build(COPING_H, road_y, _lip_open))
	return out


func bridge_lamps(rect: Rect2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for br: RailBridge in bridges:
		if rect.has_point(br.centre):
			out.append(br.xform() * (br.lamp_at() + Vector3(0.0, 0.0, 0.3)))
	return out


func graffiti_spots(rect: Rect2) -> Array:
	var out: Array = []
	for br: RailBridge in bridges:
		if rect.has_point(br.centre):
			out.append_array(br.graffiti_spots())
	return out


## True where nothing stands on the lip: a stair's head, or another street's deck.
func _lip_open(s: float, side: float) -> bool:
	var a: Vector2 = _at(pts, s)
	var d: Vector2 = (_at(pts, s + 0.5) - _at(pts, s - 0.5)).normalized()
	return _rail_gap(s, side) or _street_dist(a + Vector2(-d.y, d.x) * side * (half_w + coping_m * 0.5)) < _road_m + 0.5


## True where a bridge's own iron railing stands in for the plain lip panel.
func _bridge_rail(s: float, side: float) -> bool:
	return bridges.any(func(b: RailBridge) -> bool:
		return s > b.s + b.reach_back(side) - RailBridge.LIP_M and s < b.s + b.reach(side) + RailBridge.LIP_M)


## A flight down the wall: treads and risers from the lip to the floor, a solid parapet on its
## open side so it reads (and collides) as a stair, not a ledge.
func _stair(st: SurfaceTool, faces: PackedVector3Array, f: Dictionary, wall: Color, rail: Color) -> void:
	var side: float = f.side
	var s0: float = f.s
	var bottom: float = floor_y(s0 + 12.0)
	var n_steps: int = ceili((COPING_H - bottom) / STAIR_RISE)
	var rise: float = (COPING_H - bottom) / n_steps
	for i in n_steps:
		var sa: float = s0 + i * STAIR_RUN
		var sb: float = sa + STAIR_RUN
		var a: Vector2 = _at(pts, sa)
		var b: Vector2 = _at(pts, sb)
		var d: Vector2 = (b - a).normalized()
		var n := Vector2(-d.y, d.x) * side
		var o0: Vector2 = n * (half_w - STAIR_W)
		var o1: Vector2 = n * half_w
		var y: float = COPING_H - (i + 1) * rise
		_quad(st, faces, _v(a + o0, y), _v(b + o0, y), _v(b + o1, y), _v(a + o1, y), Vector3.UP, wall)
		_quad(st, faces, _v(a + o0, y + rise), _v(a + o1, y + rise), _v(a + o1, y), _v(a + o0, y), Vector3(d.x, 0, d.y), wall)
		# the stair's open side, down to the floor
		_quad(st, faces, _v(a + o0, bottom), _v(b + o0, bottom), _v(b + o0, y + 1.0), _v(a + o0, y + rise + 1.0), Vector3(-n.x, 0, -n.y), rail)
		_quad(st, faces, _v(a + o0, bottom), _v(b + o0, bottom), _v(b + o0, y + 1.0), _v(a + o0, y + rise + 1.0), Vector3(n.x, 0, n.y), rail)


## True where the lip railing on side has a stair's head in it.
func _rail_gap(s: float, side: float) -> bool:
	for f: Dictionary in stairs:
		if float(f.side) == side and s > float(f.s) - 0.2 and s < float(f.s) + STAIR_W + 0.2:
			return true
	return false


func _piece(st: SurfaceTool, faces: PackedVector3Array, a: Vector2, b: Vector2, ya: float, yb: float,
		wall: Color, ground: Color, rail: Color, sa: float = 0.0, sb: float = 0.0) -> void:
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
		_coping(st, faces, PackedVector2Array([a2 + o, b2 + o, b2 + o2, a2 + o2]), wall)
		if _on_bridge((a + b) * 0.5 + o2) < 0.0:
			_quad(st, faces, _v(a2 + o2, COPING_H), _v(b2 + o2, COPING_H), _v(b2 + o2, 0.0), _v(a2 + o2, 0.0), -inward, wall)
		# Railing on the lip: a solid whitebox panel, chain-link later; open at a stair's head.
		var k_n: int = 10
		for k in k_n:
			var ta: float = float(k) / k_n
			var tb: float = float(k + 1) / k_n
			if _rail_gap(lerpf(sa, sb, (ta + tb) * 0.5), side):
				continue
			var ra: Vector2 = a.lerp(b, ta) + o
			var rb: Vector2 = a.lerp(b, tb) + o
			if _on_bridge((ra + rb) * 0.5) > 0.0:
				continue
			if _bridge_rail(lerpf(sa, sb, (ta + tb) * 0.5), side):   # it only collides here: the bridge draws its railing
				for tri: Vector3 in [_v(ra, 0.0), _v(rb, 0.0), _v(rb, COPING_H + 1.3), _v(ra, 0.0), _v(rb, COPING_H + 1.3), _v(ra, COPING_H + 1.3)]:
					faces.append(tri + Vector3(n.x, 0.0, n.y) * side * 0.28)
				continue
			_quad(st, faces, _v(ra, COPING_H), _v(rb, COPING_H), _v(rb, COPING_H + RAIL_H), _v(ra, COPING_H + RAIL_H), -inward, rail)
			_quad(st, faces, _v(ra, COPING_H), _v(rb, COPING_H), _v(rb, COPING_H + RAIL_H), _v(ra, COPING_H + RAIL_H), inward, rail)
	# Under a street: the deck's underside, so the road overhead isn't paper thin.
	if is_deck((a + b) * 0.5) and _on_bridge((a + b) * 0.5) < -6.0:
		var no_hit := PackedVector3Array()
		_quad(st, no_hit, _v(a2 - n * half_w, -0.8), _v(b2 - n * half_w, -0.8), _v(b2 + n * half_w, -0.8), _v(a2 + n * half_w, -0.8), Vector3.DOWN, wall)
	# Two tracks, visual only so they don't trip anyone.
	var no_collision := PackedVector3Array()
	for t: float in [-TRACK_SPACING * 0.5, TRACK_SPACING * 0.5]:
		for r: float in [-TRACK_GAUGE * 0.5, TRACK_GAUGE * 0.5]:
			var c: Vector2 = n * (t + r)
			var w: Vector2 = n * 0.05
			_quad(st, no_collision, _v(a + c - w, ya + 0.15), _v(b + c - w, yb + 0.15), _v(b + c + w, yb + 0.15), _v(a + c + w, ya + 0.15), Vector3.UP, rail)


## The coping's top over a piece, cut clean where a bridge's sidewalk takes over.
func _coping(st: SurfaceTool, faces: PackedVector3Array, quad: PackedVector2Array, wall: Color) -> void:
	var parts: Array = [quad]
	for b: RailBridge in bridges:
		if b.centre.distance_to(quad[0]) > 45.0:
			continue
		var next: Array = []
		for q: PackedVector2Array in parts:
			next.append_array(Geometry2D.clip_polygons(q, b.strip()))
		parts = next
	for q: PackedVector2Array in parts:
		var tris: PackedInt32Array = Geometry2D.triangulate_polygon(q)
		for i in range(0, tris.size(), 3):
			_tri(st, faces, _v(q[tris[i]], COPING_H), _v(q[tris[i + 1]], COPING_H), _v(q[tris[i + 2]], COPING_H), Vector3.UP, wall)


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
	_tri(st, faces, p0, p1, p2, n, color)
	_tri(st, faces, p0, p2, p3, n, color)


func _tri(st: SurfaceTool, faces: PackedVector3Array, t0: Vector3, t1: Vector3, t2: Vector3, n: Vector3, color: Color) -> void:
	var flip: bool = (t1 - t0).cross(t2 - t0).dot(n) > 0.0
	for p: Vector3 in [t0, t2 if flip else t1, t1 if flip else t2]:
		st.set_color(color)
		st.set_normal(n)
		st.add_vertex(p)
		faces.append(p)
