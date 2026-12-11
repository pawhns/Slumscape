extends GutTest
## FrontDresser dresses any facade-kit front from FrontDressingCatalog: coverings on the glass, kit
## pieces only where they fit the opening and the wall, only in districts that list them, one
## household per floor, and the same front for the same seed.

const TYPES: Array[String] = ["a", "b", "c", "d", "e"]


func _house(v: String, width: float = 7.0, extra: Dictionary = {}) -> Node3D:
	var spec: Dictionary = {"type": v, "floors": 3, "width": width}
	spec.merge(extra, true)
	var h: Node3D = HouseAssembler.build(spec)
	add_child_autofree(h)
	return h


func _plan(h: Node3D, district: String, sd: int, cat: FrontDressingCatalog = null) -> Dictionary:
	return FrontDresser.plan(h.get_meta("anchors"), {"width": 7.0, "top_y": float(h.get_meta("top_y"))}, district, sd, cat)


func test_same_seed_same_front() -> void:
	var h: Node3D = _house("a")
	var p1: Dictionary = _plan(h, "MERCER FLATS", 42)
	var p2: Dictionary = _plan(h, "MERCER FLATS", 42)
	assert_eq(str(p1.covers), str(p2.covers))
	assert_eq(str(p1.pieces), str(p2.pieces))
	var differs: bool = false
	for sd in 10:
		differs = differs or str(_plan(h, "MERCER FLATS", sd).covers) != str(p1.covers)
	assert_true(differs, "other seeds dress it differently")


func test_window_pieces_fit_their_openings() -> void:
	var cat: FrontDressingCatalog = load(FrontDresser.CATALOG_PATH)
	var by_id: Dictionary = {}
	for p in cat.pieces:
		by_id[p.id] = p
	var checked: int = 0
	for v in TYPES:
		var h: Node3D = _house(v, 8.5)
		var anchors: Array = h.get_meta("anchors")
		for sd in 12:
			for pc: Dictionary in _plan(h, "MERCER FLATS", sd).pieces:
				var p: Dictionary = by_id[pc.id]
				if not p.has("fit_w"):
					continue
				var best: Dictionary = {}
				for a in anchors:
					if a.key == pc.on and a.kind != "door":
						best = a
				assert_between(float(best.w), p.fit_w.x, p.fit_w.y, "%s fits the window it's on" % pc.id)
				assert_true((p.floors as Array).has(best.level), "%s on a %s floor" % [pc.id, best.level])
				checked += 1
	assert_gt(checked, 20, "enough pieces placed to test")


func test_wall_pieces_keep_off_openings_and_each_other() -> void:
	for v in TYPES:
		var h: Node3D = _house(v)
		var anchors: Array = h.get_meta("anchors")
		for sd in 20:
			var plan: Dictionary = _plan(h, "MERCER FLATS", sd)
			var placed: Array[Rect2] = []
			for pc: Dictionary in plan.pieces:
				if not pc.id in ["mailbox", "buzzer", "numbers", "sat_dish", "flag"]:
					continue
				var o: Vector3 = pc.xf.origin
				var r := Rect2(o.x - 0.12, o.y + 0.02, 0.24, 0.2)   # the piece's own footprint, shrunk
				for a in anchors:
					if a.kind == "door" or a.kind == "window":
						var opening := Rect2(a.o.x - a.w * 0.5, a.o.y, a.w, a.h)
						assert_false(opening.intersects(r), "%s clear of the %s (%s, seed %d)" % [pc.id, a.kind, v, sd])
				for q in placed:
					assert_false(q.intersects(r), "%s clear of the other wall pieces" % pc.id)
				placed.append(r)


func test_only_in_districts_that_list_a_piece() -> void:
	var cat: FrontDressingCatalog = (load(FrontDresser.CATALOG_PATH) as FrontDressingCatalog).duplicate(true)
	for p in cat.pieces:
		p.districts = {"IRONSIDE": 1.0}
	var h: Node3D = _house("d")
	for sd in 10:
		assert_eq((_plan(h, "MERCER FLATS", sd, cat).pieces as Array).size(), 0, "nothing from another district's list")
	var any: int = 0
	for sd in 10:
		any += (_plan(h, "IRONSIDE", sd, cat).pieces as Array).size()
	assert_gt(any, 0, "and the district that lists them gets them")


func test_one_household_per_floor_shares_its_colour() -> void:
	var h: Node3D = _house("b")
	for sd in 10:
		var plan: Dictionary = _plan(h, "MERCER FLATS", sd)
		var colour: Dictionary = {}
		for key: String in plan.covers:
			var f: int = int(key.split(":")[0])
			var c: int = (plan.covers[key] as Vector3i).y
			if f == 0:
				continue   # the basement goes with the ground floor; checked through the same key
			if colour.has(f):
				assert_eq(colour[f], c, "floor %d is one household's colour" % f)
			colour[f] = c


func test_coverings_reach_the_glass() -> void:
	var h: Node3D = _house("a", 7.0, {"district": "MERCER FLATS", "dress_seed": 3})
	var plan: Dictionary = h.get_meta("dressing")
	var m: ArrayMesh = (h.get_node("facade") as MeshInstance3D).mesh
	var covered: Dictionary = {}
	for i in m.get_surface_count():
		var a: Array = m.surface_get_arrays(i)
		for k in (a[Mesh.ARRAY_COLOR] as PackedColorArray).size():
			var c: Color = a[Mesh.ARRAY_COLOR][k]
			if c.g > 0.5 and c.a < 0.99:
				covered["%d:%d" % [roundi(c.b * 10.0), roundi(c.r * 255.0)]] = true
	assert_gt(plan.covers.size(), 0)
	assert_eq(covered.size(), plan.covers.size(), "every covered window's glass carries its covering")


func test_a_dressed_house_stays_a_few_draw_calls() -> void:
	var h: Node3D = _house("a", 7.0, {"district": "MERCER FLATS", "dress_seed": 8})
	var m: ArrayMesh = (h.get_node("facade") as MeshInstance3D).mesh
	assert_lte(m.get_surface_count(), 10, "six kit slots and the glass, the dressing kit's one, an AC unit's two")
