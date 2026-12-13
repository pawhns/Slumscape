extends RefCounted
## Launch-area footprint pass (developer go 2026-12-13, after tools/area_audit.gd): before the
## world builder uses the launch lots, trims anonymous building lots so that
## 1. no footprint reaches past the building line onto the sidewalk or over the curb (the street
##    field streets_v2.py wrote, the one the curbs are meshed from);
## 2. no two building footprints overlap: the smaller one gives way, flush to the other;
## 3. no near-parallel pair leaves a slot the player can see but not use: under CLOSE_M the
##    smaller grows to close it, under OPEN_M it shrinks so the slot becomes a PASSAGE_M passage.
## Hero and landmark lots never move; the others only shrink or
## grow along their own axes, never turn. Edits lot dictionaries in place (cx, cy, length_m,
## width_m) and returns a summary.

const CLOSE_M: float = 0.8
const OPEN_M: float = 1.4
const PASSAGE_M: float = 1.4
const PASSAGE_KEEP_M: float = 2.5   # slots narrower than this stay clear of props
const PASSAGE_MOUTH_M: float = 2.0   # and so do both of its mouths
const MIN_SIDE_M: float = 4.0
const WEDGE_M: float = 0.08   # how much a slot may widen along its run and still close flush
const SAMPLE_M: float = 0.5

var _dist: Callable   # Vector2 (world m) -> street distance (m)
var _line: float
var _rects: Array = []
var _grid: Dictionary = {}   # 30 m cell -> rect indices, from the starting centres (edges move < 2 m)
var passages: Array = []   # {center, half, yaw} of every slot left open: props and climb aids keep out
var counts: Dictionary = {"street": 0, "overlap": 0, "closed": 0, "opened": 0, "skipped": 0}


func _init(dist: Callable, building_line: float) -> void:
	_dist = dist
	_line = building_line


func fix(lots: Array, m_per_px: float, movable: Callable) -> Dictionary:
	for lot: Dictionary in lots:
		if not (lot.kind == "building" or (lot.kind == "block" and lot.has("place"))):
			continue
		var a: float = deg_to_rad(float(lot.angle_deg))
		_rects.append({"lot": lot, "c": Vector2(float(lot.cx), float(lot.cy)) * m_per_px, "ax": Vector2(cos(a), sin(a)),
			"az": Vector2(-sin(a), cos(a)), "h": Vector2(float(lot.length_m), float(lot.width_m)) * 0.5,
			"fixed": not movable.call(lot)})
	for r: Dictionary in _rects:
		_pull_back(r)
	for pass_i in 3:
		_pairs()
	for r: Dictionary in _rects:
		_pull_back(r)   # a grown lot may reach the walk again
	_pairs()   # and re-close what that trimmed, with every move checked
	_find_passages()
	for r: Dictionary in _rects:
		if r.fixed:
			continue
		r.lot.cx = (r.c as Vector2).x / m_per_px
		r.lot.cy = (r.c as Vector2).y / m_per_px
		r.lot.length_m = (r.h as Vector2).x * 2.0
		r.lot.width_m = (r.h as Vector2).y * 2.0
	return counts


## Moves edge `side` (0 -x, 1 +x, 2 -z, 3 +z in the lot's axes) by d (positive outward).
static func _move_edge(r: Dictionary, side: int, d: float) -> void:
	var ax: Vector2 = r.ax if side < 2 else r.az
	var sgn: float = -1.0 if side % 2 == 0 else 1.0
	var h: Vector2 = r.h
	if side < 2:
		h.x += d * 0.5
	else:
		h.y += d * 0.5
	r.h = h
	r.c = (r.c as Vector2) + ax * sgn * d * 0.5


func _edge_min(r: Dictionary, side: int) -> float:
	var ax: Vector2 = r.ax if side < 2 else r.az
	var along: Vector2 = r.az if side < 2 else r.ax
	var half_n: float = (r.h as Vector2).x if side < 2 else (r.h as Vector2).y
	var half_a: float = (r.h as Vector2).y if side < 2 else (r.h as Vector2).x
	var sgn: float = -1.0 if side % 2 == 0 else 1.0
	var mid: Vector2 = (r.c as Vector2) + ax * sgn * half_n
	var best: float = INF
	var n: int = maxi(int(half_a * 2.0 / SAMPLE_M), 1)
	for k in n + 1:
		best = minf(best, float(_dist.call(mid + along * lerpf(-half_a, half_a, float(k) / n))))
	return best


