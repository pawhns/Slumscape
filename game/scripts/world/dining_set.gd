class_name DiningSet
extends RefCounted
## Where a walk-up kitchen's table and chairs stand (furn_table_a, furn_chair_a), and whether a room
## still has a walk line between its doorways (PASS_R wide, the player's radius and a little).
## Pure layout in WalkupKit's plan space (u across, d along), no nodes, so it is unit tested.
##
## The table goes where the most chairs fit round it, one a side, out of the doorway clearances and
## the floor kept in front of the kitchen run (taken). With fewer than four chairs it prefers a spot
## pushed against a wall, as a small kitchen's table is; with four it stands free, nearer the middle.
## A spot is kept only if every doorway of the room can still reach every other one past the run,
## the table and the chairs. Each chair is pulled out a little and turned a few degrees by the flat's
## own seed, so no two kitchens set their chairs alike.

const STEP_M: float = 0.05    ## the table's spots are tried on this grid
const CELL_M: float = 0.1     ## the walk-line check's grid
const PASS_R: float = 0.32    ## free floor a walk line needs each side of its centre (player radius 0.3)
const JITTER_PULL_M: float = 0.08
const JITTER_YAW_DEG: float = 7.0


## r: the room. inset: kept from its edges (half a partition and a gap). spec: {table: {scene, size},
## chair: {scene, size, back, tuck}, min_chairs, max_chairs}; a piece's size is (width, height, depth)
## with its front on +Z, the chair's "back" its pivot to its back edge (its front edge is size.z - back
## from the pivot) and "tuck" how far its front goes under the table. taken: rects that must stay free
## (doorway clearances, the run and the floor in front of it); solid: what stands in a walk line (the
## run). doors: a point in each doorway of the room. aisles: the floor in front of the run: the table
## keeps out of it, a chair may stand in it (chairs get moved; the walk line check still counts them).
## Returns [{piece: "table"|"chair", u, d, front,
## yaw}] (front the plan direction the piece's +Z faces, yaw an extra turn in radians), empty when no
## spot takes min_chairs.
static func place(r: Rect2, inset: float, spec: Dictionary, taken: Array[Rect2], solid: Array[Rect2], doors: Array[Vector2], seed: int, aisles: Array[Rect2] = []) -> Array:
	var table: Dictionary = spec["table"]
	var chair: Dictionary = spec["chair"]
	var ts: Vector3 = table["size"]
	var cs: Vector3 = chair["size"]
	var c_back: float = float(chair.get("back", cs.z * 0.5))
	var tuck: float = float(chair.get("tuck", 0.0))
	var room: Rect2 = r.grow(-inset)
	var cands: Array = []
	for along_u: bool in [true, false]:
		var half := Vector2(ts.x, ts.z) * 0.5 if along_u else Vector2(ts.z, ts.x) * 0.5
		if half.x * 2.0 > room.size.x or half.y * 2.0 > room.size.y:
			continue
		for u: float in _steps(room.position.x + half.x, room.end.x - half.x):
			for d: float in _steps(room.position.y + half.y, room.end.y - half.y):
				var t_rect := Rect2(u - half.x, d - half.y, half.x * 2.0, half.y * 2.0)
				if _hits(t_rect, taken) or _hits(t_rect, aisles):
					continue
				var chairs: Array = []
				for n: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
					var edge: float = absf(n.x) * half.x + absf(n.y) * half.y
					var c: Vector2 = Vector2(u, d) + n * (edge + cs.z - c_back - tuck)
					var c_rect: Rect2 = _chair_rect(c, n, cs, c_back)
					if room.encloses(c_rect) and not _hits(c_rect, taken):
						chairs.append({"n": n, "at": c, "long": absf(n.x) * half.x < absf(n.y) * half.y + 0.001})
				var against: bool = t_rect.position.x <= room.position.x + 0.001 or t_rect.end.x >= room.end.x - 0.001 \
					or t_rect.position.y <= room.position.y + 0.001 or t_rect.end.y >= room.end.y - 0.001
				var k: int = mini(chairs.size(), int(spec.get("max_chairs", 4)))
				if k < int(spec.get("min_chairs", 2)):
					continue
				var score: float = k * 10.0
				if k < 4 and against:
					score += 2.0
				score -= Vector2(u, d).distance_to(room.get_center()) * (0.5 if k >= 4 else 0.1)
				cands.append({"score": score, "u": u, "d": d, "along_u": along_u, "rect": t_rect, "chairs": chairs, "k": k})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for cand: Dictionary in cands:
		var chairs: Array = cand.chairs.duplicate()
		chairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.long and not b.long)   # long sides first
		chairs.resize(cand.k)
		var blocks: Array[Rect2] = solid.duplicate()
		blocks.append(cand.rect)
		for c: Dictionary in chairs:
			blocks.append(_chair_rect(c.at, c.n, cs, c_back))
		if not connected(r, inset - 0.05, blocks, doors):
			continue
		var out: Array = [{"piece": "table", "u": cand.u, "d": cand.d, "front": Vector2(0, 1) if cand.along_u else Vector2(1, 0), "yaw": 0.0}]
		for c: Dictionary in chairs:
			var pull: float = rng.randf_range(0.0, JITTER_PULL_M)
			var yaw: float = deg_to_rad(rng.randf_range(-JITTER_YAW_DEG, JITTER_YAW_DEG))
			var at: Vector2 = c.at + (c.n as Vector2) * pull
			var moved: Rect2 = _chair_rect(at, c.n, cs, c_back).grow(0.03)   # the turn sweeps a little wider
			var others: Array[Rect2] = blocks.duplicate()
			others.erase(_chair_rect(c.at, c.n, cs, c_back))
			others.append(moved)
			if not (r.grow(-inset).encloses(moved) and not _hits(moved, taken) and connected(r, inset - 0.05, others, doors)):
				at = c.at
				pull = 0.0
				yaw *= 0.5
			out.append({"piece": "chair", "u": at.x, "d": at.y, "front": -(c.n as Vector2), "yaw": yaw})
		return out
	return []


