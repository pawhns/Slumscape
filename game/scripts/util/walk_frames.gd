class_name WalkFrames
extends RefCounted
## Lays the sidewalk texture along its street, the way slabs are poured: for a point on a sidewalk,
## the nearest street centre line gives a direction and the curb's offset. world_surface.gdshader
## reads them from UV (direction) and UV2 (offsets) and measures along the street and out from the curb.
## Where two streets meet, each pixel follows the nearer curb (see at()).

const REACH_M: float = 16.0 ## lines further than this from a chunk can't be the nearest to its sidewalks
const SAME_LINE_DOT: float = 0.9995 ## pieces of one straight street: no joint between them

var _buckets: Dictionary = {} ## Vector2i chunk -> Array of [a, b, half]
var _cs: float
var _origin: Vector2


func _init(lines: Array, chunk_size: float, origin: Vector2) -> void:
	_cs = chunk_size
	_origin = origin
	for l: Array in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		var lo: Vector2i = _chunk(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * REACH_M)
		var hi: Vector2i = _chunk(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * REACH_M)
		for iz in range(lo.y, hi.y + 1):
			for ix in range(lo.x, hi.x + 1):
				_buckets.get_or_add(Vector2i(ix, iz), []).append([a, b, float(l[4])])


## The frames of the nearest street piece and of the next one that isn't straight on from it
## (a crossing street, or the street after a bend; zero if none), each as
## (dir.x, dir.z, along offset, curb offset): along = dot(p, dir) - z, out from the curb =
## dot(p, perp(dir)) - w, with dir picked so perp(dir) points from the street to p. The shader
## takes whichever curb is nearer per pixel, so a corner gets one clean diagonal joint.
## A third element, the "other" frame's far-endpoint along its own direction: the shader's per-pixel
## pick otherwise compares distance to an infinite line, so near a T junction or a short piece a far
## street's line can read as "nearer" long after its real segment has ended. The shader uses this to
## ignore the other frame once the pixel is well past the segment it actually came from.
func at(p: Vector2) -> Array:
	var found: Array = [] ## [distance, frame, far end's along offset]
	for l: Array in _buckets.get(_chunk(p), []):
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var dir: Vector2 = (b - a).normalized()
		if (p - a).dot(Vector2(-dir.y, dir.x)) < 0.0:
			dir = -dir
		var nrm := Vector2(-dir.y, dir.x)
		var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
		found.append([d, Vector4(dir.x, dir.y, a.dot(dir), a.dot(nrm) + float(l[2])), b.dot(dir)])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	if found.is_empty():
		return [Vector4(1.0, 0.0, 0.0, 0.0), Vector4.ZERO, 0.0]
	var first: Vector4 = found[0][1]
	for f: Array in found.slice(1):
		var g: Vector4 = f[1]
		# The next piece of the same straight street, or the far side of the street, is no corner.
		if absf(first.x * g.x + first.y * g.y) < SAME_LINE_DOT:
			# The shader picks the nearer of the two per pixel, so order doesn't matter to it, but the
			# frames are interpolated across each triangle: vertices either side of the bisector must
			# hand over the pair in the same order, or a corner smears into streaks.
			return [first, g, f[2]] if _key(first) < _key(g) else [g, first, found[0][2]]
	return [first, Vector4.ZERO, 0.0]


## A stable sort key for a frame, the same at every point that sees it.
func _key(f: Vector4) -> float:
	return snappedf(atan2(f.y, f.x), 0.001) * 1e6 + f.z


func _chunk(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - _origin.x) / _cs), floori((p.y - _origin.y) / _cs))
