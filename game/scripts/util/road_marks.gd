class_name RoadMarks
extends RefCounted
## Painted road markings from the street centre lines streets_v2.py exports: a double yellow
## centre line, white lane dashes on wide roads, and a stop bar and crosswalk where a street
## meets a junction. Cut into short pieces and handed to whichever chunk holds each piece's middle.

const NODE_SNAP_M: float = 0.75 ## segment ends closer than this are the same map node
const PAINT_H: float = 0.004
const PIECE_M: float = 4.0 ## solid lines are cut this short so each piece sits in one chunk

var _pieces: Dictionary = {} ## Vector2i chunk -> Array of [centre Vector3, size Vector3, Basis, Color]
var _road_top: float
var _cs: float
var _origin: Vector2
var _on_walk: Callable ## Vector2 -> bool: raised sidewalk there (a crosswalk must land on one at both ends)
var _walks := Occupancy.new() ## crosswalks already painted: at a Y junction two legs' crosswalks would cross


func _init(lines: Array, tuning: WorldBuildTuning, origin: Vector2, road_top: float, on_walk: Callable) -> void:
	_road_top = road_top
	_on_walk = on_walk
	_cs = tuning.chunk_size_m
	_origin = origin
	var nodes: Dictionary = {} ## snapped end -> Array of road half-widths meeting there
	for l: Array in lines:
		for e: Vector2 in [Vector2(l[0], l[1]), Vector2(l[2], l[3])]:
			var k: Vector2i = _key(e)
			if not nodes.has(k):
				nodes[k] = []
			nodes[k].append(float(l[4]))
	for l: Array in lines:
		_mark_segment(Vector2(l[0], l[1]), Vector2(l[2], l[3]), float(l[4]), nodes, tuning)


## Adds this chunk's markings to st.
func build(st: SurfaceTool, ix: int, iz: int) -> void:
	for p: Array in _pieces.get(Vector2i(ix, iz), []):
		WorldMeshBuilder.add_box(st, p[0], p[1], p[2], WorldMeshBuilder.tagged(p[3], WorldMeshBuilder.SURF_PAINT))


func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x / NODE_SNAP_M), roundi(p.y / NODE_SNAP_M))


func _mark_segment(a: Vector2, b: Vector2, half: float, nodes: Dictionary, t: WorldBuildTuning) -> void:
	if half < t.mark_min_half_m:
		return # one lane: no centre line
	var d: Vector2 = (b - a).normalized()
	var right := Vector2(-d.y, d.x) ## right of travel from a to b
	var len: float = a.distance_to(b)
	var trims: Array[float] = []
	var junction: Array[bool] = []
	for end: Vector2 in [a, b]:
		var meeting: Array = nodes[_key(end)]
		var is_junction: bool = meeting.size() >= 3
		var cross: float = 0.0
		if is_junction:
			for h: float in meeting:
				cross = maxf(cross, h)
		junction.append(is_junction)
		# Paint stops where the crossing street's curb line runs, then leaves room for the crosswalk.
		trims.append(cross + t.crosswalk_len_m + t.stop_bar_w_m + 0.5 if is_junction else (0.0 if meeting.size() == 2 else 1.0))
	var s0: float = trims[0]
	var s1: float = len - trims[1]
	if s1 - s0 < 2.0:
		return
	for side: float in [-1.0, 1.0]:
		_line(a, d, right * side * (t.centre_gap_m * 0.5 + t.mark_w_m * 0.5), s0, s1, t.mark_w_m, t.lane_yellow, 0.0, 0.0)
	if half >= t.multi_lane_half_m:
		for side: float in [-1.0, 1.0]:
			_line(a, d, right * side * half * 0.5, s0, s1, t.mark_w_m, t.lane_white, t.lane_dash_m, t.lane_gap_m)
	for i in 2:
		if not junction[i]:
			continue
		var at: float = s0 if i == 0 else s1
		var inward: float = -1.0 if i == 0 else 1.0 ## along d, towards the junction
		# Traffic arriving at this end drives on its own right: the stop bar spans that half only.
		var arrive_right: Vector2 = right * inward
		var bar_mid: float = at + inward * t.stop_bar_w_m * 0.5
		_rect(a + d * bar_mid + arrive_right * half * 0.5, d, half, t.stop_bar_w_m, t.lane_white)
		var walk_mid: float = at + inward * (t.stop_bar_w_m + 0.5 + t.crosswalk_len_m * 0.5)
		# A crosswalk runs curb to curb: skip one whose ends would sit in open road (a wide merge)
		# or across another leg's crosswalk (a Y junction's legs overlap near the node).
		var c: Vector2 = a + d * walk_mid
		if not (_walk_beyond(c, right, half) and _walk_beyond(c, -right, half)):
			continue
		var yaw: float = atan2(d.y, d.x)
		var box := Vector2(t.crosswalk_len_m * 0.5, half)
		if not _walks.fits(c, box, yaw, 0.3):
			continue
		_walks.claim(c, box, yaw, 0.3)
		var n: int = int(half * 2.0 / t.crosswalk_pitch_m)
		for k in n:
			var off: float = -half + (k + 0.5) * half * 2.0 / n
			_rect(a + d * walk_mid + right * off, d, t.crosswalk_stripe_m, t.crosswalk_len_m, t.lane_white)


## True when sidewalk starts within a few metres past this end of a crosswalk: the end lands on
## a corner's rounded curb return, which is road right at the crosswalk's own line.
func _walk_beyond(c: Vector2, out: Vector2, half: float) -> bool:
	for k in 7:
		if _on_walk.call(c + out * (half + 0.5 + k * 0.5)):
			return true
	return false


## A line along d from a, offset sideways, from s0 to s1 metres; dashed when dash > 0.
func _line(a: Vector2, d: Vector2, off: Vector2, s0: float, s1: float, w: float, c: Color, dash: float, gap: float) -> void:
	var s: float = s0
	while s < s1 - 0.05:
		var e: float = minf(s + (dash if dash > 0.0 else PIECE_M), s1)
		_rect(a + off + d * (s + e) * 0.5, d, w, e - s, c)
		s = e + gap


## A painted rectangle: across metres wide (perpendicular to d), along metres long.
func _rect(mid: Vector2, d: Vector2, across: float, along: float, c: Color) -> void:
	var basis := Basis(Vector3.UP, atan2(d.x, d.y)) ## local z runs along d
	var piece: Array = [Vector3(mid.x, _road_top + PAINT_H * 0.5, mid.y), Vector3(across, PAINT_H, along), basis, c]
	var k := Vector2i(floori((mid.x - _origin.x) / _cs), floori((mid.y - _origin.y) / _cs))
	if not _pieces.has(k):
		_pieces[k] = []
	_pieces[k].append(piece)
