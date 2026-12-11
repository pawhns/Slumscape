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


## Every surface's vertex and UV2 arrays joined: glass sits on its own "mass_glass" surface.
func _all(h: Node3D) -> Array:
	var mesh: ArrayMesh = (h.get_node("mass") as MeshInstance3D).mesh
	var vs := PackedVector3Array()
	var u2 := PackedVector2Array()
	for k in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(k)
		vs.append_array(a[Mesh.ARRAY_VERTEX])
		u2.append_array(a[Mesh.ARRAY_TEX_UV2])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_TEX_UV2] = u2
	return out


func _side_glass(h: Node3D, x: float) -> int:
	var a: Array = _all(h)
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
	var a: Array = _all(h)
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


## For the interiors (bible 11, Seeing in through windows): the body's openings are exported like the
## front's, and its glass is a surface of its own.
func test_rear_and_side_openings_are_exported_with_their_own_glass() -> void:
	for sd in 6:
		var h: Node3D = _house({"type": "a", "floors": 3, "width": 8.5, "dress_seed": sd})
		var depth: float = float(h.get_meta("depth_m"))
		var mesh: ArrayMesh = (h.get_node("mass") as MeshInstance3D).mesh
		assert_eq(mesh.get_surface_count(), 2)
		assert_eq(mesh.surface_get_name(1), "mass_glass")
		var glass: PackedVector2Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV2]
		for u: Vector2 in glass:
			assert_eq(roundi(u.x), HouseMass.CELL.glass, "only glass on the glass surface")
		var anchors: Array = h.get_meta("mass_anchors")
		var keys: Dictionary = {}
		var doors: int = 0
		for a: Dictionary in anchors:
			keys[a.key] = true
			var o: Vector3 = a.o
			if a.level == "rear":
				assert_almost_eq(o.z, -depth, 0.001, "rear anchors on the rear face")
				assert_eq(a.out, Vector3.FORWARD)
			else:
				assert_almost_eq(absf(o.x), 4.25, 0.001, "side anchors on the side face")
			assert_eq((a.right as Vector3).dot(a.out), 0.0)
			if a.kind == "door":
				doors += 1
				assert_almost_eq(o.y, 0.0, 0.001)
		assert_eq(keys.size(), anchors.size(), "keys are unique")
		assert_eq(doors, 1, "one back door")
		var sashes: int = (h.get_meta("fire_escape") as Dictionary).window_keys.size() if h.has_meta("fire_escape") else 0
		assert_eq(glass.size(), (anchors.size() - 1) * 12 - sashes * 6, "two panes per window, one where a working sash goes")


func test_roof_hatch_cuts_the_deck_and_hangs_a_lid() -> void:
	var hatch := Rect2(1.0, -6.0, 0.8, 0.9)
	var h: Node3D = _house({"type": "a", "floors": 3, "width": 7.0, "dress_seed": 2, "roof_hatch": hatch})
	var cut: Rect2 = h.get_meta("roof_hatch")
	assert_true(cut.is_equal_approx(hatch), "a rect inside the parapets is cut as asked")
	assert_not_null(h.get_node_or_null("roof_hatch_lid"))
	var top_y: float = float(h.get_meta("top_y"))
	var mid := Vector3(cut.get_center().x, top_y - 0.1, cut.get_center().y)
	for c: Node in (h.get_node("StaticBody3D") as StaticBody3D).get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var cs: CollisionShape3D = c
			var box := AABB(cs.position - (cs.shape as BoxShape3D).size * 0.5, (cs.shape as BoxShape3D).size)
			assert_false(box.has_point(mid), "nothing collides in the hatch opening")
	var plain: Node3D = _house({"type": "a", "floors": 3, "width": 7.0, "dress_seed": 2})
	assert_false(plain.has_meta("roof_hatch"))
	assert_null(plain.get_node_or_null("roof_hatch_lid"))


