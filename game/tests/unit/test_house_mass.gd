extends GutTest
## The body behind a front (HouseMass): developer rule 2026-12-11, the sides of buildings are
## detailed and flush with the rest of the shape.

const TYPES: Array[String] = ["a", "b", "c", "d", "e"]


func _house(spec: Dictionary) -> Node3D:
	var h: Node3D = HouseAssembler.build(spec)
	add_child_autofree(h)
	return h


func _aabb(mi: MeshInstance3D) -> AABB:
	return mi.transform * mi.get_aabb()


func test_sides_run_flush_from_the_front_face_on_the_party_lines() -> void:
	var t: HouseMassTuning = load(HouseMass.TUNING_PATH)
	for v in TYPES:
		for w: float in [7.0, 8.5, 10.0]:
			var h: Node3D = _house({"type": v, "floors": 3, "width": w, "dress_seed": 2})
			var mass: AABB = _aabb(h.get_node("mass"))
			var walls: Vector2 = _brick_x(h)   # the side walls themselves; pipes may stand off them
			assert_almost_eq(walls.x, -w * 0.5, 0.06, "%s %.1f: left side on the party line" % [v, w])
			assert_almost_eq(walls.y, w * 0.5, 0.06, "%s %.1f: right side on the party line" % [v, w])
			assert_gt(_on_plane(h, w * 0.5), 20, "%s %.1f: a wall face lies exactly on the party line" % [v, w])
			assert_almost_eq(mass.end.z, 0.0, 0.01, "%s: the sides start at the front face" % v)
			var depth: float = float(h.get_meta("depth_m"))
			assert_between(depth, t.depth_m.x, t.depth_m.y)
			assert_gte(mass.end.y, float(h.get_meta("top_y")) + t.parapet_m, "%s: parapet stands above the roof deck" % v)
			# the front never sticks out past the sides: one shape, no lip or gap at the corner
			var front: AABB = _aabb(h.get_node("facade"))
			assert_lte(front.end.x, w * 0.5 + 0.06, "%s %.1f: front's right edge within the side" % [v, w])
			assert_gte(front.position.x, -w * 0.5 - 0.06, "%s %.1f: front's left edge within the side" % [v, w])


const BRICKS: Array[int] = [0, 1, 10, 11]


## The outermost brick vertices left and right: walls, corbels, returns; not pipes or coping.
func _brick_x(h: Node3D) -> Vector2:
	var a: Array = (h.get_node("mass") as MeshInstance3D).mesh.surface_get_arrays(0)
	var lo: float = 0.0
	var hi: float = 0.0
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in vs.size():
		if BRICKS.has(roundi(u2[i].x)):
			lo = minf(lo, vs[i].x)
			hi = maxf(hi, vs[i].x)
	return Vector2(lo, hi)


func _on_plane(h: Node3D, x: float) -> int:
	var a: Array = (h.get_node("mass") as MeshInstance3D).mesh.surface_get_arrays(0)
	var n: int = 0
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in vs.size():
		if BRICKS.has(roundi(u2[i].x)) and absf(absf(vs[i].x) - x) < 0.002:
			n += 1
	return n


func _side_glass(h: Node3D, x: float) -> int:
	var a: Array = (h.get_node("mass") as MeshInstance3D).mesh.surface_get_arrays(0)
	var n: int = 0
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in vs.size():
		if roundi(u2[i].x) == HouseMass.CELL.glass and absf(absf(vs[i].x) - x) < 0.2:
			n += 1
	return n


func test_party_walls_stay_blank_and_row_ends_get_detail() -> void:
	var exposed_windows: int = 0
	for sd in 12:
		var p: Node3D = _house({"type": "a", "floors": 3, "dress_seed": sd, "side_left": "party", "side_right": "party"})
		assert_eq(_side_glass(p, 3.5), 0, "no windows in a party wall")
		var e: Node3D = _house({"type": "a", "floors": 3, "dress_seed": sd})
		exposed_windows += _side_glass(e, 3.5)
	assert_gt(exposed_windows, 0, "some row ends have lot-line windows")


func test_rear_wall_has_windows_and_collision() -> void:
	var h: Node3D = _house({"type": "c", "floors": 3, "width": 8.5, "dress_seed": 5})
	var a: Array = (h.get_node("mass") as MeshInstance3D).mesh.surface_get_arrays(0)
	var depth: float = float(h.get_meta("depth_m"))
	var rear_glass: int = 0
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in vs.size():
		if roundi(u2[i].x) == HouseMass.CELL.glass and vs[i].z < -depth + 0.5:
			rear_glass += 1
	assert_gte(rear_glass, 6 * 5, "at least five rear windows over three floors")
	var shapes: int = (h.get_node("StaticBody3D") as StaticBody3D).get_children().filter(
		func(c: Node) -> bool: return c is CollisionShape3D).size()
	assert_gt(shapes, 4, "sides, back and roof collide")


func test_mass_can_be_left_off() -> void:
	var h: Node3D = _house({"type": "a", "floors": 3, "mass": false})
	assert_null(h.get_node_or_null("mass"))
