extends GutTest
## Billboards (developer 2026-12-12: from the sign brands, round the city for height).


func test_every_face_builds_on_both_kinds() -> void:
	for name: String in Billboard.face_names():
		for kind: String in ["roof", "pole"]:
			var b: Node3D = Billboard.build({"kind": kind, "face": name, "back": name, "seed": 3})
			add_child_autofree(b)
			assert_true((b.get_meta("faces") as Array).has(name))
			var faces: ArrayMesh = (b.get_node("faces") as MeshInstance3D).mesh
			assert_gt(faces.get_surface_count(), 0)
			assert_gt(float(b.get_meta("panel_top_m")), 3.05, "%s %s: the panel stands up" % [kind, name])


func test_pole_has_a_ladder_out_of_reach_and_two_faces() -> void:
	var b: Node3D = Billboard.build({"kind": "pole", "height_m": 10.0, "seed": 1})
	add_child_autofree(b)
	assert_eq((b.get_meta("faces") as Array).size(), 2)
	var ladder: VolumeArea = b.get_node("billboard_ladder")
	assert_eq(ladder.kind, &"ladder")
	var bottom: float = ladder.position.y - ((ladder.get_child(0) as CollisionShape3D).shape as BoxShape3D).size.y * 0.5
	assert_gt(bottom, 2.0, "the ladder starts above a standing reach")


func test_the_seaborne_countdown_follows_the_days() -> void:
	var b: Node3D = Billboard.build({"kind": "roof", "face": "seaborne", "days": 212})
	add_child_autofree(b)
	var n212: int = _verts(b)
	Billboard.set_days(b, 7)
	assert_eq(int(b.get_meta("days")), 7)
	assert_eq(_verts(b), n212 - 12, "two digits fewer: 6 vertices each")


func _verts(b: Node3D) -> int:
	return ((b.get_node("faces") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