## Every doorway point reaches every other over floor that keeps PASS_R from the room's edges (less
## edge_in, where the wall face is) and from every block. Rooms with fewer than two doorways pass.
static func connected(r: Rect2, edge_in: float, blocks: Array[Rect2], doors: Array[Vector2]) -> bool:
	if doors.size() < 2:
		return true
	var nx: int = maxi(1, int(r.size.x / CELL_M))
	var ny: int = maxi(1, int(r.size.y / CELL_M))
	var free := PackedByteArray()
	free.resize(nx * ny)
	var walk: Rect2 = r.grow(-(edge_in + PASS_R))
	for j: int in ny:
		for i: int in nx:
			var p := Vector2(r.position.x + (i + 0.5) * r.size.x / nx, r.position.y + (j + 0.5) * r.size.y / ny)
			var ok: bool = walk.has_point(p)
			if ok:
				for b: Rect2 in blocks:
					if b.grow(PASS_R).has_point(p):
						ok = false
						break
			free[j * nx + i] = 1 if ok else 0
	var seeds: Array[int] = []
	for dp: Vector2 in doors:
		var best: int = -1
		var best_d: float = INF
		for j: int in ny:   # the nearest free cell to the doorway, within reach of it
			for i: int in nx:
				if free[j * nx + i] == 0:
					continue
				var p := Vector2(r.position.x + (i + 0.5) * r.size.x / nx, r.position.y + (j + 0.5) * r.size.y / ny)
				var dd: float = p.distance_to(dp)
				if dd < best_d:
					best_d = dd
					best = j * nx + i
		if best < 0 or best_d > PASS_R + edge_in + 0.25:
			return false
		seeds.append(best)
	var seen := PackedByteArray()
	seen.resize(nx * ny)
	var todo: Array[int] = [seeds[0]]
	seen[seeds[0]] = 1
	while not todo.is_empty():
		var c: int = todo.pop_back()
		var ci: int = c % nx
		var cj: int = c / nx
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var i: int = ci + o.x
			var j: int = cj + o.y
			if i < 0 or j < 0 or i >= nx or j >= ny:
				continue
			var k: int = j * nx + i
			if free[k] == 1 and seen[k] == 0:
				seen[k] = 1
				todo.append(k)
	for s: int in seeds:
		if seen[s] == 0:
			return false
	return true


