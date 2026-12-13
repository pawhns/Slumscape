extends GutTest
## Every street prop is drawn where it collides (lessons.md L-003: the chain-link fence once sat
## 1.79 m off its own collider all over the city).


func test_props_sit_on_their_colliders() -> void:
	var checked: int = 0
	for file: String in DirAccess.get_files_at("res://scenes/props/"):
		if not file.ends_with(".tscn"):
			continue
		var prop: Node3D = (load("res://scenes/props/" + file) as PackedScene).instantiate()
		add_child_autofree(prop)
		var drawn := AABB()
		for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = mi.global_transform * mi.get_aabb()
			drawn = box if drawn.size == Vector3.ZERO else drawn.merge(box)
		var solid := AABB()
		for cs: CollisionShape3D in prop.find_children("*", "CollisionShape3D", true, false):
			var box: AABB = cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
			solid = box if solid.size == Vector3.ZERO else solid.merge(box)
		if solid.size == Vector3.ZERO:
			continue
		checked += 1
		assert_lt(drawn.get_center().distance_to(solid.get_center()), 0.05, file)
	assert_gt(checked, 5)