## Bible 18, Fire escape; 10, Fire escapes: landings at the upper floors of one rear bay, ladders
## through hatches, a raised drop ladder, and no pipe up the bay.
func test_fire_escape_lands_at_the_upper_rear_windows_of_one_bay() -> void:
	var rk: RouteKitTuning = load(FireEscape.ROUTE_TUNING)
	for sd in 6:
		for w: float in [7.0, 8.5, 10.0]:
			var h: Node3D = _house({"type": "a", "floors": 4, "width": w, "dress_seed": sd, "fire_escape": true})
			assert_true(h.has_meta("fire_escape"), "seed %d %.1f: built" % [sd, w])
			var fe: Dictionary = h.get_meta("fire_escape")
			assert_gte(fe.landings.size(), 2, "a landing at each upper floor with a window in the bay")
			var keys: Array = []
			for a: Dictionary in h.get_meta("mass_anchors"):
				keys.append(a.key)
			for k: String in fe.window_keys:
				assert_true(keys.has(k), "window keys name real rear openings")
			assert_gte(float(fe.x0), -w * 0.5, "bay inside the wall")
			assert_lte(float(fe.x1), w * 0.5)
			var ladders: int = 0
			var drop_bottom: float = INF
			for c: Node in h.get_children():
				if c is VolumeArea and (c as VolumeArea).kind == &"ladder":
					ladders += 1
					var box: BoxShape3D = (c.get_child(0) as CollisionShape3D).shape
					drop_bottom = minf(drop_bottom, (c as Node3D).position.y - box.size.y * 0.5)
			assert_eq(ladders, fe.landings.size() + 1, "a ladder to each landing plus the roof")
			assert_almost_eq(drop_bottom, rk.dumpster_size.y + rk.drop_ladder_reach_m - 0.0, 0.05, "the drop ladder hangs raised")
			for run: Dictionary in h.get_meta("pipe_runs"):
				var x: float = (run.base as Vector3).x
				if run.out == Vector3.FORWARD:
					assert_true(x < float(fe.x0) or x > float(fe.x1), "no pipe up the fire escape's bay")
	var none: Node3D = _house({"type": "a", "floors": 3, "dress_seed": 1, "fire_escape": false})
	assert_false(none.has_meta("fire_escape"))


## The interiors hang a SashWindow in each fire escape window; the wall itself must not block it.
func test_rear_collider_is_open_only_at_fire_escape_windows() -> void:
	var h: Node3D = _house({"type": "a", "floors": 4, "width": 8.5, "dress_seed": 3, "fire_escape": true})
	var keys: Array = (h.get_meta("fire_escape") as Dictionary).window_keys
	var shapes: Array = (h.get_node("StaticBody3D") as StaticBody3D).get_children().filter(
		func(c: Node) -> bool: return c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D)
	var depth: float = float(h.get_meta("depth_m"))
	var blocked := func(p: Vector3) -> bool:
		for c: CollisionShape3D in shapes:
			var size: Vector3 = (c.shape as BoxShape3D).size
			if AABB(c.position - size * 0.5, size).has_point(p):
				return true
		return false
	var opened: int = 0
	for a: Dictionary in h.get_meta("mass_anchors"):
		if a.level != "rear" or a.kind != "window":
			continue
		var p: Vector3 = (a.o as Vector3) + Vector3(0, float(a.h) * 0.5, 0.15)
		p.z = -depth + 0.15
		if keys.has(a.key):
			assert_false(blocked.call(p), "%s opens onto the fire escape" % a.key)
			opened += 1
		else:
			assert_true(blocked.call(p), "%s stays solid" % a.key)
	assert_eq(opened, keys.size())


## The interior's SashWindow brings the lower sash and meeting rail at fire escape windows.
func test_fire_escape_windows_leave_the_lower_sash_to_the_interior() -> void:
	var h: Node3D = _house({"type": "a", "floors": 4, "width": 8.5, "dress_seed": 3, "fire_escape": true})
	var keys: Array = (h.get_meta("fire_escape") as Dictionary).window_keys
	var glass: PackedVector3Array = (h.get_node("mass") as MeshInstance3D).mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	for a: Dictionary in h.get_meta("mass_anchors"):
		if a.level != "rear" or a.kind != "window":
			continue
		var o: Vector3 = a.o
		var low: int = 0
		var high: int = 0
		for p: Vector3 in glass:
			if absf(p.x - o.x) < float(a.w) * 0.5 + 0.01 and p.y >= o.y - 0.01 and p.y <= o.y + float(a.h) + 0.01:
				if p.y < o.y + float(a.h) * 0.5 - 0.01:
					low += 1
				elif p.y > o.y + float(a.h) * 0.5 + 0.01:
					high += 1
		assert_gt(high, 0, "%s keeps its upper pane" % a.key)
		if keys.has(a.key):
			assert_eq(low, 0, "%s has no lower pane of its own" % a.key)
		else:
			assert_gt(low, 0, "%s keeps its lower pane" % a.key)
