class_name OuterLining
extends RefCounted
## The interior's lining of the house body's side and back walls (HouseMass), left open where the
## body has a window or door on that floor (mass_anchors), so the rear and side windows show from
## inside and the rooms show through them. The body's back door gets a shut leaf's back, as the
## front does when no leaf hangs. Works in a WalkupKit.Frame; holes come from
## RowhouseInterior._body_holes.


## The lining between plan u = ua and ub (one side wall), from d0 to d1, open at that side's windows.
static func side(shell: ShellMesh, f: WalkupKit.Frame, holes: Dictionary, ua: float, ub: float, d0: float, d1: float,
		y: float, top: float, col: Color) -> void:
	var mid: float = (ua + ub) * 0.5
	var cuts: Array = []
	for a: Dictionary in holes.side:
		var rel: Vector3 = (a.o as Vector3) - f.origin
		var u: float = rel.dot(f.u_dir)
		if (u < 0.0) != (mid < 0.5):   # the anchor is on the other side wall
			continue
		cuts.append({"c": rel.dot(f.d_dir), "w": float(a.w), "bottom": (a.o as Vector3).y, "top": (a.o as Vector3).y + float(a.h)})
	for r: Array in _solid(d0, d1, y, top, cuts):
		f.box(shell, ua, r[2], r[0], ub, r[3], r[1], col)


## The back wall's lining, plan u ua to ub, d0 to d1 (d0 its room face), open at the rear windows;
## the back door's opening is closed by the shut leaf's back.
static func back(shell: ShellMesh, f: WalkupKit.Frame, holes: Dictionary, ua: float, ub: float, d0: float, d1: float,
		y: float, top: float, col: Color) -> void:
	var cuts: Array = []
	for a: Dictionary in holes.rear:
		var rel: Vector3 = (a.o as Vector3) - f.origin
		var c: Dictionary = {"c": rel.dot(f.u_dir), "w": float(a.w), "bottom": (a.o as Vector3).y, "top": (a.o as Vector3).y + float(a.h)}
		cuts.append(c)
		if a.kind == "door":
			var dt: float = minf(c.top, top)
			f.box(shell, c.c - c.w * 0.5, c.bottom, d1 - InteriorAssembler.DOOR_BACK_M, c.c + c.w * 0.5, dt, d1,
				InteriorAssembler.DOOR_COLOR)
	for r: Array in _solid(ua, ub, y, top, cuts):
		f.box(shell, r[0], r[2], d0, r[1], r[3], d1, col)


## The solid parts of a wall from a to b along it and y to top, with openings {c, w, bottom, top}:
## [a, b, y0, y1] rects, column by column between the openings' edges.
static func _solid(a: float, b: float, y: float, top: float, holes: Array) -> Array:
	var lo: float = minf(a, b)
	var hi: float = maxf(a, b)
	var cuts: Array[float] = [lo, hi]
	for h: Dictionary in holes:
		cuts.append(clampf(h.c - h.w * 0.5, lo, hi))
		cuts.append(clampf(h.c + h.w * 0.5, lo, hi))
	cuts.sort()
	var out: Array = []
	for i: int in cuts.size() - 1:
		var p: float = cuts[i]
		var q: float = cuts[i + 1]
		if q - p < 0.001:
			continue
		var m: float = (p + q) * 0.5
		var gaps: Array = []
		for h: Dictionary in holes:
			if absf(m - float(h.c)) < float(h.w) * 0.5:
				gaps.append([clampf(h.bottom, y, top), clampf(h.top, y, top)])
		gaps.sort_custom(func(g0: Array, g1: Array) -> bool: return g0[0] < g1[0])
		gaps.append([top, top])
		var from: float = y
		for g: Array in gaps:
			if g[0] - from > 0.001:
				out.append([p, q, from, g[0]])
			from = maxf(from, g[1])
	return out
