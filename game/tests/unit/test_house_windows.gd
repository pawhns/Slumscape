extends GutTest
## Developer rule (2026-12-11): you can see into a home through its windows, and blinds are real
## objects that open and close. HouseWindows swaps a house's glass to the see-through shader and
## hangs a Blind behind every window whose household has blinds; Blind lays out real slats.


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
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "plan": plan})
	add_child_autofree(h)
	return h


func _glass_index(h: Node3D) -> int:
	var m: ArrayMesh = (h.get_node("facade") as MeshInstance3D).mesh
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "glass":
			return i
	return -1


func test_glass_is_its_own_surface_and_only_glass() -> void:
	var h: Node3D = _blind_house()
	var gi: int = _glass_index(h)
	assert_gt(gi, -1, "the glass has its own surface")
	var a: Array = (h.get_node("facade") as MeshInstance3D).mesh.surface_get_arrays(gi)
	for c: Color in a[Mesh.ARRAY_COLOR]:
		if c.g < 0.5:
			fail_test("a frame vertex went into the glass surface")
			return
	assert_gt((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 0)


func test_see_through_hangs_a_blind_per_blind_window_and_swaps_the_glass() -> void:
	var h: Node3D = _blind_house()
	var covered: int = 0
	for k: String in h.get_meta("dressing").covers:
		if (h.get_meta("dressing").covers[k] as Vector3i).x == HouseWindows.BLIND_KIND:
			covered += 1
	HouseWindows.set_see_through(h, true)
	var mi: MeshInstance3D = h.get_node("facade")
	var m: ShaderMaterial = mi.get_surface_override_material(_glass_index(h))
	assert_not_null(m)
	assert_eq(m.shader.resource_path, HouseWindows.GLASS_SHADER)
	var blinds: Node = h.get_node("blinds")
	assert_gt(covered, 3)
	assert_eq(blinds.get_child_count(), covered, "one real blind for every window the plan gave blinds")
	for bl: Blind in blinds.get_children():
		assert_between(bl.width_m, 0.5, 1.4, "fits a window")
		assert_between(bl.height_m, 0.3, 2.2, "basement lights take short blinds")


func test_blind_state_survives_streaming_out_and_back() -> void:
	var h: Node3D = _blind_house()
	HouseWindows.set_see_through(h, true)
	var bl: Blind = h.get_node("blinds").get_child(0)
	var id: String = bl.name
	bl.set_tilt(0.37)
	bl.set_lift(0.6)
	HouseWindows.set_see_through(h, false)
	assert_null(h.get_node_or_null("blinds"))
	assert_null((h.get_node("facade") as MeshInstance3D).get_surface_override_material(_glass_index(h)))
	HouseWindows.set_see_through(h, true)
	var again: Blind = h.get_node("blinds/" + id)
	assert_almost_eq(again.tilt, 0.37, 0.001)
	assert_almost_eq(again.lift, 0.6, 0.001)


func test_blind_slats_hang_tilt_and_stack() -> void:
	var bl := Blind.new()
	bl.width_m = 0.9
	bl.height_m = 1.6
	add_child_autofree(bl)
	assert_eq(bl.slat_count(), int(floor((1.6 - 0.08) / bl.pitch_m)), "a slat every pitch down the window")
	bl.set_tilt(0.0)
	var shut: float = bl.openness()
	bl.set_tilt(1.0)
	assert_gt(bl.openness(), shut, "tilting open lets more through")
	assert_almost_eq(bl.bottom_y(), -1.6 + 0.01, 0.001, "down, the bottom rail reaches the sill")
	bl.set_lift(1.0)
	assert_gt(bl.bottom_y(), -0.6, "pulled up, the slats stack under the head rail")
	assert_gt(bl.openness(), 0.6)


func test_tap_toggles_the_slats() -> void:
	var bl := Blind.new()
	add_child_autofree(bl)
	assert_eq(bl.get_label(null), "Open blinds")
	bl.set_tilt(1.0)
	assert_eq(bl.get_label(null), "Shut blinds")
