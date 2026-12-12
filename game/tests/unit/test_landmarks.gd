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
