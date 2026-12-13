class_name ChurchKit
extends RefCounted
## Gothic stonework for St. Brendan's (StBrendans) on a MassMesh: pointed (equilateral) arches cut
## in a wall face with their spandrels filled, reveals, dressed-stone voussoirs, glass or louvres
## set back in the opening, tracery bars, rings for a rose window or a clock, stepped buttresses and
## octagonal pinnacles. A face is {o, r, n}: o the face's origin at (u, v) = (0, 0), r the viewer's
## right along the face, n out of the face, v straight up. Lifts are off the face (negative = into
## the wall).

const UP := Vector3.UP


static func face(o: Vector3, r: Vector3, n: Vector3) -> Dictionary:
	return {"o": o, "r": r, "n": n}


static func p(f: Dictionary, u: float, v: float, l: float = 0.0) -> Vector3:
	return (f.o as Vector3) + (f.r as Vector3) * u + UP * v + (f.n as Vector3) * l


## An equilateral pointed arch of span about cu springing at vs, offset outward by extra (a ring
## round it), as 2 * seg + 1 points from the left springer over the apex to the right springer.
static func arc(cu: float, span: float, vs: float, extra: float = 0.0, seg: int = 4) -> Array:
	var rho: float = span + extra
	var a_end: float = acos(-span / (2.0 * rho))
	var out: Array = []
	for k in seg + 1:   # the left half turns round the right springer
		var a: float = lerpf(PI, a_end, float(k) / seg)
		out.append(Vector2(cu + span * 0.5 + rho * cos(a), vs + rho * sin(a)))
	for k in range(seg - 1, -1, -1):   # the right half mirrors it
		var q: Vector2 = out[k]
		out.append(Vector2(2.0 * cu - q.x, q.y))
	return out


static func apex(span: float, vs: float) -> float:
	return vs + span * sqrt(3.0) * 0.5


## The wall hole an arch needs: the rectangle from the sill to the apex (spandrels() fills its top
## corners back in).
static func hole(cu: float, span: float, v0: float, vs: float) -> Rect2:
	return Rect2(cu - span * 0.5, v0, span, apex(span, vs) - v0)


## The two corners of the hole above the springing, filled with wall round the arch.
static func spandrels(m: MassMesh, f: Dictionary, cu: float, span: float, vs: float, cell: int, seg: int = 4) -> void:
	var c: Array = arc(cu, span, vs, 0.0, seg)
	var top: float = apex(span, vs)
	var nf: Vector3 = f.n
	for k in seg:   # left: fanned from the hole's top left corner
		m._tri(p(f, cu - span * 0.5, top), p(f, c[k].x, c[k].y), p(f, c[k + 1].x, c[k + 1].y), nf, cell, 1.0)
	for k in range(seg, 2 * seg):
		m._tri(p(f, cu + span * 0.5, top), p(f, c[k].x, c[k].y), p(f, c[k + 1].x, c[k + 1].y), nf, cell, 1.0)


## The reveal of an arched opening: jambs from v0 to the springing and the soffit round the arch,
## from lift l0 back to l1 (l1 < l0), facing into the opening; and the sill at v0.
static func reveal(m: MassMesh, f: Dictionary, cu: float, span: float, v0: float, vs: float, l0: float, l1: float,
		cell: int, seg: int = 4, shade: float = 0.75) -> void:
	var r: Vector3 = f.r
	var u0: float = cu - span * 0.5
	var u1: float = cu + span * 0.5
	m.quad(p(f, u0, v0, l0), p(f, u0, vs, l0), p(f, u0, vs, l1), p(f, u0, v0, l1), r, cell, shade)
	m.quad(p(f, u1, v0, l0), p(f, u1, vs, l0), p(f, u1, vs, l1), p(f, u1, v0, l1), -r, cell, shade)
	m.quad(p(f, u0, v0, l0), p(f, u1, v0, l0), p(f, u1, v0, l1), p(f, u0, v0, l1), UP, cell, shade * 1.1)
	var c: Array = arc(cu, span, vs, 0.0, seg)
	var mid := Vector2(cu, vs)
	for k in c.size() - 1:
		var a: Vector2 = c[k]
		var b: Vector2 = c[k + 1]
		var d: Vector2 = (b - a).normalized()
		var nn := Vector2(-d.y, d.x)
		if nn.dot(mid - a) < 0.0:
			nn = -nn
		m.quad(p(f, a.x, a.y, l0), p(f, b.x, b.y, l0), p(f, b.x, b.y, l1), p(f, a.x, a.y, l1),
			r * nn.x + UP * nn.y, cell, shade * 0.85)


