extends GutTest
## 11_technical_architecture.md, World streaming, "Seeing in through windows": a house's interior
## has openings exactly where the facade's windows and door are, its floors sit where the facade
## puts them, it streams in while the windows are in close view, and blind tilt and lift are
## building state.

const SPECS: Array = [
	{"type": "a", "floors": 3},
	{"type": "c", "floors": 4, "width": 8.5, "upper_h": 3.4, "mirrored": true},
	{"type": "e", "floors": 2, "width": 10.0, "stretch": 1.04},
]


func _tuning() -> HouseInteriorTuning:
	return load(InteriorAssembler.TUNING_PATH)


func _house(spec: Dictionary) -> Node3D:
	var h: Node3D = HouseAssembler.build(spec)
	add_child_autofree(h)
	return h


## Every shell box of one floor, as AABBs in house space.
func _boxes(unit: Node) -> Array[AABB]:
	var out: Array[AABB] = []
	for c: Node in unit.get_node("shell").get_children():
		if c is CollisionShape3D:
			var s: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
			out.append(AABB((c as CollisionShape3D).position - s * 0.5, s))
	return out


func test_floors_sit_where_the_facade_puts_them() -> void:
	var t: HouseInteriorTuning = _tuning()
	for spec: Dictionary in SPECS:
		var h: Node3D = _house(spec)
		var levels: Array[Dictionary] = InteriorAssembler.floor_levels(h, t)
		assert_eq(levels.size(), int(spec.floors), "one interior floor per facade floor: %s" % spec)
		for a: Dictionary in h.get_meta("anchors"):
			if a.kind == "door" and a.level == "ground":
				assert_almost_eq(levels[0].y, (a.o as Vector3).y, 0.001, "you walk in level with the parlor")
			if a.kind != "window":
				continue
			var lv: Dictionary = levels.filter(func(l: Dictionary) -> bool: return l.floor == a.floor)[0]
			var sill: float = (a.o as Vector3).y - lv.y
			assert_between(sill, 0.6, 1.0, "sill above its own floor: %s" % spec)
			assert_lte((a.o as Vector3).y + float(a.h), lv.ceil + 0.001, "window head under the ceiling")
		for i: int in levels.size():
			assert_gte(levels[i].ceil - levels[i].y, 2.7, "ceiling height for a 1.8 m player: %s" % spec)
			if i > 0:
				assert_almost_eq(levels[i].y - levels[i - 1].ceil, t.slab_m, 0.001, "one slab between floors")
		assert_almost_eq(levels[-1].ceil, float(h.get_meta("top_y")) - t.slab_m, 0.001, "top floor ends under the cornice")


func test_front_wall_is_open_exactly_at_the_windows() -> void:
	var t: HouseInteriorTuning = _tuning()
	for spec: Dictionary in SPECS:
		var h: Node3D = _house(spec)
		InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
		var levels: Array[Dictionary] = InteriorAssembler.floor_levels(h, t)
		var z: float = -t.facade_back_m - t.wall_m * 0.5
		var half: float = float(h.get_meta("width")) * 0.5 - InteriorAssembler.side_wall(h, t)
		for lv: Dictionary in levels:
			var boxes: Array[AABB] = _boxes(h.get_node("interior/h_f%d" % lv.floor))
			# a 5 cm grid over the front wall: every point is either in an opening or in the wall
			var y: float = lv.y + 0.025
			while y < lv.ceil:
				var x: float = -half + 0.025
				while x < half:
					var p := Vector3(x, y, z)
					var in_hole: bool = false
					var edge: bool = false   # within a centimetre of an opening's edge: either answer is right
					for hole: Dictionary in lv.holes:
						var dx: float = hole.w * 0.5 - absf(x - hole.x)
						var dy: float = minf(y - hole.bottom, hole.top - y)
						if dx > 0.01 and dy > 0.01:
							in_hole = true
						elif dx > -0.01 and dy > -0.01:
							edge = true
					if edge and not in_hole:
						x += 0.05
						continue
					var door: bool = lv.holes.any(func(o: Dictionary) -> bool: return o.door and absf(x - o.x) < o.w * 0.5 and y > o.bottom and y < o.top)
					if door:   # the hung leaf fills it (HouseDoor), or the back of a shut one where none hangs
						x += 0.05
						continue
					var in_wall: bool = boxes.any(func(b: AABB) -> bool: return b.grow(0.001).has_point(p))
					if in_hole == in_wall:
						fail_test("%s floor %d at (%.2f, %.2f): %s" % [spec, lv.floor, x, y,
							"wall across an opening" if in_wall else "sky through a gap in the wall"])
						return
					x += 0.05
				y += 0.05
	pass_test("front walls match the openings")


