class_name RadiatorFit
extends RefCounted
## Places a room's cast-iron radiator (furn_radiator_a_*) the way a 1920s steam fitter did: under a
## window on an outside wall, centred on it, the longest of the lengths that fits under the window
## and the sill; with no window free, against an outside wall, failing that any wall, as far from the
## doorways as it can stand (the 8 sections, or the 5 in a small kitchen). Doorway
## clearances (which hold each leaf's swing), the way to a fire-escape window and pieces placed earlier
## are in taken and stay free. Pure plan maths: returns the placement, the caller instances the scene.
##
## spec: {variants: [{scene, size: Vector3(length, height, depth)}] longest first, gap: metres between
## the radiator's back and the wall (the pipes' room), min_area: rooms smaller than this get none,
## door_m: optional, a plain-wall radiator stands at least this far from every doorway (a kitchen's:
## closer, it is in the way of the cook coming in; the flat's other rooms take it instead)}.
## windows: [{rect, sill}] in plan space, rect the
## window's span on its wall reaching into the room (OuterLining.window_spans, front_spans). bounds: the
## flat's outline (an edge on it is an outside wall). Returns {scene, u, d, front: Vector2, rect, fit: &"window", &"outer_wall" or &"inner_wall"} with
## (u, d) the pivot (the mesh's centre) and front the plan direction its front faces, or {}.

const STEP_M: float = 0.05     ## slide along a wall
const SILL_CLEAR_M: float = 0.03   ## the radiator's top stays this far under the sill
const OVERHANG_M: float = 0.1  ## how far a radiator may run past its window's jambs


## The room's four walls as {a, b: plan points along the wall, in: plan direction into the room,
## outer: on the flat's outline}. inset: the partition's half thickness.
static func walls_of(r: Rect2, bounds: Rect2, inset: float) -> Array:
	# each wall line stops short of the walls across its ends by their half thickness
	var eps: float = 0.05
	var x0: float = r.position.x + inset
	var x1: float = r.end.x - inset
	var y0: float = r.position.y + inset
	var y1: float = r.end.y - inset
	var out: Array = []
	out.append({"a": Vector2(x0, y0), "b": Vector2(x1, y0), "in": Vector2(0, 1),
		"outer": absf(r.position.y - bounds.position.y) < eps})
	out.append({"a": Vector2(x0, y1), "b": Vector2(x1, y1), "in": Vector2(0, -1),
		"outer": absf(r.end.y - bounds.end.y) < eps})
	out.append({"a": Vector2(x0, y0), "b": Vector2(x0, y1), "in": Vector2(1, 0),
		"outer": absf(r.position.x - bounds.position.x) < eps})
	out.append({"a": Vector2(x1, y0), "b": Vector2(x1, y1), "in": Vector2(-1, 0),
		"outer": absf(r.end.x - bounds.end.x) < eps})
	return out