## What fills the opening at lift l: a rectangle to the springing and the arch head fanned from
## the springing's middle.
static func fill(m: MassMesh, f: Dictionary, cu: float, span: float, v0: float, vs: float, l: float, cell: int,
		shade: float = 1.0, seg: int = 4) -> void:
	var nf: Vector3 = f.n
	m.quad(p(f, cu - span * 0.5, v0, l), p(f, cu + span * 0.5, v0, l), p(f, cu + span * 0.5, vs, l),
		p(f, cu - span * 0.5, vs, l), nf, cell, shade)
	var c: Array = arc(cu, span, vs, 0.0, seg)
	for k in c.size() - 1:
		m._tri(p(f, cu, vs, l), p(f, c[k].x, c[k].y, l), p(f, c[k + 1].x, c[k + 1].y, l), nf, cell, shade)


## A band between two point rows of the same count (an arch and a ring round it), its face at
## lift l1 and its outer edge closed back to l0. Alternate blocks are shaded apart so the voussoirs
## read as cut stones.
static func band(m: MassMesh, f: Dictionary, inner: Array, outer: Array, l0: float, l1: float, cell: int,
		shade: float = 1.0, blocks: bool = true, close_inner: bool = false) -> void:
	var nf: Vector3 = f.n
	var r: Vector3 = f.r
	for k in inner.size() - 1:
		var s: float = shade * (0.92 if blocks and k % 2 == 1 else 1.0)
		m.quad(p(f, inner[k].x, inner[k].y, l1), p(f, inner[k + 1].x, inner[k + 1].y, l1),
			p(f, outer[k + 1].x, outer[k + 1].y, l1), p(f, outer[k].x, outer[k].y, l1), nf, cell, s)
		var d: Vector2 = (outer[k + 1] - outer[k]).normalized()
		var on := Vector2(-d.y, d.x)
		if on.dot(outer[k] - inner[k]) < 0.0:
			on = -on
		m.quad(p(f, outer[k].x, outer[k].y, l0), p(f, outer[k + 1].x, outer[k + 1].y, l0),
			p(f, outer[k + 1].x, outer[k + 1].y, l1), p(f, outer[k].x, outer[k].y, l1), r * on.x + UP * on.y, cell, s * 0.8)
		if close_inner:
			m.quad(p(f, inner[k].x, inner[k].y, l0), p(f, inner[k + 1].x, inner[k + 1].y, l0),
				p(f, inner[k + 1].x, inner[k + 1].y, l1), p(f, inner[k].x, inner[k].y, l1), -(r * on.x + UP * on.y), cell, s * 0.7)


## A dressed-stone surround: voussoirs round the arch, a strip down each jamb and a sill proud of
## the wall, so the opening reads as cut stone set in the rubble (first reference).
static func surround(m: MassMesh, f: Dictionary, cu: float, span: float, v0: float, vs: float, cell: int,
		w: float = 0.22, proud: float = 0.04, seg: int = 4, sill: bool = true) -> void:
	band(m, f, arc(cu, span, vs, 0.0, seg), arc(cu, span, vs, w, seg), 0.0, proud, cell)
	for s: float in [-1.0, 1.0]:
		var a: float = cu + s * span * 0.5
		var b: float = a + s * w
		m.slab(f.o, f.r, UP, f.n, minf(a, b), maxf(a, b), v0, vs, 0.0, proud, cell, 0.95)
	if sill:
		m.slab(f.o, f.r, UP, f.n, cu - span * 0.5 - w, cu + span * 0.5 + w, v0 - 0.18, v0, 0.0, proud + 0.06, cell, 0.9)


