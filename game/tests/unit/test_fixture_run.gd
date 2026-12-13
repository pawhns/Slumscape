extends GutTest
## FixtureRun lays a kitchen's fitted pieces along its walls. A kitchen too small for the 2.2 m sink
## counter takes its smaller sister (furn_counter_b, 1.4 m) instead of going without a sink.

const KITCHEN: String = "res://data/interiors/room_templates/kitchen.tres"


func _run() -> Array:
	var tpl: RoomTemplate = load(KITCHEN)
	for fp: Dictionary in tpl.furniture:
		if fp.has("run"):
			return fp["run"]
	return []


## A closed room w x d (plan u across, d along), every edge an outer wall.
func _walls(w: float, d: float) -> Array:
	var r := Rect2(0, 0, w, d)
	return FixtureRun.walls_of(r, [], r, 0.05)


func _names(pls: Array) -> Array:
	return pls.map(func(pl: Dictionary) -> String: return String((pl.piece as Dictionary).scene).get_file())


func test_a_kitchen_with_a_long_wall_gets_the_full_counter() -> void:
	var pls: Array = FixtureRun.place(_walls(3.9, 2.4), _run(), [] as Array[Rect2], [])
	assert_has(_names(pls), "furn_counter_a.tscn")
	assert_does_not_have(_names(pls), "furn_counter_b.tscn")


func test_a_narrow_kitchen_gets_the_short_sink_counter() -> void:
	# 2.0 x 1.9 m: no wall takes the 2.2 m counter, every wall takes the 1.4 m one
	var pls: Array = FixtureRun.place(_walls(2.0, 1.9), _run(), [] as Array[Rect2], [])
	assert_has(_names(pls), "furn_counter_b.tscn", "the short counter stands in for the long one")
	assert_does_not_have(_names(pls), "furn_counter_a.tscn")


func test_the_short_counter_matches_its_scene() -> void:
	var alt: Dictionary = {}
	for p: Dictionary in _run():
		if p.has("alt"):
			alt = p["alt"]
	assert_false(alt.is_empty(), "the counter carries an alt")
	var scene: Node3D = (load(alt["scene"]) as PackedScene).instantiate()
	add_child_autofree(scene)
	var box := AABB()
	var first: bool = true
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.name.ends_with("_lod1") or mi.name.ends_with("_lod2"):
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var size: Vector3 = alt["size"]
	assert_almost_eq(box.size.x, size.x, 0.01, "width")
	assert_almost_eq(box.size.y, size.y, 0.01, "height")
	assert_almost_eq(box.size.z, size.z, 0.01, "depth")
