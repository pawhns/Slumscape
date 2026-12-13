extends RefCounted
## The launch-area audit's top-down map (tools/area_audit.gd): 1 px = 1 m. The main walkable
## network in light grey, cut-off pieces in red, building footprints dark, and each clipping
## problem as a magenta ring.

const MIN := Vector2(1740.0, 360.0)
const SIZE := Vector2i(960, 1080)


static func draw(path: String, boxes: Array, polys: Array, root_of: Callable, issues: Dictionary) -> void:
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	img.fill(Color(0.12, 0.13, 0.15))
	var main: int = -1
	var area: Dictionary = {}
	for i in polys.size():
		var r: int = root_of.call(i)
		area[r] = float(area.get(r, 0.0)) + float(polys[i].area)
		if main < 0 or area[r] > area[main]:
			main = r
	for i in polys.size():
		var pts: PackedVector3Array = polys[i].pts
		var c: Color = Color(0.62, 0.62, 0.6) if root_of.call(i) == main else Color(0.95, 0.15, 0.1)
		for k in range(1, pts.size() - 1):
			_tri(img, _px(pts[0]), _px(pts[k]), _px(pts[k + 1]), c)
	for b: Dictionary in boxes:
		var h: Vector2 = b.h
		var q: Array = []
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append((b.c as Vector2) + (b.ax as Vector2) * h.x * s.x + (b.az as Vector2) * h.y * s.y - MIN)
		_tri(img, q[0], q[1], q[2], Color(0.3, 0.24, 0.2))
		_tri(img, q[0], q[2], q[3], Color(0.3, 0.24, 0.2))
	var rx := RegEx.create_from_string("\\((-?[0-9.]+), (-?[0-9.]+)\\)")
	for k: String in issues:
		if k == "islands" or k == "thin_gaps":
			continue
		for s: String in issues[k]:
			var m: RegExMatch = rx.search(s)
			if m:
				_ring(img, Vector2(float(m.get_string(1)), float(m.get_string(2))) - MIN, Color(1, 0.1, 0.9))
	for s: String in issues.get("thin_gaps", []):
		var m: RegExMatch = rx.search(s)
		if m:
			_ring(img, Vector2(float(m.get_string(1)), float(m.get_string(2))) - MIN, Color(1.0, 0.85, 0.1))
	img.save_png(path)


static func _px(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) - MIN


static func _tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var lo: Vector2i = Vector2i(floori(minf(a.x, minf(b.x, c.x))), floori(minf(a.y, minf(b.y, c.y)))).max(Vector2i.ZERO)
	var hi: Vector2i = Vector2i(ceili(maxf(a.x, maxf(b.x, c.x))), ceili(maxf(a.y, maxf(b.y, c.y)))).min(SIZE - Vector2i.ONE)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var d1: float = (b - a).cross(p - a)
			var d2: float = (c - b).cross(p - b)
			var d3: float = (a - c).cross(p - c)
			if (d1 >= 0.0 and d2 >= 0.0 and d3 >= 0.0) or (d1 <= 0.0 and d2 <= 0.0 and d3 <= 0.0):
				img.set_pixel(x, y, col)


static func _ring(img: Image, c: Vector2, col: Color) -> void:
	for k in 48:
		for r: float in [5.0, 6.0]:
			var p: Vector2 = c + Vector2(cos(TAU * k / 48.0), sin(TAU * k / 48.0)) * r
			if p.x >= 0 and p.y >= 0 and p.x < SIZE.x and p.y < SIZE.y:
				img.set_pixel(int(p.x), int(p.y), col)