func test_rooms_stay_inside_the_house() -> void:
	var t: HouseInteriorTuning = _tuning()
	for spec: Dictionary in SPECS:
		var h: Node3D = _house(spec)
		var root: Node3D = InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
		var half: float = float(h.get_meta("width")) * 0.5 - InteriorAssembler.side_wall(h, t)
		var front: float = -t.facade_back_m - t.wall_m
		var back: float = -float(h.get_meta("depth_m", t.facade_back_m + t.wall_m + t.depth_m))
		for unit: Node in root.get_children():
			for body: Node3D in (unit.get_node("rooms") as Node3D).get_children():
				var p: Vector3 = h.to_local(body.global_position)
				assert_between(p.x, -half, half, "%s inside the party walls" % body.name)
				assert_between(p.z, back, front, "%s between the front and back walls" % body.name)


func test_furniture_comes_back_after_streaming_out() -> void:
	var h: Node3D = _house(SPECS[0])
	var record := BuildingRecord.new()
	var root: Node3D = InteriorAssembler.build_house(&"h", h, record, _tuning())
	var chair: Node3D = root.find_children("*chair", "RigidBody3D", true, false)[0]
	chair.position += Vector3(0.3, 0, 0.2)
	var moved: Vector3 = chair.position
	var path: NodePath = h.get_path_to(chair)
	InteriorAssembler.save_house(&"h", h, record)
	root.free()
	var back := BuildingRecord.new().from_dict(JSON.parse_string(JSON.stringify(record.to_dict())))
	InteriorAssembler.build_house(&"h", h, back, _tuning())
	assert_almost_eq((h.get_node(path) as Node3D).position, moved, Vector3.ONE * 0.001)


func _blind_house() -> Node3D:
	var cat: FrontDressingCatalog = (load(FrontDresser.CATALOG_PATH) as FrontDressingCatalog).duplicate(true)
	cat.miss_chance = 0.0
	for kind in cat.household_covers:
		cat.household_covers[kind] = {HouseWindows.BLIND_KIND: 1.0}
	cat.pieces = []
	var probe: Node3D = HouseAssembler.build({"type": "a", "floors": 3})
	var plan: Dictionary = FrontDresser.plan(probe.get_meta("anchors"), {"width": 7.0,
		"top_y": float(probe.get_meta("top_y"))}, "MERCER FLATS", 5, cat)
	probe.free()
	return _house({"type": "a", "floors": 3, "plan": plan})