## keeps_path: optional, foot -> bool, false when a radiator there would cut the room's walk line.
## doors: the room's doorways as plan points (DiningSet.doors_of); a plain-wall radiator stands as far
## from them as it can.
static func place(r: Rect2, bounds: Rect2, inset: float, spec: Dictionary, windows: Array, taken: Array[Rect2],
		keeps_path: Callable = Callable(), doors: Array = []) -> Dictionary:
	var variants: Array = spec["variants"]
	var gap: float = float(spec.get("gap", 0.05))
	if r.get_area() < float(spec.get("min_area", 0.0)):
		return {}   # a kitchenette off a studio: the studio's own radiator heats it
	var walls: Array = walls_of(r, bounds, inset)
	# under a window: the widest windows first, the longest radiator that fits each
	var mine: Array = []
	for w: Dictionary in windows:
		var wr: Rect2 = w.rect
		if not wr.grow(-0.01).intersects(r):
			continue
		for wl: Dictionary in walls:
			if wl.outer and _on_wall(wr, wl):
				mine.append({"win": w, "wall": wl})
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _span(a.win.rect, a.wall).y > _span(b.win.rect, b.wall).y)
	for m: Dictionary in mine:
		var span: Vector2 = _span(m.win.rect, m.wall)   # (centre, width) along the wall
		for v: Dictionary in variants:
			var size: Vector3 = v["size"]
			if size.x > span.y + OVERHANG_M * 2.0 or size.y > float(m.win.sill) - SILL_CLEAR_M:
				continue
			# centred, then sliding toward either jamb while it still stands under the window
			var slack: float = maxf(0.0, (span.y - size.x) * 0.5 + OVERHANG_M)
			var k: int = 0
			while k * STEP_M <= slack + 1e-4:
				for sgn: float in ([1.0] if k == 0 else [-1.0, 1.0]):
					var res: Dictionary = _try(m.wall, span.x + sgn * k * STEP_M, v, gap, taken, keeps_path)
					if not res.is_empty():
						res["fit"] = &"window"
						return res
				k += 1
	# no window free: an outside wall, then an inside one; the plain-wall length, then the smallest. Of
	# every free spot on those walls, the one farthest from the room's doorways (round 1 put some right
	# beside the door, the first free spot from the wall's end)
	if bool(spec.get("windows_only", false)):
		return {}
	var plain: Array = variants.slice(maxi(0, variants.size() - 2))
	var door_m: float = float(spec.get("door_m", 0.0))
	for want_outer: bool in [true, false]:
		for v: Dictionary in plain:
			var best: Dictionary = {}
			var best_far: float = -1.0
			for wl: Dictionary in walls:
				if bool(wl.outer) != want_outer:
					continue
				var length: float = (wl.a as Vector2).distance_to(wl.b)
				var half: float = (v["size"] as Vector3).x * 0.5
				var s: float = half
				while s <= length - half + 1e-4:
					var res: Dictionary = _try(wl, s, v, gap, taken, keeps_path)
					if not res.is_empty():
						var far: float = _far_from(res.rect, doors)
						if far >= door_m and far > best_far + 1e-4:
							best_far = far
							best = res
					s += STEP_M
			if not best.is_empty():
				best["fit"] = &"outer_wall" if want_outer else &"inner_wall"
				return best
	return {}


## How far a footprint stands from the nearest doorway (plan points), INF with none.
static func _far_from(rect: Rect2, doors: Array) -> float:
	var far: float = INF
	for dp: Vector2 in doors:
		var q := Vector2(clampf(dp.x, rect.position.x, rect.end.x), clampf(dp.y, rect.position.y, rect.end.y))
		far = minf(far, q.distance_to(dp))
	return far


## Whether a window's span lies on this wall (its rect touches the wall line, across the wall).
static func _on_wall(wr: Rect2, wl: Dictionary) -> bool:
	var a: Vector2 = wl.a
	var n: Vector2 = wl["in"]
	if n.x == 0.0:
		var line: float = a.y
		return absf(wr.position.y - line) < 0.25 or absf(wr.end.y - line) < 0.25
	return absf(wr.position.x - a.x) < 0.25 or absf(wr.end.x - a.x) < 0.25


## A window's (centre, width) along the wall, measured from the wall's a end.
static func _span(wr: Rect2, wl: Dictionary) -> Vector2:
	var a: Vector2 = wl.a
	var n: Vector2 = wl["in"]
	if n.x == 0.0:
		return Vector2(wr.get_center().x - a.x, wr.size.x)
	return Vector2(wr.get_center().y - a.y, wr.size.y)


## The radiator's centre s metres along the wall from its a end: free of taken and inside the wall's
## length, or {}.
static func _try(wl: Dictionary, s: float, v: Dictionary, gap: float, taken: Array[Rect2], keeps_path: Callable) -> Dictionary:
	var size: Vector3 = v["size"]
	var a: Vector2 = wl.a
	var b: Vector2 = wl.b
	var along: Vector2 = (b - a).normalized()
	var n: Vector2 = wl["in"]
	var length: float = a.distance_to(b)
	if s - size.x * 0.5 < -1e-4 or s + size.x * 0.5 > length + 1e-4:
		return {}
	var c: Vector2 = a + along * s + n * (gap + size.z * 0.5)
	var half := Vector2(absf(along.x) * size.x + absf(n.x) * size.z, absf(along.y) * size.x + absf(n.y) * size.z) * 0.5
	var foot := Rect2(c - half, half * 2.0).expand(a + along * s)   # the gap behind it, to the wall, too
	if taken.any(func(t: Rect2) -> bool: return t.intersects(foot)):
		return {}
	if keeps_path.is_valid() and not bool(keeps_path.call(foot)):
		return {}
	return {"scene": v["scene"], "u": c.x, "d": c.y, "front": n, "rect": foot}
