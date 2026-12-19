extends GutTest
## The walk-up bathroom set (furn_tub_a, furn_toilet_a, furn_sink_a) laid out by FixtureRun from
## bathroom.tres: a railroad flat's 1.7 x 2.4 m bath gets all three, a toilet keeps knee room in front
## of it, a sink keeps the floor in front of it, a bath too small for all three keeps its toilet and
## basin before its tub, a split plan's front and rear baths both get toilet and basin, and a wall
## whose face (not its centre) runs on a room's edge counts as wall.

const BATH: String = "res://data/interiors/room_templates/bathroom.tres"


func _runs() -> Array:
	var tpl: RoomTemplate = load(BATH)
	return tpl.furniture.filter(func(fp: Dictionary) -> bool: return fp.has("run")).map(func(fp: Dictionary) -> Array: return fp["run"])


func _place(r: Rect2, walls: Array, bounds: Rect2, clear: Array[Rect2]) -> Array:
	var rw: Array = FixtureRun.walls_of(r, walls, bounds, 0.05)
	var taken: Array[Rect2] = clear.duplicate()
	var out: Array = []
	for run: Array in _runs():
		out.append_array(FixtureRun.place(rw, run, taken, []))
	return out


## The piece itself, without the floor its "clear" keeps in front of it (shared standing room is fine).
func _body(pl: Dictionary) -> Rect2:
	var r: Rect2 = pl.rect
	var c: float = float((pl.piece as Dictionary).get("clear", 0.0))
	var f: Vector2 = pl.front
	if f.x > 0.0:
		r.size.x -= c
	elif f.x < 0.0:
		r.position.x += c
		r.size.x -= c
	elif f.y > 0.0:
		r.size.y -= c
	else:
		r.position.y += c
		r.size.y -= c
	return r


func _names(pls: Array) -> Array:
	var n: Array = pls.map(func(pl: Dictionary) -> String: return String((pl.piece as Dictionary).name))
	n.sort()
	return n


func test_a_railroad_bath_gets_tub_toilet_and_sink() -> void:
	var t := HouseInteriorTuning.new()
	var plan: Dictionary = ApartmentPlanner.railroad(6.5, 10.5, 1.0, t)
	var bounds: Rect2 = plan.rooms[0].rect
	for r: Dictionary in plan.rooms:
		bounds = bounds.merge(r.rect)
	var bath: Rect2 = plan.rooms.filter(func(r: Dictionary) -> bool: return r.key == "bath")[0].rect
	var pls: Array = _place(bath, plan.walls, bounds, ApartmentPlanner.clearances(plan.walls, t))
	assert_eq(_names(pls), ["sink", "toilet", "tub"])
	for pl: Dictionary in pls:
		assert_true(bath.grow(0.001).encloses(pl.rect), "%s inside the bath" % pl.piece.name)


func test_no_piece_stands_in_the_toilets_knee_room() -> void:
	for size: Vector2 in [Vector2(1.7, 2.4), Vector2(1.7, 2.19), Vector2(1.47, 2.4), Vector2(1.7, 1.5)]:
		var r := Rect2(Vector2.ZERO, size)
		var pls: Array = _place(r, [], r, [] as Array[Rect2])
		for pl: Dictionary in pls:
			if pl.piece.name != &"toilet":
				continue
			assert_true((pl.zone as Rect2).has_area(), "the toilet carries a front strip")
			for o: Dictionary in pls:
				if o != pl:
					assert_false((pl.zone as Rect2).grow(-0.001).intersects(_body(o)), "%s clear of the toilet's front in %s" % [o.piece.name, size])


func test_a_narrow_bath_keeps_its_toilet_before_its_tub() -> void:
	# 1.6 x 1.9 m: the tub and the toilet do not fit on one wall; one by one, the toilet goes first
	var r := Rect2(0, 0, 1.6, 1.9)
	var pls: Array = _place(r, [], r, [] as Array[Rect2])
	assert_has(_names(pls), "toilet")


func test_a_small_bath_keeps_toilet_and_basin_before_its_tub() -> void:
	for size: Vector2 in [Vector2(1.46, 1.8), Vector2(1.46, 2.19), Vector2(1.7, 1.8)]:
		var r := Rect2(Vector2.ZERO, size)
		var names: Array = _names(_place(r, [], r, [] as Array[Rect2]))
		assert_has(names, "toilet", "toilet in %s" % size)
		assert_has(names, "sink", "basin in %s" % size)


