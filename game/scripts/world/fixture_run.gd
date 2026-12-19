class_name FixtureRun
extends RefCounted
## Places a run of fitted pieces (a kitchen: fridge, sink counter, stove) the way a kitchen is fitted:
## backs on one wall, side by side, starting in a corner, fronts into the room. If no wall takes the
## whole run, it turns the corner (the first piece on the next wall, an L) and only then falls back to
## each piece on its own. Doorway clearances and windows the piece would stand in front of are kept
## free. Pure plan maths: returns placements, the caller instances the scenes.
##
## A run piece: {name, scene, size: Vector3(width, height, depth), back: pivot to back face}, and
## optionally alt: a smaller piece of the same kind (the 1.4 m sink counter for the 2.2 m one) used
## when the run with the full piece leaves that piece out, and clear: metres of floor kept free in
## front of it (a basin you stand at), reserved with the piece; front: metres of floor in front of it
## that no other piece of the same run may stand in (a toilet's knee room; a doorway's clearance may
## share it); rank: placed before others (lower first) when pieces go one by one, and kept first
## when a run cannot hold every piece; tint: &"china" has the caller colour it with the flat's enamel.
## Plan space is WalkupKit's (u across, d along). Returns [{piece, u, d, front: Vector2}] with (u, d)
## the piece's pivot and front the plan direction its front faces; empty when nothing fits.

const GAP_M: float = 0.005    ## between neighbours in the run
const STEP_M: float = 0.05    ## slide along a wall when the corner is taken
const SHAVE_M: float = 0.05   ## of a doorway clearance's margin a fitted piece may stand in


## room_walls: walls_of(). taken: rects that must stay free (doorways, earlier pieces); placed pieces
## are appended. windows: [{rect, sill}] a piece taller than sill must not stand in.
static func place(room_walls: Array, run: Array, taken: Array[Rect2], windows: Array) -> Array:
	var best: Array = _place(room_walls, run, taken, windows)
	var swapped: Array = run.map(func(p: Dictionary) -> Dictionary:
		return p["alt"] if p.has("alt") and not best.any(func(pl: Dictionary) -> bool: return pl.piece == p) else p)
	if swapped != run:   # a piece with a smaller sister was left out: try the run with the sister
		var again: Array = _place(room_walls, swapped, taken, windows)
		# a kitchen needs its sink more than its fridge: the run with the smaller sister wins if it
		# places her and leaves out at most one piece more
		var sister: bool = again.any(func(pl: Dictionary) -> bool: return not run.has(pl.piece))
		if again.size() > best.size() or (sister and again.size() >= best.size() - 1):
			best = again
	for pl: Dictionary in best:
		taken.append(pl.rect)
		if (pl.zone as Rect2).has_area():   # later runs keep out of a toilet's knee room too
			taken.append(pl.zone)
	return best


