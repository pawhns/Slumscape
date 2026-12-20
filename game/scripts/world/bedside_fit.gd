class_name BedsideFit
extends RefCounted
## Places a bedroom's nightstands (furn_nightstand_a, _b) where people keep them: beside the bed's head,
## backs on the same wall as the headboard, a hand's gap from the mattress, facing the same way as the
## bed. One or a matching pair: a pair when both sides are free and the household's roll says so. A
## single one goes on the side that keeps clear of the windows (the radiator's spot) and stands farther
## from the doorways. Doorway clearances (with each leaf's swing), the way to a fire-escape window and
## pieces placed earlier are in taken and stay free; the room's walk line between its doorways
## survives (DiningSet.connected). Pure plan maths: returns placements, the caller instances the scenes.
##
## spec: {of: the bed's piece name, gap: metres between the nightstand and the bed, pair_chance: share
## of households with a pair where both sides fit, variants: [{scene, size: Vector3(width, height,
## depth)}] picked one per household}.

const WALL_TOL_M: float = 0.03   ## the bed's head counts as on its wall within this


## bed: {rect: the bed's plan footprint, front: plan direction from its head to its foot}. inset: how
## far pieces stand off the room's walls. windows: [{rect, sill}] in plan space (OuterLining spans).
## variant: which of spec.variants this household owns. pair: whether it wants two. Returns
## [{scene, u, d, front, rect, side}] (side -1 or +1 across the bed), empty when neither side fits.
static func place(r: Rect2, inset: float, bed: Dictionary, spec: Dictionary, variant: int, pair: bool,
		taken: Array[Rect2], solid: Array[Rect2], doors: Array[Vector2], windows: Array = []) -> Array:
	var variants: Array = spec["variants"]
	if variants.is_empty():
		return []
	var v: Dictionary = variants[clampi(variant, 0, variants.size() - 1)]
	var size: Vector3 = v["size"]
	var gap: float = float(spec.get("gap", 0.04))
	var b: Rect2 = bed.rect
	var front: Vector2 = bed.front
	if not _head_on_wall(r, inset, b, front):
		return []   # a bed left standing in the room: a nightstand beside it would float too
	var inner: Rect2 = r.grow(-inset).grow(0.002)
	var cands: Array = []
	for side: int in [-1, 1]:
		var foot: Rect2 = _foot(b, front, side, size, gap)
		if not inner.encloses(foot):
			continue
		if taken.any(func(t: Rect2) -> bool: return t.intersects(foot)):
			continue
		var blocks: Array[Rect2] = solid.duplicate()
		blocks.append(foot)
		if not DiningSet.connected(r, inset - 0.05, blocks, doors):
			continue
		cands.append({"scene": v["scene"], "u": foot.get_center().x, "d": foot.get_center().y, "front": front,
			"rect": foot, "side": side, "window": _under_window(foot, windows), "far": RadiatorFit._far_from(foot, doors)})
	if cands.size() == 2 and pair:
		var blocks2: Array[Rect2] = solid.duplicate()
		blocks2.append(cands[0].rect)
		blocks2.append(cands[1].rect)
		if DiningSet.connected(r, inset - 0.05, blocks2, doors):
			return cands
	if cands.is_empty():
		return []
	# one: clear of the windows first (the radiator goes under them), then the farther from the doorways
	cands.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		if bool(p.window) != bool(q.window):
			return not bool(p.window)
		return float(p.far) > float(q.far))
	return [cands[0]]


## The nightstand's footprint beside the bed's head on one side: its back on the head's wall line.
static func _foot(b: Rect2, front: Vector2, side: int, size: Vector3, gap: float) -> Rect2:
	var w: float = size.x
	var dep: float = size.z
	if absf(front.x) > 0.5:   # the bed runs along u: its head is at one u end, the sides across d
		var u0: float = b.position.x if front.x > 0.0 else b.end.x - dep
		var d0: float = b.position.y - gap - w if side < 0 else b.end.y + gap
		return Rect2(u0, d0, dep, w)
	var dd0: float = b.position.y if front.y > 0.0 else b.end.y - dep
	var uu0: float = b.position.x - gap - w if side < 0 else b.end.x + gap
	return Rect2(uu0, dd0, w, dep)


static func _head_on_wall(r: Rect2, inset: float, b: Rect2, front: Vector2) -> bool:
	if front.x > 0.5:
		return absf(b.position.x - (r.position.x + inset)) < WALL_TOL_M
	if front.x < -0.5:
		return absf(b.end.x - (r.end.x - inset)) < WALL_TOL_M
	if front.y > 0.5:
		return absf(b.position.y - (r.position.y + inset)) < WALL_TOL_M
	return absf(b.end.y - (r.end.y - inset)) < WALL_TOL_M


static func _under_window(foot: Rect2, windows: Array) -> bool:
	for w: Dictionary in windows:
		if (w.rect as Rect2).grow(0.05).intersects(foot):
			return true
	return false


## Places and instances the room's nightstands for furnish(): fp is the template entry (name, bedside
## spec), placed holds the bed's {rect, front}. The household picks the type, the wood and whether it
## keeps a pair; both stand in taken and solid for the pieces after them (the radiator).
static func add(rooms_node: Node3D, f: WalkupKit.Frame, unit_id: StringName, room: Dictionary, fp: Dictionary,
		placed: Dictionary, inset: float, taken: Array[Rect2], solid: Array[Rect2], doors: Array[Vector2],
		windows: Array, y: float, t: HouseInteriorTuning, shut_doors: Array[Rect2] = []) -> void:
	var spec: Dictionary = fp["bedside"]
	var bed: Dictionary = placed.get(String(spec.get("of", "bed")), {})
	if bed.is_empty():
		return
	var variant: int = WalkupKit.household_pick(unit_id, "nightstand", (spec["variants"] as Array).size())
	var pair: bool = WalkupKit.household_roll(unit_id, "nightstand_pair") < float(spec.get("pair_chance", 0.0))
	var k: int = 0
	var keep_off: Array[Rect2] = taken.duplicate()
	keep_off.append_array(shut_doors)   # a shut back door still reads as a door
	for pl: Dictionary in place(room.rect, inset, bed, spec, variant, pair, keep_off, solid, doors, windows):
		var nm: String = String(fp["name"]) if k == 0 else "%s_2" % fp["name"]
		var n: Node3D = WalkupKit._piece_facing(String(pl.scene), f, pl.u, y, pl.d, pl.front,
			"%s__%s__%s" % [unit_id, room.key, nm])
		if n.has_method("set_tint"):
			n.call("set_tint", WalkupKit.household_nightstand(unit_id, t))
		n.set_meta("side", pl.side)
		rooms_node.add_child(n)
		taken.append(pl.rect)
		solid.append(pl.rect)
		k += 1