func _pull_back(r: Dictionary) -> void:
	if r.fixed:
		return
	for it in 8:
		var moved: bool = false
		for side in 4:
			var d: float = _edge_min(r, side)
			if d < _line - 0.05:
				var span: float = ((r.h as Vector2).x if side < 2 else (r.h as Vector2).y) * 2.0
				var step: float = _line - d + 0.05
				if span - step >= MIN_SIDE_M:
					_move_edge(r, side, -step)
				else:   # too shallow to trim: the whole building steps back instead
					_move_edge(r, side, -step)
					_move_edge(r, side ^ 1, step)
				moved = true
		if not moved:
			if it > 0:
				counts.street += 1
			return


## The penetration (positive) or gap (negative) between two footprints along unit axis n.
static func _along(a: Dictionary, b: Dictionary, n: Vector2) -> float:
	var ra: float = absf(n.dot(a.ax)) * (a.h as Vector2).x + absf(n.dot(a.az)) * (a.h as Vector2).y
	var rb: float = absf(n.dot(b.ax)) * (b.h as Vector2).x + absf(n.dot(b.az)) * (b.h as Vector2).y
	return ra + rb - absf(n.dot((b.c as Vector2) - (a.c as Vector2)))


## The pair's separation: [depth (negative = gap), axis, facing run].
static func _sep(a: Dictionary, b: Dictionary) -> Array:
	var best: float = INF
	var axis := Vector2.ZERO
	for n: Vector2 in [a.ax, a.az, b.ax, b.az]:
		var d: float = _along(a, b, n)
		if d < best:
			best = d
			axis = n
	var perp := Vector2(-axis.y, axis.x)
	return [best, axis, _along(a, b, perp)]


func _pairs() -> void:
	if _grid.is_empty():
		for i in _rects.size():
			_rects[i]["i"] = i
			_grid.get_or_add(Vector2i((_rects[i].c as Vector2) / 30.0), []).append(i)
	for i in _rects.size():
		var cell := Vector2i((_rects[i].c as Vector2) / 30.0)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in _grid.get(cell + Vector2i(dx, dz), []):
					if j <= i:
						continue
					var a: Dictionary = _rects[i]
					var b: Dictionary = _rects[j]
					if a.fixed and b.fixed:
						continue
					var s: Array = _sep(a, b)
					var depth: float = s[0]
					if depth <= -OPEN_M + 0.01:
						continue
					var cos_ab: float = maxf(absf((a.ax as Vector2).dot(b.ax)), absf((a.ax as Vector2).dot(b.az)))
					# a slot closes flush only when it is square: a wedge's far end would stay open,
					# so a wedge (even one touching at its narrow end) opens into a passage instead
					var square: bool = sqrt(maxf(0.0, 1.0 - cos_ab * cos_ab)) * float(s[2]) < WEDGE_M
					if depth > -0.02 and depth < 0.02 and (square or float(s[2]) < 2.0):
						continue
					if depth < 0.0 and float(s[2]) < 2.0:
						continue   # corners near each other, not a slot
					# the one that gives way: movable, and the smaller
					var give: Dictionary = b
					var keep: Dictionary = a
					if b.fixed or (not a.fixed and (a.h as Vector2).x * (a.h as Vector2).y < (b.h as Vector2).x * (b.h as Vector2).y):
						give = a
						keep = b
					var n: Vector2 = s[1]
					if depth >= 0.02:
						var side: int = _side_toward(give, keep, n)
						if side < 0 or not _shrink(give, side, depth / maxf(absf(n.dot(give.ax if side < 2 else give.az)), 0.3)):
							var side2: int = -1 if keep.fixed else _side_toward(keep, give, n)
							if side2 >= 0:
								_shrink(keep, side2, depth / maxf(absf(n.dot(keep.ax if side2 < 2 else keep.az)), 0.3))
							else:
								counts.skipped += 1
						counts.overlap += 1
						continue
					# A slot: close it flush when it is narrow and square, else open it to a passage.
					# Every try is undone if it puts a lot on the walk or into a third lot.
					var done: bool = false
					if square and -depth < CLOSE_M:
						for r: Dictionary in [give, keep]:
							if not done and not r.fixed:
								done = _try(r, keep if r == give else give, n, -depth - 0.01)
						if done:
							counts.closed += 1
							continue
					for r: Dictionary in [give, keep]:
						if not done and not r.fixed:
							done = _try(r, keep if r == give else give, n, -(PASSAGE_M + depth))
					if done:
						counts.opened += 1
					else:
						counts.skipped += 1