static func _place(room_walls: Array, run: Array, taken: Array[Rect2], windows: Array) -> Array:
	var walls: Array = room_walls.duplicate()
	walls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.length > b.length)
	# the whole run straight along one wall, the nearest a corner it can start
	var best: Array = []
	var best_slide: float = INF
	for w: Dictionary in walls:
		for rev: bool in [false, true]:
			var order: Array = run.duplicate()
			if rev:
				order.reverse()
			var res: Dictionary = _straight(w, order, rev, taken, windows)
			if not res.is_empty() and res.slide < best_slide:
				best = res.out
				best_slide = res.slide
		if not best.is_empty():
			break   # the longest wall that takes it
	if best.is_empty() and run.size() > 2:   # an L: one end piece round the corner, either end
		best = _corner(walls, run, taken, windows)
		if best.is_empty():
			var back_run: Array = run.duplicate()
			back_run.reverse()
			best = _corner(walls, back_run, taken, windows)
	if best.is_empty() and run.size() > 2:   # the largest piece with one neighbour, the other alone
		var big: int = _largest(run)
		for pair: Array in [[big - 1, big], [big, big + 1]]:
			if pair[0] < 0 or pair[1] >= run.size():
				continue
			var two: Array = [run[pair[0]], run[pair[1]]]
			for w: Dictionary in walls:
				for rev: bool in [false, true]:
					var order: Array = two.duplicate()
					if rev:
						order.reverse()
					var res: Dictionary = _straight(w, order, rev, taken, windows)
					if not res.is_empty():
						best = res.out
						break
				if not best.is_empty():
					break
			if not best.is_empty():
				break
	# whatever is still out: piece by piece on any wall, by rank (lower first, default 0: a toilet before
	# the tub, so a small bath keeps its toilet), then the largest (the sink counter) first. When that
	# order leaves a piece out (in a run that ranks its pieces), the other orders are tried too (a tub
	# that takes the only long wall before the toilet finds its corner), and the one that fits most
	# wins, so long as it still holds every piece the rank order held
	var rest: Array = run.filter(func(p: Dictionary) -> bool: return not best.any(func(pl: Dictionary) -> bool: return pl.piece == p))
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a.get("rank", 0))
		var rb: int = int(b.get("rank", 0))
		return ra < rb if ra != rb else (a.size as Vector3).x > (b.size as Vector3).x)
	var first: Array = _one_by_one(walls, rest, taken, windows, best)
	var ranked_run: bool = run.any(func(p: Dictionary) -> bool: return int(p.get("rank", 0)) < 0)
	if ranked_run and first.size() < rest.size() and rest.size() <= 3:
		var kept: Array = first.map(func(pl: Dictionary) -> Dictionary: return pl.piece)
		for order: Array in _orders(rest):
			var got: Array = _one_by_one(walls, order, taken, windows, best)
			var held: Array = got.map(func(pl: Dictionary) -> Dictionary: return pl.piece)
			if got.size() > first.size() and kept.all(func(p: Dictionary) -> bool: return held.has(p)):
				first = got
				kept = held
	best.append_array(first)
	# a run still short a piece: every piece on its own, from scratch, wins when it fits more, or as
	# many with more of the ranked pieces (a bath keeps toilet and basin before its tub)
	if ranked_run and best.size() < run.size() and run.size() <= 3:
		for order: Array in _orders(run):
			var got: Array = _one_by_one(walls, order, taken, windows, [])
			if got.size() > best.size() or (got.size() == best.size() and _ranked(got) > _ranked(best)):
				best = got
	return best


## How many of the placed pieces carry a rank below 0.
static func _ranked(pls: Array) -> int:
	return pls.filter(func(pl: Dictionary) -> bool: return int((pl.piece as Dictionary).get("rank", 0)) < 0).size()


## Each piece of order on its own, on the first wall that takes it, beside what is already placed.
static func _one_by_one(walls: Array, order: Array, taken: Array[Rect2], windows: Array, placed: Array) -> Array:
	var out: Array = []
	for p: Dictionary in order:
		for w: Dictionary in walls:
			var res: Dictionary = {}
			for rev: bool in [false, true]:
				res = _straight(w, [p], rev, taken + _rects(placed + out), windows, 0.0, placed + out)
				if not res.is_empty():
					break
			if not res.is_empty():
				out.append_array(res.out)
				break
	return out


## Every order of up to three pieces, the given one first.
static func _orders(ps: Array) -> Array:
	if ps.size() <= 1:
		return [ps]
	var out: Array = []
	for i: int in ps.size():
		var others: Array = ps.duplicate()
		others.remove_at(i)
		for tail: Array in _orders(others):
			out.append([ps[i]] + tail)
	return out


## The pieces side by side on wall w, from its s0 end (from its s1 end when from_end), slid away from
## the corner until they fit. Returns {out, slide} or {}.
static func _straight(w: Dictionary, order: Array, from_end: bool, taken: Array[Rect2], windows: Array, start_off: float = 0.0, peers: Array = []) -> Dictionary:
	var total: float = -GAP_M
	for p: Dictionary in order:
		total += (p.size as Vector3).x + GAP_M
	var room: float = float(w.length) - start_off - total
	var slide: float = 0.0
	while slide <= room + 0.0001:
		var out: Array = []
		var s: float = float(w.s0) + start_off + slide if not from_end else float(w.s1) - start_off - slide - total
		var ok: bool = true
		var placed: Array[Rect2] = []
		for p: Dictionary in order:
			var pl: Dictionary = _at(w, s, p)
			if not _covered(w, s, s + (p.size as Vector3).x) or not _free(pl, taken, placed, windows) or not _room_in_front(pl, peers + out):
				ok = false
				break
			out.append(pl)
			placed.append(pl.rect)
			s += (p.size as Vector3).x + GAP_M
		if ok:
			return {"out": out, "slide": slide}
		slide += STEP_M
	return {}


