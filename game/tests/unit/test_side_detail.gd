extends GutTest
## Row ends (SideDetail): developer 2026-12-11, the big exposed side walls were too blank; fill
## them naturally without it feeling generic.


func _plan(seed: int, floors: int = 3) -> Dictionary:
	var t: HouseMassTuning = load(HouseMass.TUNING_PATH)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var floor_y: Array = []
	for f in floors:
		floor_y.append(3.7 + (f - 1) * 3.2 if f > 0 else 0.0)
	var top: float = float(floor_y[-1]) + 3.2
	var lots: Array = [Rect2(6.0, floor_y[1] + t.rear_sill_m, t.lot_window_m.x, t.lot_window_m.y)]
	return SideDetail.plan(t, rng, "exposed", 12.5, top + t.parapet_m, top, floor_y, lots)


func test_features_keep_clear_of_each_other_and_the_windows() -> void:
	for sd in 40:
		var p: Dictionary = _plan(sd, 3 + sd % 2)
		var rects: Array = [Rect2(6.0, 4.55, 0.7, 1.2)]
		rects.append_array(p.bricked)
		if (p.breast as Rect2).size.x > 0.0:
			rects.append(p.breast)
		if not (p.sign as Dictionary).is_empty():
			rects.append(p.sign.rect)
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_false((rects[i] as Rect2).intersects(rects[j]), "seed %d: %s crosses %s" % [sd, rects[i], rects[j]])
		if not (p.sign as Dictionary).is_empty() and float(p.ghost_h) > 0.0:
			assert_gt((p.sign.rect as Rect2).position.y, float(p.ghost_h), "the ad is above the pulled-down neighbour's rooms")


func test_row_ends_differ_and_every_feature_turns_up() -> void:
	var combos: Dictionary = {}
	var seen: Dictionary = {}
	var signs: Dictionary = {}
	for sd in 30:
		var p: Dictionary = _plan(sd * 13 + 1)
		var f: Array = [(p.breast as Rect2).size.x > 0.0, not (p.bricked as Array).is_empty(), not (p.sign as Dictionary).is_empty(),
			float(p.ghost_h) > 0.0, not (p.buffs as Array).is_empty(), not (p.tags as Array).is_empty(), p.stars, float(p.flue_u) > 0.0]
		combos[str(f)] = true
		for k in f.size():
			if f[k]:
				seen[k] = true
		if not (p.sign as Dictionary).is_empty():
			signs[str(p.sign.px)] = true
	assert_gte(combos.size(), 15, "30 row ends, at least 15 different mixes")
	assert_eq(seen.size(), 8, "chimney breast, bricked windows, sign, plaster, buff, tags, tie rods, flue all appear")
	assert_gte(signs.size(), 4, "most of the six ads turn up")


func test_party_sides_get_none_of_it() -> void:
	var t: HouseMassTuning = load(HouseMass.TUNING_PATH)
	var rng := RandomNumberGenerator.new()
	var p: Dictionary = SideDetail.plan(t, rng, "party", 12.0, 10.5, 10.0, [0.0, 3.7, 6.9], [])
	assert_true((p.bricked as Array).is_empty() and (p.sign as Dictionary).is_empty() and (p.breast as Rect2).size.x == 0.0)


func test_houses_carry_the_paint_only_on_exposed_ends() -> void:
	var painted: int = 0
	for sd in 10:
		var e: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "dress_seed": sd, "side_right": "party"})
		add_child_autofree(e)
		var pm: MeshInstance3D = e.get_node_or_null("mass_paint")
		if pm:
			painted += 1
			for v: Vector3 in pm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				assert_lt(v.x, -3.4, "paint only on the exposed left side")
		var p: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "dress_seed": sd, "side_left": "party", "side_right": "party"})
		add_child_autofree(p)
		assert_null(p.get_node_or_null("mass_paint"), "no paint between neighbours")
	assert_gt(painted, 5, "most row ends carry some paint")


## A plaster patch cut around windows stays the patch's size (a hole reaching past it once grew it
## to the hole's edges).
func test_wall_holes_never_grow_the_wall() -> void:
	var m := MassMesh.new()
	m.wall(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK, 1.0, 2.0, 1.0, 2.0, 2, [Rect2(1.5, 1.5, 3.0, 3.0), Rect2(-4, -4, 1, 1)])
	for v: Vector3 in m.verts:
		assert_between(v.x, 1.0, 2.0)
		assert_between(v.y, 1.0, 2.0)
