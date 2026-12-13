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


func test_st_brendans_fits_its_lot_and_keeps_the_hero_budget() -> void:
	var ch: Node3D = StBrendans.build()
	add_child_autofree(ch)
	var near: MeshInstance3D = ch.get_node("church")
	var aabb: AABB = near.get_aabb()
	assert_almost_eq(aabb.end.y, StBrendans.HEIGHT_M, 0.05, "pinnacles to 35 m")
	assert_lte(aabb.size.x, 21.8, "fits the lot's length (places_v2 row 11)")
	assert_between(aabb.position.z, -10.15, 0.0, "back stays on the lot")
	assert_lte(aabb.end.z, 10.15, "steps and lanterns stay off the sidewalk")
	var tris := func(n: String) -> int:
		var mesh: Mesh = (ch.get_node(n) as MeshInstance3D).mesh
		var t: int = 0
		for s in mesh.get_surface_count():
			t += mesh.surface_get_array_len(s) / 3
		return t
	assert_between(tris.call("church"), 6000, 12000, "hero landmark, near")
	assert_lt(tris.call("church_mid"), tris.call("church") / 2 + 1, "mid LOD at most half the near mesh")
	assert_lte(tris.call("church_far"), 600, "silhouette past 300 m")
	assert_eq(near.visibility_range_end, StBrendans.LOD_NEAR_M)
	assert_eq((ch.get_node("church_far") as MeshInstance3D).visibility_range_begin, StBrendans.LOD_MID_M)
	assert_eq(String(ch.get_meta("clock")), "3:47", "the clock stopped")
	assert_not_null(ch.get_node_or_null("lanterns"))
	assert_not_null(ch.get_node_or_null("floods"))
	assert_gte((ch.get_node("StaticBody3D") as StaticBody3D).get_child_count(), 10, "body, steps, buttresses and posts collide")


func test_church_gable_polygon_covers_the_ring_round_its_rose() -> void:
	var m := MassMesh.new()
	var f: Dictionary = ChurchKit.face(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK)
	var outline: Array = [Vector2(-5, 0), Vector2(5, 0), Vector2(5, 8), Vector2(0, 15), Vector2(-5, 8)]
	var hole: Array = ChurchKit.circle(Vector2(0, 11), 1.0, 16).slice(0, 16)
	ChurchKit.poly(m, f, outline, hole, 0.0, 2)
	var area: float = 0.0
	for i in range(0, m.verts.size(), 3):
		area += (m.verts[i + 1] - m.verts[i]).cross(m.verts[i + 2] - m.verts[i]).length() * 0.5
	var hole_area: float = 16.0 * 0.5 * sin(TAU / 16.0)
	assert_almost_eq(area, 80.0 + 35.0 - hole_area, 0.05, "wall everywhere but the rose")