## The run turning a corner: all but the first piece straight from a corner of one wall, the first
## piece on the wall meeting it there, clear of the run's depth.
static func _corner(walls: Array, run: Array, taken: Array[Rect2], windows: Array) -> Array:
	var head: Dictionary = run[0]
	var rest: Array = run.slice(1)
	var depth: float = 0.0
	for p: Dictionary in rest:
		depth = maxf(depth, (p.size as Vector3).z)
	for w: Dictionary in walls:
		for from_end: bool in [false, true]:
			var order: Array = rest.duplicate()
			if not from_end:
				order.reverse()   # the stove takes the corner, the counter beside it (developer 2026-12-13)
			var res: Dictionary = _straight(w, order, from_end, taken, windows)
			if res.is_empty() or float(res.slide) > 0.0001:
				continue
			# the corner the run starts in, and the wall through it
			var corner_s: float = float(w.s1) if from_end else float(w.s0)
			for w2: Dictionary in walls:
				if w2.along_u == w.along_u or absf(float(w2.line) - corner_s) > 0.001:
					continue
				var near_start: bool = absf(float(w.line) - float(w2.s0)) < absf(float(w.line) - float(w2.s1))
				var blocked: Array[Rect2] = taken + _rects(res.out)
				# the fridge stands in the far corner of the side wall (developer 2026-12-13), so the
				# counter's end stays open to work at; beside the run only when that corner is taken
				var side: Dictionary = _straight(w2, [head], near_start, blocked, windows, 0.0, res.out)
				if side.is_empty() or float(side.slide) > 0.0001:
					side = _straight(w2, [head], not near_start, blocked, windows, depth + GAP_M, res.out)
				if not side.is_empty():
					return side.out + res.out
	return []


## A piece with its back on wall w, its left end (along the wall) at s.
static func _at(w: Dictionary, s: float, p: Dictionary) -> Dictionary:
	var size: Vector3 = p.size
	var inward: Vector2 = w.inward
	var line: float = w.line
	var back: float = float(p.get("back", size.z * 0.5))
	var deep: float = size.z + float(p.get("clear", 0.0))   # the piece and the floor kept in front of it
	var mid: float = s + size.x * 0.5
	var rect: Rect2
	var pivot: Vector2
	if w.along_u:
		var d_lo: float = line if inward.y > 0.0 else line - deep
		rect = Rect2(s, d_lo, size.x, deep)
		pivot = Vector2(mid, line + inward.y * back)
	else:
		var u_lo: float = line if inward.x > 0.0 else line - deep
		rect = Rect2(u_lo, s, deep, size.x)
		pivot = Vector2(line + inward.x * back, mid)
	var zone := Rect2()
	var fr: float = float(p.get("front", 0.0))
	if fr > 0.0:   # the strip of floor beyond the piece's front, as wide as the piece
		var face: float = line + (inward.y if w.along_u else inward.x) * deep
		if w.along_u:
			zone = Rect2(s, minf(face, face + inward.y * fr), size.x, fr)
		else:
			zone = Rect2(minf(face, face + inward.x * fr), s, fr, size.x)
	return {"piece": p, "u": pivot.x, "d": pivot.y, "front": inward, "rect": rect, "zone": zone}


## Neither stands in the other's room in front (pieces with a front strip, against the run's others).
static func _room_in_front(pl: Dictionary, peers: Array) -> bool:
	var z: Rect2 = pl.zone
	var r: Rect2 = (pl.rect as Rect2).grow(-0.001)
	for o: Dictionary in peers:
		if z.has_area() and z.grow(-0.001).intersects(o.rect):
			return false
		if (o.zone as Rect2).has_area() and (o.zone as Rect2).grow(-0.001).intersects(r):
			return false
	return true


static func _free(pl: Dictionary, taken: Array[Rect2], placed: Array[Rect2], windows: Array) -> bool:
	var rect: Rect2 = (pl.rect as Rect2).grow(-0.001)
	for c: Rect2 in taken:   # a doorway's clearance runs 0.1 m past its opening: a fitted end may take half
		if c.grow(-SHAVE_M).intersects(rect):
			return false
	for c: Rect2 in placed:
		if c.intersects(rect):
			return false
	var h: float = ((pl.piece as Dictionary).size as Vector3).y
	for wn: Dictionary in windows:
		if h > float(wn.sill) - 0.02 and (wn.rect as Rect2).intersects(rect):
			return false
	return true


