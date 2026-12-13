extends GutTest
## St. Brendan's churchyard: it stays off the sidewalks, its ground has no step or steep bank, and
## every way in (both side paths, the carriage gate, the old track) is clear to walk.


func _yard() -> Node3D:
	var y: Node3D = Churchyard.build({"yard": true})
	add_child_autofree(y)
	return y


func test_yard_ends_at_its_building_lines() -> void:
	var box: AABB = (_yard().get_node("yard") as MeshInstance3D).get_aabb()
	assert_gte(box.position.z, -29.4, "back wall off the back street's sidewalk")
	assert_lte(box.end.x, 17.75, "side wall off the side street's sidewalk")


func test_ground_rises_from_the_paths_without_a_step() -> void:
	assert_almost_eq(Churchyard.ground_y(6.7, 0.0), Churchyard.LOW_Y, 0.001, "paths stay low")
	assert_gt(Churchyard.ground_y(9.0, 0.0), 0.3, "graves stand above them")
	assert_almost_eq(Churchyard.ground_y(Churchyard.XE, Churchyard.CROSS_Z), 0.0, 0.001, "flush with the sidewalk at the carriage gate")
	assert_almost_eq(Churchyard.ground_y(0.0, Churchyard.Z_STREET), 0.0, 0.001, "and at the forecourt")
	var y: Node3D = _yard()
	for part: String in ["ground", "paths"]:
		var faces: PackedVector3Array = ((y.get_node(part).get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces()
		assert_gt(faces.size(), 100, part)
		var steepest: float = 1.0
		for i in range(0, faces.size(), 3):
			var mid: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
			if mid.x < Churchyard.X0 + 0.4 or mid.x > Churchyard.XE - 0.4 and absf(mid.z - Churchyard.CROSS_Z) > 1.6 or mid.z < Churchyard.Z_BACK + 0.4 \
					or mid.z > Churchyard.Z_FRONT - 0.2 and absf(mid.x) > Churchyard.FORECOURT_X:
				continue   # under a wall
			steepest = minf(steepest, absf((faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).normalized().y))
		assert_gt(steepest, cos(deg_to_rad(40.0)), "%s: no bank steeper than 40 degrees" % part)


func test_every_way_in_is_clear() -> void:
	var body: StaticBody3D = _yard().get_node("StaticBody3D")
	var blocked: Array = []
	var routes: Array = [[Vector2(4.6, 11.0), Vector2(6.7, 9.0)], [Vector2(6.7, 9.0), Vector2(6.7, -11.6)], [Vector2(-6.7, 9.0), Vector2(-6.7, -11.6)], [Vector2(18.0, -20.8), Vector2(2.2, -20.8)], [Vector2(14.3, 7.0), Vector2(14.3, -28.0)]]
	for r: Array in routes:
		for i in 60:
			var q: Vector2 = (r[0] as Vector2).lerp(r[1], i / 59.0)
			for cs: CollisionShape3D in body.get_children():
				var half: Vector3 = (cs.shape as BoxShape3D).size * 0.5
				if absf(q.x - cs.position.x) < half.x + 0.35 and absf(q.y - cs.position.z) < half.z + 0.35:
					blocked.append([q, cs.position])
	assert_eq(blocked, [], "a 0.35 m body walks them all")


func test_yard_budget() -> void:
	var y: Node3D = _yard()
	var tris: int = 0
	for n: String in ["yard", "yard_stones", "yard_tufts"]:
		tris += (y.get_node(n) as MeshInstance3D).mesh.get_faces().size() / 3
	assert_lt(tris, 24000)
	assert_eq((y.get_node("yard_tufts") as GeometryInstance3D).visibility_range_end, 70.0)