## A stone bar along a polyline in the face (tracery, mullions): front at l1, both sides back to l0.
static func strip(m: MassMesh, f: Dictionary, pts: Array, w: float, l0: float, l1: float, cell: int, shade: float = 1.0) -> void:
	var r: Vector3 = f.r
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var d: Vector2 = (b - a).normalized()
		var sn := Vector2(-d.y, d.x) * w * 0.5
		var sn3: Vector3 = r * sn.x + UP * sn.y
		m.quad(p(f, a.x - sn.x, a.y - sn.y, l1), p(f, b.x - sn.x, b.y - sn.y, l1), p(f, b.x + sn.x, b.y + sn.y, l1),
			p(f, a.x + sn.x, a.y + sn.y, l1), f.n, cell, shade)
		for s: float in [-1.0, 1.0]:
			m.quad(p(f, a.x + sn.x * s, a.y + sn.y * s, l0), p(f, b.x + sn.x * s, b.y + sn.y * s, l0),
				p(f, b.x + sn.x * s, b.y + sn.y * s, l1), p(f, a.x + sn.x * s, a.y + sn.y * s, l1), sn3.normalized() * s, cell, shade * 0.8)


## Points round a circle in the face, from the top, clockwise as the viewer sees it.
static func circle(c: Vector2, rad: float, n: int) -> Array:
	var out: Array = []
	for k in n + 1:
		var a: float = TAU * k / n
		out.append(c + Vector2(sin(a), cos(a)) * rad)
	return out


## A two-light window's tracery: the mullion, an arch over each light and a circle in the head.
static func tracery(m: MassMesh, f: Dictionary, cu: float, span: float, v0: float, vs: float, l0: float, l1: float,
		cell: int, w: float = 0.1, oculus: bool = true) -> void:
	var half: float = span * 0.5
	strip(m, f, [Vector2(cu, v0), Vector2(cu, vs)], w, l0, l1, cell)
	for s: float in [-0.5, 0.5]:
		strip(m, f, arc(cu + s * half, half, vs, 0.0, 3), w, l0, l1, cell)
	if oculus:
		var top: float = apex(span, vs)
		var lights_top: float = apex(half, vs)
		var rad: float = minf((top - lights_top) * 0.42, half * 0.5)
		strip(m, f, circle(Vector2(cu, (top + lights_top) * 0.5), rad, 10), w * 0.8, l0, l1, cell)


## A buttress against a face at u, stepping back at each stage: stages = [[v_top, depth], ...] from
## the ground up, w wide; each set-off is a sloped weathering, the last one dies into the wall.
static func buttress(m: MassMesh, f: Dictionary, u: float, w: float, stages: Array, cell: int) -> void:
	var y0: float = 0.0
	for i in stages.size():
		var top: float = stages[i][0]
		var d: float = stages[i][1]
		var d_next: float = stages[i + 1][1] if i + 1 < stages.size() else 0.0
		var rise: float = (d - d_next) * 0.9
		var u0: float = u - w * 0.5
		var u1: float = u + w * 0.5
		m.quad(p(f, u0, y0, d), p(f, u1, y0, d), p(f, u1, top, d), p(f, u0, top, d), f.n, cell, 1.0)
		for s: Array in [[u0, -(f.r as Vector3)], [u1, f.r]]:
			var su: float = s[0]
			m.quad(p(f, su, y0, 0.0), p(f, su, y0, d), p(f, su, top, d), p(f, su, top + rise, d_next), s[1], cell, 0.85)
			if d_next > 0.0:
				m.quad(p(f, su, top + rise, 0.0), p(f, su, top + rise, d_next), p(f, su, top, d_next), p(f, su, top, 0.0), s[1], cell, 0.85)
		var sl: Vector3 = ((f.n as Vector3) * rise + UP * (d - d_next)).normalized()
		m.quad(p(f, u0, top, d), p(f, u1, top, d), p(f, u1, top + rise, d_next), p(f, u0, top + rise, d_next), sl, cell, 1.05)
		y0 = top + rise
		if d_next <= 0.0:
			break