## Every slot under PASSAGE_KEEP_M between two lots, as a rect (perp along the run, n across it).
func _find_passages() -> void:
	for i in _rects.size():
		var cell := Vector2i((_rects[i].c as Vector2) / 30.0)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in _grid.get(cell + Vector2i(dx, dz), []):
					if j <= i:
						continue
					var a: Dictionary = _rects[i]
					var b: Dictionary = _rects[j]
					var s: Array = _sep(a, b)
					if float(s[0]) > -0.3 or float(s[0]) < -PASSAGE_KEEP_M or float(s[2]) < 2.0:
						continue
					var n: Vector2 = s[1]
					var perp := Vector2(-n.y, n.x)
					var ia: Vector2 = _span(a, n)
					var ib: Vector2 = _span(b, n)
					var g0: float = ia.y if ia.y < ib.x else ib.y
					var g1: float = ib.x if ia.y < ib.x else ia.x
					var pa: Vector2 = _span(a, perp)
					var pb: Vector2 = _span(b, perp)
					var p0: float = maxf(pa.x, pb.x)
					var p1: float = minf(pa.y, pb.y)
					passages.append({"center": n * (g0 + g1) * 0.5 + perp * (p0 + p1) * 0.5,
						"half": Vector2((p1 - p0) * 0.5 + PASSAGE_MOUTH_M, absf(g1 - g0) * 0.5), "yaw": perp.angle()})


## A footprint's extent along unit axis n: (min, max).
static func _span(r: Dictionary, n: Vector2) -> Vector2:
	var e: float = absf(n.dot(r.ax)) * (r.h as Vector2).x + absf(n.dot(r.az)) * (r.h as Vector2).y
	var c: float = n.dot(r.c)
	return Vector2(c - e, c + e)


## Moves r's edge facing `other` along n by d (positive grows toward it), keeping the move only
## if r stays off the walk, at least MIN_SIDE_M a side, and clear of every other lot.
func _try(r: Dictionary, other: Dictionary, n: Vector2, d: float) -> bool:
	var side: int = _side_toward(r, other, n)
	if side < 0:
		return false
	var cosv: float = maxf(absf(n.dot(r.ax if side < 2 else r.az)), 0.3)
	var step: float = d / cosv
	var span: float = ((r.h as Vector2).x if side < 2 else (r.h as Vector2).y) * 2.0
	if span + step < MIN_SIDE_M:
		return false
	var before: Array[float] = []
	for k in 4:
		before.append(_edge_min(r, k))
	var c0: Vector2 = r.c
	var h0: Vector2 = r.h
	_move_edge(r, side, step)
	var ok: bool = true
	for k in 4:
		if _edge_min(r, k) < minf(before[k], _line - 0.05) - 0.01:
			ok = false
	if ok:
		var cell := Vector2i(c0 / 30.0)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in _grid.get(cell + Vector2i(dx, dz), []):
					if j == int(r.i):
						continue
					var after: Array = _sep(r, _rects[j])
					if float(after[0]) > 0.03:
						ok = false   # into a third lot
					elif _rects[j] != other and float(after[0]) < -0.05 and float(after[0]) > -OPEN_M + 0.2 and float(after[2]) > 2.0:
						var r_now: Dictionary = {"c": r.c, "h": r.h, "ax": r.ax, "az": r.az}
						r.c = c0
						r.h = h0
						var was: float = float(_sep(r, _rects[j])[0])
						r.c = r_now.c
						r.h = r_now.h
						if float(after[0]) > was + 0.01:
							ok = false   # a slot to a third lot narrowed
	if not ok:
		r.c = c0
		r.h = h0
	return ok


## Which of give's four edges faces keep along n, if one lines up well enough.
static func _side_toward(give: Dictionary, keep: Dictionary, n: Vector2) -> int:
	var to: Vector2 = (keep.c as Vector2) - (give.c as Vector2)
	var dir: Vector2 = n if n.dot(to) >= 0.0 else -n
	var best: int = -1
	var best_dot: float = 0.7
	for side in 4:
		var ax: Vector2 = (give.ax if side < 2 else give.az) * (-1.0 if side % 2 == 0 else 1.0)
		if ax.dot(dir) > best_dot:
			best_dot = ax.dot(dir)
			best = side
	return best


func _shrink(r: Dictionary, side: int, d: float) -> bool:
	var span: float = ((r.h as Vector2).x if side < 2 else (r.h as Vector2).y) * 2.0
	if span - d < MIN_SIDE_M:
		counts.skipped += 1
		return false
	_move_edge(r, side, -d)
	return true