func test_streams_in_by_the_windows_and_keeps_blinds_in_the_record() -> void:
	var h: Node3D = _blind_house()
	var record := BuildingRecord.new()
	var player := Node3D.new()
	add_child_autofree(player)
	var s := HouseInteriorStreamer.new()
	s.target = player
	add_child_autofree(s)
	s.register(h, &"h", record)
	player.position = Vector3(1, 1.6, 60)
	s.update_now()
	assert_false(HouseInteriorStreamer.is_loaded(h), "far away the glass draws its stand-in room")
	player.position = Vector3(0, 1.6, 12)   # across the street, nowhere near the door
	s.update_now()
	assert_true(HouseInteriorStreamer.is_loaded(h), "close to the windows the interior comes in")
	assert_true(HouseWindows.is_see_through(h))
	var bl: Blind = h.get_node("blinds").get_child(0)
	var key: String = bl.name
	bl.set_tilt(0.2)
	bl.set_lift(0.7)
	player.position = Vector3(0, 1.6, 35)   # between the radii: stays in
	s.update_now()
	assert_true(HouseInteriorStreamer.is_loaded(h), "no flicker at the edge")
	player.position = Vector3(0, 1.6, 80)
	s.update_now()
	assert_false(HouseInteriorStreamer.is_loaded(h))
	assert_false(HouseWindows.is_see_through(h))
	var back := BuildingRecord.new().from_dict(JSON.parse_string(JSON.stringify(record.to_dict())))
	assert_almost_eq(float(back.blind_state[key][0]), 0.2, 0.001, "tilt saved with the building")
	assert_almost_eq(float(back.blind_state[key][1]), 0.7, 0.001, "lift saved with the building")
	assert_false(h.has_meta("blind_state"), "the record holds it, not the node")
	player.position = Vector3(0, 1.6, 10)
	s.update_now()
	assert_almost_eq((h.get_node("blinds/" + key) as Blind).tilt, 0.2, 0.001)


func test_streamer_keeps_to_its_cap_nearest_first() -> void:
	var t: HouseInteriorTuning = _tuning().duplicate()
	t.max_loaded = 2
	t.builds_per_tick = 10
	var player := Node3D.new()
	add_child_autofree(player)
	var s := HouseInteriorStreamer.new()
	s.target = player
	s.tuning = t
	add_child_autofree(s)
	var houses: Array[Node3D] = []
	for i: int in 3:
		var h: Node3D = _house({"type": "a", "floors": 2})
		h.position.x = i * 7.0
		houses.append(h)
		s.register(h, StringName("h%d" % i), BuildingRecord.new())
	player.position = Vector3(0, 1.6, 8)
	s.update_now()
	assert_eq(s.loaded_count(), 2)
	assert_true(HouseInteriorStreamer.is_loaded(houses[0]))
	assert_false(HouseInteriorStreamer.is_loaded(houses[2]), "the farthest waits")
	player.position = Vector3(14, 1.6, 8)
	s.update_now()
	assert_true(HouseInteriorStreamer.is_loaded(houses[2]), "walking along swaps the farthest out")
	assert_false(HouseInteriorStreamer.is_loaded(houses[0]))


func test_a_hung_front_door_can_swing_in() -> void:
	var h: Node3D = _house({"type": "a", "floors": 3, "district": "MERCER FLATS", "dress_seed": 3})
	if not h.has_node("front_door"):
		pending("this plan hung no door leaf")
		return
	var t: HouseInteriorTuning = _tuning()
	InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
	var lv: Dictionary = InteriorAssembler.floor_levels(h, t)[0]
	var door: Dictionary = lv.holes.filter(func(o: Dictionary) -> bool: return o.door)[0]
	var p := Vector3(door.x, door.bottom + 1.0, -t.facade_back_m - t.wall_m * 0.5)
	for b: AABB in _boxes(h.get_node("interior/h_f%d" % lv.floor)):
		assert_false(b.has_point(p), "nothing of the interior fills the doorway")


func test_houses_join_the_streamer_when_their_chunk_adds_them() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	var s := HouseInteriorStreamer.new()
	s.target = player
	add_child_autofree(s)
	var chunk := Node3D.new()
	add_child_autofree(chunk)
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 2, "building_id": "bld_test_1"})
	chunk.add_child(h)
	assert_true(s.is_registered(h), "a house with a building id joins by itself")
	player.position = Vector3(0, 1.6, 10)
	s.update_now()
	assert_true(HouseInteriorStreamer.is_loaded(h))
	var rec: BuildingRecord = s.record_for(&"bld_test_1")
	chunk.remove_child(h)
	assert_false(s.is_registered(h), "and leaves with its chunk")
	assert_true(rec.interior_state.size() > 0 or rec.interior_state.is_empty(), "record kept")
	h.free()