## An octagonal pinnacle: a square shaft s wide from y0 to y1, then a spirelet to the tip with a
## collar and a ball on top.
static func pinnacle(m: MassMesh, base: Vector3, s: float, y1: float, tip: float, cell: int) -> void:
	var h: float = s * 0.5
	m.box(Vector3(base.x - h, base.y, base.z - h), Vector3(base.x + h, y1, base.z + h), cell, ["-y"], 1.0)
	m.box(Vector3(base.x - h - 0.06, y1, base.z - h - 0.06), Vector3(base.x + h + 0.06, y1 + 0.18, base.z + h + 0.06), cell, ["-y"], 0.9)
	var c := Vector3(base.x, y1 + 0.18, base.z)
	m.tube([c, Vector3(c.x, lerpf(c.y, tip, 0.35), c.z), Vector3(c.x, tip - 0.2, c.z)], [h * 0.85, h * 0.5, 0.03], cell, false, 1.0, 8)
	m.tube([Vector3(c.x, lerpf(c.y, tip, 0.35) - 0.08, c.z), Vector3(c.x, lerpf(c.y, tip, 0.35) + 0.08, c.z)], [h * 0.62, h * 0.62], cell, true, 0.9, 8)
	m.tube([Vector3(c.x, tip - 0.24, c.z), Vector3(c.x, tip - 0.12, c.z), Vector3(c.x, tip, c.z)], [0.02, 0.09, 0.0], cell, false, 1.0, 6)


## The inside faces of an opening along a polyline in the face (jambs and an arch, or a circle),
## from lift l0 back to l1, each facing toward centre.
static func soffit(m: MassMesh, f: Dictionary, pts: Array, centre: Vector2, l0: float, l1: float, cell: int,
		shade: float = 0.75) -> void:
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var d: Vector2 = (b - a).normalized()
		var nn := Vector2(-d.y, d.x)
		if nn.dot(centre - (a + b) * 0.5) < 0.0:
			nn = -nn
		m.quad(p(f, a.x, a.y, l0), p(f, b.x, b.y, l0), p(f, b.x, b.y, l1), p(f, a.x, a.y, l1),
			(f.r as Vector3) * nn.x + UP * nn.y, cell, shade * (0.7 + 0.3 * maxf(nn.y, 0.0)))


## A flat polygon in the face at lift l (a gable), with at most one hole (a rose window or a lancet
## that rises past the eaves): the hole is joined to the outline by a hairline cut straight down
## from its lowest point, so one ear-clipped polygon covers the ring.
static func poly(m: MassMesh, f: Dictionary, outline: Array, hole: Array, l: float, cell: int, shade: float = 1.0) -> void:
	var out: Array = _wound(outline, true)
	var pts := PackedVector2Array()
	if hole.is_empty():
		for q: Vector2 in out:
			pts.append(q)
	else:
		var h: Array = _wound(hole, false)
		var lo: int = 0
		for i in h.size():
			if h[i].y < h[lo].y - 0.0001 or (absf(h[i].y - h[lo].y) < 0.0001 and h[i].x < h[lo].x):
				lo = i
		var hx: float = h[lo].x
		var e: int = 0   # the outline edge the cut lands on: the bottom edge under the hole
		for i in out.size():
			var a: Vector2 = out[i]
			var b: Vector2 = out[(i + 1) % out.size()]
			if absf(a.y - b.y) < 0.0001 and hx > minf(a.x, b.x) and hx < maxf(a.x, b.x):
				e = i
		for i in e + 1:
			pts.append(out[i])
		var foot := Vector2(hx, out[e].y)
		pts.append(foot)
		for k in h.size() + 1:
			pts.append(h[(lo + k) % h.size()])
		pts.append(foot)
		for i in range(e + 1, out.size()):
			pts.append(out[i])
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	for i in range(0, tris.size(), 3):
		m._tri(p(f, pts[tris[i]].x, pts[tris[i]].y, l), p(f, pts[tris[i + 1]].x, pts[tris[i + 1]].y, l),
			p(f, pts[tris[i + 2]].x, pts[tris[i + 2]].y, l), f.n, cell, shade)