## The wall is really there behind the whole of s0..s1.
static func _covered(w: Dictionary, s0: float, s1: float) -> bool:
	for c: Array in w.cover:
		if s0 >= float(c[0]) - 0.06 and s1 <= float(c[1]) + 0.06:
			return true
	return false


static func _largest(run: Array) -> int:
	var k: int = 0
	for i: int in run.size():
		if (run[i].size as Vector3).x > (run[k].size as Vector3).x:
			k = i
	return k


static func _rects(pls: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for pl: Dictionary in pls:
		out.append(pl.rect)
	return out


## The walls of room r a run can stand against: each edge's face line (half a partition in from the
## edge where a planner wall's centre line runs along it), its direction, inward normal, span and the
## stretches of it that are really wall (cover). An edge on the flat's bounds is an outer wall, all
## of it; an inner edge is wall only where a planner wall runs (a studio's kitchen open to its living
## room has none there).
static func walls_of(r: Rect2, walls: Array, bounds: Rect2, half_wall: float) -> Array:
	# edge: [along_u, coordinate, inward, span lo, span hi]
	var edges: Array = [[true, r.position.y, Vector2(0, 1)], [true, r.end.y, Vector2(0, -1)],
		[false, r.position.x, Vector2(1, 0)], [false, r.end.x, Vector2(-1, 0)]]
	var out: Array = []
	for e: Array in edges:
		var along_u: bool = e[0]
		var at: float = e[1]
		var lo: float = r.position.x if along_u else r.position.y
		var hi: float = r.end.x if along_u else r.end.y
		var cover: Array = []
		var inset: float = 0.0
		var outer: bool = absf(at - (bounds.position.y if along_u else bounds.position.x)) < 0.01 \
			or absf(at - (bounds.end.y if along_u else bounds.end.x)) < 0.01
		if outer:
			cover.append([lo, hi])
		# a wall whose centre runs half a partition outside the edge (the stair hall's wall beside a flat
		# shifted past it) has its face on the edge: it counts, with no inset
		var outside: float = at - (e[2] as Vector2).dot(Vector2.ONE) * half_wall
		for wl: Dictionary in walls:
			var a: Vector2 = wl.a
			var b: Vector2 = wl.b
			var c: float = a.y if along_u else a.x
			var straight: bool = absf(a.y - b.y) < 0.001 if along_u else absf(a.x - b.x) < 0.001
			var centred: bool = straight and absf(c - at) < 0.01
			var faced: bool = straight and half_wall > 0.0 and absf(c - outside) < 0.01
			if not (centred or faced):
				continue
			var w0: float = maxf(minf(a.x, b.x) if along_u else minf(a.y, b.y), lo)
			var w1: float = minf(maxf(a.x, b.x) if along_u else maxf(a.y, b.y), hi)
			if w1 - w0 > 0.01:
				cover.append([w0, w1])
				inset = half_wall if centred else maxf(inset, 0.0)
		var line: float = at + (e[2] as Vector2).dot(Vector2.ONE) * (inset + GAP_M)
		out.append({"along_u": along_u, "line": line, "inward": e[2], "cover": cover, "lo": lo, "hi": hi})
	# each wall's usable span stops at the faces of the walls across its ends
	for w: Dictionary in out:
		var s0: float = w.lo
		var s1: float = w.hi
		for o: Dictionary in out:
			if o.along_u == w.along_u:
				continue
			if absf(float(o.line) - s0) < half_wall + GAP_M + 0.011 and (o.inward as Vector2).dot(Vector2.ONE) > 0.0:
				s0 = o.line
			if absf(float(o.line) - s1) < half_wall + GAP_M + 0.011 and (o.inward as Vector2).dot(Vector2.ONE) < 0.0:
				s1 = o.line
		w["s0"] = s0
		w["s1"] = s1
		w["length"] = s1 - s0
	return out.filter(func(w: Dictionary) -> bool: return not (w.cover as Array).is_empty())
