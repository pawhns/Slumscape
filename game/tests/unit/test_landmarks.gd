extends GutTest
## Landmarks (developer 2026-12-12: tall monuments the player can steer by).


func test_gantry_crane_stands_tall_with_lamps_on_top() -> void:
	for boom: String in ["down", "up"]:
		var c: Node3D = GantryCrane.build({"boom": boom, "seed": 2})
		add_child_autofree(c)
		assert_gte(float(c.get_meta("height_m")), 70.0, "%s: taller than anything in Mercer Flats" % boom)
		assert_eq(String(c.get_meta("boom")), boom)
		var aabb: AABB = (c.get_node("crane") as MeshInstance3D).get_aabb()
		assert_gte(aabb.end.y, 70.0)
		assert_not_null(c.get_node_or_null("beacons"), "red lamps for the night sky")
		var legs: int = (c.get_node("StaticBody3D") as StaticBody3D).get_child_count()
		assert_gte(legs, 8, "legs and bogies collide")


func test_mill_stack_is_the_tallest_thing_and_carries_its_name() -> void:
	var mill: Node3D = CarverMill.build()
	add_child_autofree(mill)
	var aabb: AABB = (mill.get_node("mill") as MeshInstance3D).get_aabb()
	assert_gte(aabb.end.y, 55.0, "the chimney stands 56 m")
	assert_lte(aabb.size.x, 166.0, "fits its lot's length")
	assert_lte(aabb.size.z, 55.0, "fits its lot's depth")
	var paint: ArrayMesh = (mill.get_node("mill_paint") as MeshInstance3D).mesh
	assert_eq((paint.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 2 * 6 * 6, "CARVER down two faces")


func test_seaborne_site_has_its_crane_and_a_live_countdown() -> void:
	var site: Node3D = SeaborneSite.build({"days": 212, "slew": 90.0})
	add_child_autofree(site)
	assert_gte(float(site.get_meta("height_m")), 60.0)
	var board: Node3D = site.get_node("board")
	assert_eq(int(board.get_meta("days")), 212)
	assert_eq((board.get_meta("panel") as Vector2), Billboard.SPECTACULAR)
	Billboard.set_days(board, 45)
	assert_eq(int(board.get_meta("days")), 45)
	assert_almost_eq((site.get_node("crane/slewing") as Node3D).rotation.y, deg_to_rad(90.0), 0.001)


func test_carver_trust_fits_its_lot_and_shows_its_name() -> void:
	var tw: Node3D = CarverTrust.build()
	add_child_autofree(tw)
	assert_gte(float(tw.get_meta("height_m")), 60.0, "fourteen floors and a mast")
	var aabb: AABB = (tw.get_node("tower") as MeshInstance3D).get_aabb()
	assert_lte(aabb.size.x, 52.0, "fits its lot's width")
	assert_lte(aabb.size.z, 29.0 + 3.5, "fits its lot's depth, with the canopy and flags out over the sidewalk")
	var sign_aabb: AABB = (tw.get_node("roof_sign") as MeshInstance3D).get_aabb()
	assert_gte(sign_aabb.position.y, aabb.end.y - 12.0 - 1.0, "the sign stands clear of the crown")


func test_landmarks_show_through_the_fog_and_carry_work_lights() -> void:
	var c: Node3D = GantryCrane.build({"seed": 1, "boom": "down"})
	var mill: Node3D = CarverMill.build()
	var tw: Node3D = CarverTrust.build()
	for n: Node3D in [c, mill, tw]:
		add_child_autofree(n)
	for mi: MeshInstance3D in [c.get_node("crane"), mill.get_node("mill"), tw.get_node("tower")]:
		var mat: ShaderMaterial = mi.mesh.surface_get_material(0)
		assert_eq(mat.shader.resource_path, LandmarkKit.MASS_SHADER, "%s keeps its silhouette past the fog" % mi.name)
	assert_gte((c.get_node("floods") as MeshInstance3D).mesh.get_faces().size() / 6, 10, "floods under the girders")
	assert_not_null(mill.get_node_or_null("wall_packs"))
	assert_not_null(tw.get_node_or_null("crown_floods"))
