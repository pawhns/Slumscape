extends GutTest
## Walk-up interiors after real New York ones: row houses cut into one floor-through flat a storey
## with a stair hall on the door side, and the Carver Arms with its central stair core. Stairs
## climb every storey at a real riser height with headroom all the way, every storey's flights
## land on the floor above, and the flats are laid out living room, kitchen and bath, bedroom.

const SPECS: Array = [
	{"type": "a", "floors": 3},
	{"type": "d", "floors": 4, "width": 8.5, "upper_h": 3.5, "mirrored": true},
	{"type": "e", "floors": 3, "width": 10.0, "depth_m": 11.0},
]


func _t() -> HouseInteriorTuning:
	return load(InteriorAssembler.TUNING_PATH)


## Solid boxes (axis-aligned) and ramps (sloped) of every shell under root, in root space.
func _solids(root: Node3D) -> Dictionary:
	var boxes: Array[AABB] = []
	var ramps: Array[Dictionary] = []
	for body: Node in root.find_children("*", "StaticBody3D", true, false):
		if body is AnimatableBody3D:   # door leaves swing
			continue
		var shell: bool = body.name == "shell" or String(body.name).begins_with("floor_")
		for c: Node in body.get_children():
			if not (c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D):
				continue
			var cs: CollisionShape3D = c
			var size: Vector3 = (cs.shape as BoxShape3D).size
			var xf: Transform3D = root.global_transform.affine_inverse() * cs.global_transform
			if xf.basis.is_equal_approx(Basis.IDENTITY):
				boxes.append(AABB(xf.origin - size * 0.5, size))
			elif shell:
				var top: Vector3 = xf.basis.y.normalized() * size.y * 0.5
				var half: Vector3 = xf.basis.z.normalized() * size.z * 0.5
				ramps.append({"from": xf.origin + top - half, "to": xf.origin + top + half})
	return {"boxes": boxes, "ramps": ramps}


func _headroom_ok(solids: Dictionary, p: Vector3, clear: float) -> bool:
	var probe := AABB(p + Vector3(-0.2, 0.1, -0.1), Vector3(0.4, clear - 0.1, 0.2))
	for b: AABB in solids.boxes:
		if b.intersects(probe):
			return false
	return true


func test_planner_lays_a_railroad_flat() -> void:
	var t: HouseInteriorTuning = _t()
	for size: Vector2 in [Vector2(4.2, 10.5), Vector2(5.8, 12.0), Vector2(7.6, 13.4), Vector2(4.1, 8.3)]:
		var plan: Dictionary = ApartmentPlanner.railroad(size.x, size.y, 1.0, t)
		var keys: Array = plan.rooms.map(func(r: Dictionary) -> String: return r.key)
		assert_eq(keys, ["living", "kitchen", "bath", "bedroom"], "street to back: %s" % size)
		var rects: Array = plan.rooms.map(func(r: Dictionary) -> Rect2: return r.rect)
		for i: int in rects.size():
			assert_true(Rect2(0, 0, size.x, size.y).grow(0.001).encloses(rects[i]), "inside the flat")
			for j: int in range(i + 1, rects.size()):
				assert_false((rects[i] as Rect2).grow(-0.01).intersects(rects[j]), "%s and %s overlap" % [keys[i], keys[j]])
		assert_gte((rects[3] as Rect2).size.y, t.back_room_min_m - 0.001, "the bedroom holds a bed")
		assert_gte((rects[2] as Rect2).size.x * (rects[2] as Rect2).size.y, 3.0, "a bathroom, not a closet")
		assert_lt(1.0, (rects[0] as Rect2).size.y, "the entry opens into the living room")
		for wl: Dictionary in plan.walls:
			var length: float = (wl.a as Vector2).distance_to(wl.b)
			for dr: Dictionary in wl.doors:
				assert_between(float(dr.at) - float(dr.w) * 0.5, -0.001, length - float(dr.w) + 0.001, "door within its wall")
				assert_gte(float(dr.w), 0.7, "a doorway a person walks through")


