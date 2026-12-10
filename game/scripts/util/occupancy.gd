class_name Occupancy
extends RefCounted
## Shared placement registry (docs/research/prop_placement_rules.md section 4: "shared occupancy
## registry"). One instance is created in tools/build_world.gd and passed to every placer so a
## later, lower-priority prop (graffiti) yields space to an earlier, higher-priority one (a lamp,
## a hydrant, a dumpster) instead of guessing independently and landing inside it.
##
## Two layers:
## - ground: oriented rectangles in world (x, z), for freestanding props and building footprints.
## - wall: rectangles in a wall's own (along, up) coords, for window/door openings and anything
##   mounted on or across a wall (AC units, posters, graffiti).
## Both are spatial-hashed by a fixed cell size so `fits` stays O(nearby) on a whole city.

const CELL_M: float = 4.0

## {center: Vector2, half: Vector2, yaw: float, margin: float, kind: String}
var _ground: Dictionary = {} ## Vector2i cell -> Array of ground rects
## {wall_key: String -> Array of {along_min, along_max, up_min, up_max}}
var _wall: Dictionary = {}


static func wall_key(base: Vector3, normal: Vector3) -> String:
	# A stable per-wall-plane key: round to the cm so float jitter from different callers computing
	# the "same" wall still hashes the same bucket.
	return "%d_%d_%d_%d_%d" % [roundi(base.x * 100.0), roundi(base.z * 100.0),
		roundi(normal.x * 100.0), roundi(normal.z * 100.0), roundi(base.y * 100.0)]


func _cells_for(center: Vector2, half: Vector2) -> Array[Vector2i]:
	var r: float = half.length() # conservative: the rect's bounding circle, cheap and never under-covers
	var out: Array[Vector2i] = []
	var c0 := Vector2i(floori((center.x - r) / CELL_M), floori((center.y - r) / CELL_M))
	var c1 := Vector2i(floori((center.x + r) / CELL_M), floori((center.y + r) / CELL_M))
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			out.append(Vector2i(cx, cz))
	return out


## True if an oriented rect (center, half extents, yaw radians) clears every claimed ground rect's
## own margin plus this one's. kind is informational only (for debugging/reports).
func fits(center: Vector2, half: Vector2, yaw: float, margin: float = 0.0, _kind: String = "") -> bool:
	for cell: Vector2i in _cells_for(center, half + Vector2(margin, margin)):
		for r: Dictionary in _ground.get(cell, []):
			if _rects_overlap(center, half, yaw, margin, r.center, r.half, r.yaw, r.margin):
				return false
	return true


func claim(center: Vector2, half: Vector2, yaw: float, margin: float = 0.0, kind: String = "") -> void:
	var rect: Dictionary = {"center": center, "half": half, "yaw": yaw, "margin": margin, "kind": kind}
	for cell: Vector2i in _cells_for(center, half + Vector2(margin, margin)):
		_ground.get_or_add(cell, []).append(rect)


## Separating-axis test on the two rects' own local axes (both already axis-aligned boxes once
## expressed in their own yaw), each padded by its margin.
func _rects_overlap(ca: Vector2, ha: Vector2, ya: float, ma: float, cb: Vector2, hb: Vector2, yb: float, mb: float) -> bool:
	var axes: Array[Vector2] = [Vector2(cos(ya), sin(ya)), Vector2(-sin(ya), cos(ya)),
		Vector2(cos(yb), sin(yb)), Vector2(-sin(yb), cos(yb))]
	var pa: Array[Vector2] = _corners(ca, ha + Vector2(ma, ma), ya)
	var pb: Array[Vector2] = _corners(cb, hb + Vector2(mb, mb), yb)
	for axis: Vector2 in axes:
		var amin: float = INF
		var amax: float = -INF
		for p: Vector2 in pa:
			var d: float = p.dot(axis)
			amin = minf(amin, d)
			amax = maxf(amax, d)
		var bmin: float = INF
		var bmax: float = -INF
		for p: Vector2 in pb:
			var d: float = p.dot(axis)
			bmin = minf(bmin, d)
			bmax = maxf(bmax, d)
		if amax < bmin or bmax < amin:
			return false # a separating axis exists: the rects (padded) don't overlap
	return true


func _corners(center: Vector2, half: Vector2, yaw: float) -> Array[Vector2]:
	var right := Vector2(cos(yaw), sin(yaw)) * half.x
	var up := Vector2(-sin(yaw), cos(yaw)) * half.y
	return [center + right + up, center + right - up, center - right + up, center - right - up]


## Wall layer: rects in the wall's own (along, up) coords, keyed by wall_key(base, normal).
func fits_wall(key: String, along_min: float, along_max: float, up_min: float, up_max: float) -> bool:
	for r: Dictionary in _wall.get(key, []):
		if along_max > r.along_min and along_min < r.along_max and up_max > r.up_min and up_min < r.up_max:
			return false
	return true


func claim_wall(key: String, along_min: float, along_max: float, up_min: float, up_max: float) -> void:
	_wall.get_or_add(key, []).append({"along_min": along_min, "along_max": along_max, "up_min": up_min, "up_max": up_max})