## A point in each doorway of room r: the middle of each clearance that reaches into it, pulled
## inside the room.
static func doors_of(r: Rect2, clear: Array[Rect2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c: Rect2 in clear:
		var x: Rect2 = c.intersection(r)
		if x.has_area():
			out.append(x.get_center())
	return out


## The strip of floor ahead of a fitted piece's footprint, `depth` deep, as wide as the piece.
static func ahead(rect: Rect2, front: Vector2, depth: float) -> Rect2:
	if front.y > 0.5:
		return Rect2(rect.position.x, rect.end.y, rect.size.x, depth)
	if front.y < -0.5:
		return Rect2(rect.position.x, rect.position.y - depth, rect.size.x, depth)
	if front.x > 0.5:
		return Rect2(rect.end.x, rect.position.y, depth, rect.size.y)
	return Rect2(rect.position.x - depth, rect.position.y, depth, rect.size.y)


## The doorway clearances for a table. A leaf swings into one side only (WalkupKit.leaf opens it 95
## degrees one way): that side keeps its full clearance, the other side and both sides of an open
## doorway (no leaf) only `shallow`, room to step through; the walk line check keeps the way past.
## walls: the planner's walls; clear: what ApartmentPlanner.clearances made from them (anything that
## matches no door, a fire-escape window's, is kept as it is). u_dir, d_dir: the plan frame's axes.
static func table_clearances(clear: Array[Rect2], walls: Array, full: float, shallow: float, u_dir: Vector3, d_dir: Vector3) -> Array[Rect2]:
	var out: Array[Rect2] = clear.duplicate()
	for wl: Dictionary in walls:
		var a: Vector2 = wl.a
		var dir: Vector2 = ((wl.b as Vector2) - a).normalized()
		var n := Vector2(-dir.y, dir.x)
		# the side the open leaf points to, in plan: the leaf's yaw + 95 degrees turns its world
		# direction (x, z) to (z, -x)
		var along: Vector3 = u_dir * dir.x + d_dir * dir.y
		var open_w := Vector3(along.z, 0.0, -along.x)
		var swing_pos: bool = Vector2(open_w.dot(u_dir), open_w.dot(d_dir)).dot(n) > 0.0
		for dr: Dictionary in wl.doors:
			var c: Vector2 = a + dir * float(dr.at)
			var half: Vector2 = dir * (float(dr.w) * 0.5 + 0.1)
			var was: Rect2 = Rect2(c - half - n * full, Vector2.ZERO).expand(c + half + n * full)
			var leaf: bool = bool(dr.get("leaf", false))
			var pos: float = full if leaf and swing_pos else shallow
			var neg: float = full if leaf and not swing_pos else shallow
			for i: int in out.size():
				if out[i].is_equal_approx(was):
					out[i] = Rect2(c - half - n * neg, Vector2.ZERO).expand(c + half + n * pos)
	return out


static func _chair_rect(c: Vector2, n: Vector2, cs: Vector3, back: float) -> Rect2:
	# the chair faces -n (toward the table): its front edge cs.z - back toward the table, its back
	# edge `back` away from it
	var front: float = cs.z - back
	var a: Vector2 = c - n * front
	var b: Vector2 = c + n * back
	var side := Vector2(-n.y, n.x) * cs.x * 0.5
	return Rect2(a, Vector2.ZERO).expand(b).expand(a + side).expand(a - side).expand(b + side).expand(b - side)


static func _hits(rect: Rect2, rects: Array[Rect2]) -> bool:
	var g: Rect2 = rect.grow(-0.001)
	for c: Rect2 in rects:
		if c.intersects(g):
			return true
	return false


static func _steps(a: float, b: float) -> Array[float]:
	var out: Array[float] = []
	if b < a - 0.0001:
		return out
	var x: float = a
	while x < b - 0.0001:
		out.append(x)
		x += STEP_M
	out.append(b)
	return out