func test_split_plan_baths_get_toilet_and_basin() -> void:
	var t := HouseInteriorTuning.new()
	for w: float in [4.18, 5.68, 7.18]:
		var plan: Dictionary = ApartmentPlanner.split(w, 10.29, 3.9, 3.29, t, {"fz": 4.49, "bz": 7.49})
		var bounds: Rect2 = plan.rooms[0].rect
		for r: Dictionary in plan.rooms:
			bounds = bounds.merge(r.rect)
		var clear: Array[Rect2] = ApartmentPlanner.clearances(plan.walls, t)
		for key: String in ["front_bath", "bath"]:
			var bath: Rect2 = plan.rooms.filter(func(r: Dictionary) -> bool: return r.key == key)[0].rect
			var names: Array = _names(_place(bath, plan.walls, bounds, clear))
			assert_has(names, "toilet", "%s toilet, w %s" % [key, w])
			assert_has(names, "sink", "%s basin, w %s" % [key, w])
		var front: Rect2 = plan.rooms.filter(func(r: Dictionary) -> bool: return r.key == "front_bath")[0].rect
		var living: Rect2 = plan.rooms.filter(func(r: Dictionary) -> bool: return r.key == "living")[0].rect
		assert_false(living.grow(-0.001).intersects(front), "the living room stops at the front bath, w %s" % w)


func test_a_wall_whose_face_is_on_the_edge_counts() -> void:
	# a room starting at u = 2.2 beside a hall wall whose centre runs at 2.15 (a 0.1 m partition)
	var r := Rect2(2.2, 0, 1.7, 2.4)
	var hall: Dictionary = {"a": Vector2(2.15, -1.0), "b": Vector2(2.15, 3.0), "doors": []}
	var walls: Array = FixtureRun.walls_of(r, [hall], Rect2(0, -1, 8, 10), 0.05)
	var left: Array = walls.filter(func(w: Dictionary) -> bool: return not w.along_u and absf(float(w.line) - 2.2) < 0.02)
	assert_eq(left.size(), 1, "the hall wall is a wall to stand against")
	assert_almost_eq(float(left[0].line), 2.2 + FixtureRun.GAP_M, 0.001, "its face, not half a partition in")


func test_each_bath_piece_matches_its_scene() -> void:
	for run: Array in _runs():
		for p: Dictionary in run:
			var scene: Node3D = (load(p["scene"]) as PackedScene).instantiate()
			add_child_autofree(scene)
			var box := AABB()
			var first: bool = true
			for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				if mi.name.ends_with("_lod1") or mi.name.ends_with("_lod2"):
					continue
				var b: AABB = mi.global_transform * mi.get_aabb()
				box = b if first else box.merge(b)
				first = false
			var size: Vector3 = p["size"]
			assert_almost_eq(box.size.y, size.y, 0.01, "%s height" % p.name)
			assert_almost_eq(box.size.z, size.z, 0.01, "%s depth" % p.name)
			assert_lte(box.size.x, size.x + 0.001, "%s fits its slot" % p.name)
			assert_almost_eq(-box.position.z, float(p["back"]), 0.006, "%s back" % p.name)


func test_bath_enamel_tints_the_china_and_leaves_the_metal() -> void:
	var t := HouseInteriorTuning.new()
	var seen: Dictionary = {}
	for i: int in 40:
		seen[WalkupKit.household_china(StringName("unit_%d" % i), t).to_html()] = true
	assert_gt(seen.size(), 2, "flats pick different enamel")
	assert_eq(WalkupKit.household_china(&"unit_3", t), WalkupKit.household_china(&"unit_3", t), "same flat, same enamel")
	var green: Color = t.china_colors[t.china_colors.size() - 1]
	for run: Array in _runs():
		for p: Dictionary in run:
			assert_eq(p.get("tint", &""), &"china", "%s takes the flat's enamel" % p.name)
			var scene: FurniturePiece = (load(p["scene"]) as PackedScene).instantiate()
			add_child_autofree(scene)
			scene.set_tint(green)
			var china: int = 0
			for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				for s: int in mi.mesh.get_surface_count():
					var m: BaseMaterial3D = mi.get_active_material(s) as BaseMaterial3D
					if m.resource_name == "china":
						china += 1
						assert_eq(m.albedo_color, green, "%s %s china tinted" % [p.name, mi.name])
					else:
						assert_eq(m.albedo_color, Color.WHITE, "%s %s metal untouched" % [p.name, mi.name])
			assert_eq(china, 3, "%s: china on every LOD" % p.name)