func test_row_house_stairs_climb_every_storey_with_headroom() -> void:
	var t: HouseInteriorTuning = _t()
	for spec: Dictionary in SPECS:
		var h: Node3D = HouseAssembler.build(spec)
		add_child_autofree(h)
		InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
		var levels: Array[Dictionary] = InteriorAssembler.floor_levels(h, t)
		var g: Dictionary = RowhouseInterior.geometry(h, levels, t)
		var solids: Dictionary = _solids(h)
		var down: int = 1 if RowhouseInterior.has_basement(h, levels, t) else 0
		assert_eq(solids.ramps.size(), (levels.size() - 1) * 2 + down, "two flights a storey, one to the cellar: %s" % spec)
		for i: int in levels.size() - 1:
			var storey: float = levels[i + 1].y - levels[i].y
			assert_lte(storey / (2.0 * g.m), t.riser_max_m + 0.0001, "riser height")
		for r: Dictionary in solids.ramps:
			var run: Vector3 = r.to - r.from
			var slope: float = rad_to_deg(atan2(absf(run.y), Vector2(run.x, run.z).length()))
			assert_between(slope, 25.0, 40.0, "a stair's pitch, walkable: %s" % spec)
			for k: int in range(1, 10):   # 2.0 m clear over the nosing line all the way up
				var p: Vector3 = (r.from as Vector3).lerp(r.to, k / 10.0)
				if not _headroom_ok(solids, p, 2.0):
					fail_test("%s: head hits something at %s on the stair" % [spec, p])
					return
		# each storey's last flight lands on the next floor: slab under the top of every ramp B
		for r: Dictionary in solids.ramps:
			var land: Vector3 = (r.to as Vector3) + ((r.to as Vector3) - (r.from as Vector3)).normalized() * 0.3
			land.y = (r.to as Vector3).y - 0.05
			assert_true(solids.boxes.any(func(b: AABB) -> bool: return b.has_point(land)),
				"%s: a floor at the top of the flight at %s" % [spec, land])


func test_row_house_has_a_stair_hall_and_a_flat_on_every_floor() -> void:
	var t: HouseInteriorTuning = _t()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 4, "district": "MERCER FLATS", "dress_seed": 3})
	add_child_autofree(h)
	var root: Node3D = InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
	var units: Array[Node] = root.get_children().filter(func(u: Node) -> bool: return not String(u.name).ends_with("_cellar"))
	assert_eq(units.size(), 4)
	for i: int in units.size():
		var plan: Dictionary = units[i].get_meta("plan")
		var keys: Array = plan.rooms.map(func(r: Dictionary) -> String: return r.key)
		for k: String in ["living", "kitchen", "bath", "bedroom"]:
			assert_has(keys, k, "floor %d has a %s" % [i, k])
		assert_eq(keys.has("hall_room"), i > 0, "a hall bedroom over the entry on upper floors only")
		var doors: Array = units[i].find_children("*", "Door", true, false)
		var locked: Array = doors.filter(func(d: Door) -> bool: return d.state == &"locked")
		var flats: int = 2 if plan.variant == &"split" else 1
		assert_eq(locked.size(), flats, "a locked door off the landing for each flat, floor %d" % i)
		assert_not_null(units[i].get_node_or_null("hall_lamp"), "a bulb over the landing, floor %d" % i)
	# the stair hall is on the front door's side
	var door: Node3D = h.get_node("front_door")
	var g: Dictionary = RowhouseInterior.geometry(h, InteriorAssembler.floor_levels(h, t), t)
	var f: WalkupKit.Frame = g.frame
	assert_lt(absf(door.position.x - f.p(1.0, 0, 0).x), 1.0, "the front door opens into the hall")


func test_carver_arms_has_a_lobby_stairs_and_flats_off_the_landings() -> void:
	var c: Node3D = (load("res://scenes/interiors/carver_arms.tscn") as PackedScene).instantiate()
	c.spawn_extras = false
	add_child_autofree(c)
	var solids: Dictionary = _solids(c)
	assert_eq(solids.ramps.size(), 6, "three storeys of two flights")
	for r: Dictionary in solids.ramps:
		for k: int in range(1, 10):
			var p: Vector3 = (r.from as Vector3).lerp(r.to, k / 10.0)
			if not _headroom_ok(solids, p, 2.0):
				fail_test("head hits something at %s on the Carver Arms stair" % p)
				return
	var locked: Array = c.find_children("*", "Door", true, false).filter(func(d: Door) -> bool: return d.state == &"locked")
	assert_eq(locked.size(), 8, "eight flats, each with its own door off a landing")
	for id: String in ["carver_1a", "carver_2a", "carver_4b"]:
		assert_not_null(c.get_node_or_null(id), "%s has its rooms" % id)