static func _wound(pts: Array, ccw: bool) -> Array:
	var a: float = 0.0
	for i in pts.size():
		var q: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		a += q.x * r.y - r.x * q.y
	var out: Array = pts.duplicate()
	if (a > 0.0) != ccw:
		out.reverse()
	return out


## An arch's outline as a closed hole: sill corners and the arch.
static func arch_outline(cu: float, span: float, v0: float, vs: float, seg: int = 4) -> Array:
	var out: Array = [Vector2(cu - span * 0.5, v0)]
	out.append_array(arc(cu, span, vs, 0.0, seg))
	out.append(Vector2(cu + span * 0.5, v0))
	return out


## Louvre boards in an opening from v0 to vs, set back between l0 and l1: each board slopes down
## and out, a lit top and a dark underside so the stack reads as layers (L-041), over a dark back.
static func louvres(m: MassMesh, f: Dictionary, cu: float, span: float, v0: float, vs: float, l0: float, l1: float,
		cell: int, pitch: float = 0.34) -> void:
	var u0: float = cu - span * 0.5
	var u1: float = cu + span * 0.5
	var y: float = v0 + 0.1
	var drop: float = pitch * 0.75
	var nf: Vector3 = f.n
	var up_n: Vector3 = (UP * (l0 - l1) + nf * drop).normalized()
	while y + drop < vs + 0.05:
		m.quad(p(f, u0, y, l0), p(f, u1, y, l0), p(f, u1, y + drop, l1), p(f, u0, y + drop, l1), up_n, cell, 1.05)
		m.quad(p(f, u0, y - 0.03, l0), p(f, u1, y - 0.03, l0), p(f, u1, y + drop - 0.03, l1), p(f, u0, y + drop - 0.03, l1),
			-up_n, cell, 0.45)
		y += pitch


## A clock dial at c (radius rad) standing off the face: enamel disc, a stone ring round it, gilt
## hour marks and two hands stopped at hh:mm. detail false keeps the disc, ring and hands.
static func clock(m: MassMesh, f: Dictionary, c: Vector2, rad: float, hh: int, mm: int, enamel: int, ring: int,
		gilt: int, detail: bool = true) -> void:
	var n: int = 16 if detail else 8
	var disc: Array = circle(c, rad, n)
	for k in n:
		m._tri(p(f, c.x, c.y, 0.08), p(f, disc[k].x, disc[k].y, 0.08), p(f, disc[k + 1].x, disc[k + 1].y, 0.08), f.n, enamel, 1.0)
	band(m, f, disc, circle(c, rad + 0.24, n), 0.0, 0.16, ring, 1.0, true, true)
	if detail:
		for k in 12:
			var d := Vector2(sin(TAU * k / 12.0), cos(TAU * k / 12.0))
			strip(m, f, [c + d * rad * 0.78, c + d * rad * 0.95], 0.09 if k % 3 == 0 else 0.06, 0.08, 0.1, gilt)
	var ha: float = TAU * (float(hh % 12) + mm / 60.0) / 12.0
	var ma: float = TAU * mm / 60.0
	strip(m, f, [c - Vector2(sin(ha), cos(ha)) * 0.12, c + Vector2(sin(ha), cos(ha)) * rad * 0.55], 0.11, 0.08, 0.12, gilt)
	strip(m, f, [c - Vector2(sin(ma), cos(ma)) * 0.15, c + Vector2(sin(ma), cos(ma)) * rad * 0.86], 0.07, 0.08, 0.14, gilt)
