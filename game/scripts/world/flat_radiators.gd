class_name FlatRadiators
extends RefCounted
## A floor's radiators, flat by flat. Each room's template asks RadiatorFit for its own; a kitchen too
## tight to take one comfortably (its spec's door_m and optional) goes without, and once the floor is
## furnished every flat still without a radiator gets one in the best other room it has, so no home
## is unheated. Big front rooms sometimes get a second under their other window (pair_area, the
## household's pair roll), so flats differ in more than paint and length.
##
## Rooms carry an optional "flat" key (a split floor's "front" and "rear"); rooms without one are one
## flat. WalkupKit.furnish calls room() for each template entry with a radiator spec, note() once per
## furnished room after its pieces, then finish().

const FALLBACK_ORDER: Array[StringName] = [&"living_room", &"bedroom", &"kitchen", &"bathroom"]

var _rooms: Array = []        ## {room, r, taken, solid, doors}, every furnished room, for finish()
var _heated: Dictionary = {}  ## flat key -> radiators placed
var _spec: Dictionary = {}    ## the last radiator spec seen, finish() places with it


## Places the room's radiator (and a second, if the room and the household call for one). taken and
## solid are the room's own lists; each radiator placed is appended to both.
func room(rooms_node: Node3D, f: WalkupKit.Frame, unit_id: StringName, room: Dictionary, bounds: Rect2,
		spec: Dictionary, windows: Array, taken: Array[Rect2], solid: Array[Rect2], doors: Array[Vector2],
		y: float, t: HouseInteriorTuning, piece_name: String) -> void:
	_spec = spec
	var r: Rect2 = room.rect
	var rp: Dictionary = _fit(r, bounds, spec, windows, taken, solid, doors, t, not bool(spec.get("optional", false)))
	if rp.is_empty():
		return
	_add(rooms_node, f, unit_id, room, rp, taken, solid, y, t, piece_name)
	# a parlor's second window: some households had a radiator under each
	var pair_area: float = float(spec.get("pair_area", 0.0))
	if pair_area > 0.0 and r.get_area() >= pair_area and rp.fit == &"window" \
			and WalkupKit.household_pick(unit_id, "radiator_pair", 100) < int(t.radiator_pair_chance * 100.0):
		var only_windows: Dictionary = spec.duplicate()
		only_windows["windows_only"] = true
		var foot: Rect2 = rp.rect
		var others: Array = windows.filter(func(w: Dictionary) -> bool: return not (w.rect as Rect2).grow(0.05).intersects(foot))
		var rp2: Dictionary = _fit(r, bounds, only_windows, others, taken, solid, doors, t, false)
		if not rp2.is_empty():
			_add(rooms_node, f, unit_id, room, rp2, taken, solid, y, t, piece_name + "_2")


## Records a furnished room (after all its pieces) so finish() can still put a radiator in it.
func note(room: Dictionary, taken: Array[Rect2], solid: Array[Rect2], doors: Array[Vector2]) -> void:
	_rooms.append({"room": room, "taken": taken, "solid": solid, "doors": doors})
	_heated.get_or_add(String(room.get("flat", "")), 0)


## Every flat still without a radiator gets one: the living room first, then a bedroom, the kitchen,
## the bathroom, and in each the walk-line check, then without it (the study's collider walk is the gate).
func finish(rooms_node: Node3D, f: WalkupKit.Frame, unit_id: StringName, bounds: Rect2, windows: Array,
		y: float, t: HouseInteriorTuning, piece_name: String) -> void:
	if _spec.is_empty():
		return   # no template here heats anything (a hero unit's own furniture)
	var relaxed: Dictionary = _spec.duplicate()
	relaxed["min_area"] = 0.0
	relaxed["door_m"] = 0.0
	for flat: String in _heated:
		if int(_heated[flat]) > 0:
			continue
		var mine: Array = _rooms.filter(func(e: Dictionary) -> bool: return String(e.room.get("flat", "")) == flat)
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ia: int = FALLBACK_ORDER.find(a.room.get("template", &""))
			var ib: int = FALLBACK_ORDER.find(b.room.get("template", &""))
			if ia != ib:
				return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99)
			return (a.room.rect as Rect2).get_area() > (b.room.rect as Rect2).get_area())
		for e: Dictionary in mine:
			var rp: Dictionary = _fit(e.room.rect, bounds, relaxed, windows, e.taken, e.solid, e.doors, t, true)
			if not rp.is_empty():
				_add(rooms_node, f, unit_id, e.room, rp, e.taken, e.solid, y, t, piece_name)
				break


## RadiatorFit with the room's walk line kept; forced: without it if nothing keeps it (the plan's
## walk check is coarser than the colliders, and radiator_study walks the colliders).
func _fit(r: Rect2, bounds: Rect2, spec: Dictionary, windows: Array, taken: Array[Rect2], solid: Array[Rect2],
		doors: Array[Vector2], t: HouseInteriorTuning, forced: bool) -> Dictionary:
	var inset: float = t.partition_m * 0.5
	var blocks: Array[Rect2] = taken.duplicate()
	blocks.append_array(solid)
	var keeps_path := func(foot: Rect2) -> bool:
		var with_it: Array[Rect2] = solid.duplicate()
		with_it.append(foot)
		return DiningSet.connected(r, inset, with_it, doors)
	var rp: Dictionary = RadiatorFit.place(r, bounds, inset, spec, windows, blocks, keeps_path, doors)
	if rp.is_empty() and forced:
		rp = RadiatorFit.place(r, bounds, inset, spec, windows, blocks, Callable(), doors)
	return rp


func _add(rooms_node: Node3D, f: WalkupKit.Frame, unit_id: StringName, room: Dictionary, rp: Dictionary,
		taken: Array[Rect2], solid: Array[Rect2], y: float, t: HouseInteriorTuning, piece_name: String) -> void:
	var rn: Node3D = WalkupKit._piece_facing(String(rp.scene), f, rp.u, y, rp.d, rp.front,
		"%s__%s__%s" % [unit_id, room.key, piece_name])
	if rn.has_method("set_tint"):
		rn.call("set_tint", WalkupKit.household_radiator(unit_id, t))
	rn.set_meta("fit", rp.fit)   # where it went (studies count radiators under windows)
	rooms_node.add_child(rn)
	taken.append(rp.rect)
	solid.append(rp.rect)
	var flat: String = String(room.get("flat", ""))
	_heated[flat] = int(_heated.get(flat, 0)) + 1