func test_interior_stays_inside_the_house_body() -> void:
	var t: HouseInteriorTuning = _t()
	var mt: Resource = load(HouseMass.TUNING_PATH)
	for spec: Dictionary in SPECS:
		var s2: Dictionary = spec.duplicate()
		s2["side_left"] = "exposed"
		s2["side_right"] = "exposed"
		var h: Node3D = HouseAssembler.build(s2)
		add_child_autofree(h)
		var root: Node3D = InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
		var hx: float = float(h.get_meta("width")) * 0.5 - float(mt.get("wall_m"))
		var back: float = -float(h.get_meta("depth_m")) + float(mt.get("wall_m"))
		var roof: float = float(h.get_meta("top_y"))
		var inside := AABB(Vector3(-hx, -5.0, back), Vector3(hx * 2.0, roof + 5.0, -back))
		for b: AABB in _solids(root).boxes:
			if not inside.grow(0.001).encloses(b):
				fail_test("%s: interior box %s pokes out of the body %s" % [spec, b, inside])
				return
	pass_test("every interior box inside the body")


func test_stoop_house_has_a_cellar_under_the_stair() -> void:
	var t: HouseInteriorTuning = _t()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "district": "MERCER FLATS", "dress_seed": 3})
	add_child_autofree(h)
	var levels: Array[Dictionary] = InteriorAssembler.floor_levels(h, t)
	assert_true(RowhouseInterior.has_basement(h, levels, t), "type a sits on a high stoop over a basement")
	var root: Node3D = InteriorAssembler.build_house(&"h", h, BuildingRecord.new(), t)
	var cellar: Node = root.get_node_or_null("h_cellar")
	assert_not_null(cellar, "a cellar unit")
	if cellar == null:
		return
	var floor_y: float = levels[0].y - t.basement_storey_m
	var solids: Dictionary = _solids(root)
	var low: Array = solids.ramps.filter(func(r: Dictionary) -> bool: return (r.from as Vector3).y < levels[0].y - 0.5)
	assert_eq(low.size(), 1, "one flight down")
	for r: Dictionary in low:
		assert_almost_eq((r.from as Vector3).y, floor_y, 0.05, "the flight starts on the cellar floor")
		for k: int in range(1, 10):
			var p: Vector3 = (r.from as Vector3).lerp(r.to, k / 10.0)
			if not _headroom_ok(solids, p, 2.0):
				fail_test("head hits something at %s on the cellar stair" % p)
				return
	var door: Node3D = root.find_child("cellar_door", true, false) as Node3D
	assert_not_null(door, "a door to the cellar stair under the main flight")
	if door != null:
		assert_almost_eq(door.global_position.y, levels[0].y, 0.05, "on the parlor floor")


func test_planner_splits_a_floor_into_two_flats() -> void:
	var t: HouseInteriorTuning = _t()
	for size: Vector2 in [Vector2(4.2, 10.5), Vector2(5.8, 12.0), Vector2(7.2, 11.0)]:
		var ls: float = 2.2
		var plan: Dictionary = ApartmentPlanner.split(size.x, size.y, ls + 0.6, ls, t, {"fz": ls + 1.2, "bz": ls + 1.2 + 3.1})
		var rects: Array = plan.rooms.map(func(r: Dictionary) -> Rect2: return r.rect)
		for a: int in rects.size():
			var ra: Rect2 = rects[a]
			assert_true(ra.size.x > 0.6 and ra.size.y > 0.6, "%s: room %s has floor" % [size, plan.rooms[a].key])
			assert_true(Rect2(0, 0, size.x, size.y).grow(0.001).encloses(ra), "%s: %s inside the flat" % [size, plan.rooms[a].key])
			for b: int in range(a + 1, rects.size()):
				var ov: Rect2 = ra.intersection(rects[b])
				assert_true(ov.size.x < 0.06 or ov.size.y < 0.06, "%s: %s and %s overlap" % [size, plan.rooms[a].key, plan.rooms[b].key])
		var cor: Rect2 = plan.rooms.filter(func(r: Dictionary) -> bool: return r.key == "corridor")[0].rect
		var e: float = plan.entry.at
		assert_true(e - plan.entry.w * 0.5 >= cor.position.y - 0.001 and e + plan.entry.w * 0.5 <= cor.end.y + 0.001, "the rear flat's door opens into its corridor")


func test_plan_variants_mix_across_a_street() -> void:
	var t: HouseInteriorTuning = _t()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 4})
	add_child_autofree(h)
	var levels: Array[Dictionary] = InteriorAssembler.floor_levels(h, t)
	var seen: Dictionary = {}
	for n: int in 40:
		for i: int in levels.size():
			seen[RowhouseInterior.plan_variant(StringName("house_%d" % n), h, levels, i, t)] = true
	for v: StringName in [&"railroad", &"split", &"parlor"]:
		assert_true(seen.has(v), "40 stoop houses show a %s floor" % v)
	assert_eq(RowhouseInterior.plan_variant(&"house_3", h, levels, 2, t), RowhouseInterior.plan_variant(&"house_3", h, levels, 2, t), "same plan every visit")


func test_roof_hatch_ladder_and_body_windows_open_inside() -> void:
	var t: HouseInteriorTuning = _t()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 4, "building_id": "walkup_test", "fire_escape": true,
		"side_left": "exposed", "side_right": "party"})
	add_child_autofree(h)
	var hatch: Rect2 = h.get_meta("roof_hatch", Rect2())
	assert_true(hatch.has_area(), "a walk-up has a roof hatch")
	var root: Node3D = InteriorAssembler.build_house(&"w", h, BuildingRecord.new(), t)
	var solids: Dictionary = _solids(root)
	var top_y: float = float(h.get_meta("top_y"))
	var ladder: Node3D = root.find_child("roof_ladder", true, false) as Node3D
	assert_not_null(ladder, "a ladder up to it on the top landing")
	var c := Vector3(hatch.get_center().x, top_y - 0.1, hatch.get_center().y)
	assert_false(solids.boxes.any(func(b: AABB) -> bool: return b.has_point(c)), "the top ceiling is open under the hatch")
	# every rear and side window of the body is open through the lining
	var opened: int = 0
	for a: Dictionary in h.get_meta("mass_anchors", []):
		if a.kind != "window":
			continue
		var p: Vector3 = (a.o as Vector3) - (a.out as Vector3) * 0.32 + Vector3.UP * float(a.h) * 0.5
		if solids.boxes.any(func(b: AABB) -> bool: return b.has_point(p)):
			fail_test("the lining covers body window %s at %s" % [a.key, p])
			return
		opened += 1
	assert_gt(opened, 0, "the body has rear windows to look out of")


func test_fire_escape_windows_are_real_sash_windows() -> void:
	var t: HouseInteriorTuning = _t()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 4, "building_id": "fe_test", "fire_escape": true})
	add_child_autofree(h)
	var fe: Dictionary = h.get_meta("fire_escape", {})
	assert_false(fe.is_empty(), "a fire escape was built")
	var root: Node3D = InteriorAssembler.build_house(&"fe", h, BuildingRecord.new(), t)
	var wins: Array = root.find_children("*", "SashWindow", true, false)
	assert_eq(wins.size(), (fe.get("window_keys", []) as Array).size(), "one sash window per fire-escape window")
	for w: SashWindow in wins:
		assert_eq(w.state, &"locked", "latched from inside")
		var outside: Vector3 = w.global_position - (w.global_basis * w.inside_dir) * 1.0
		var inside: Vector3 = w.global_position + (w.global_basis * w.inside_dir) * 1.0
		assert_gt((inside - outside).dot(w.global_basis * w.inside_dir), 0.0, "inside is toward the rooms")
		assert_lt(inside.z, -0.0, "behind the facade")
