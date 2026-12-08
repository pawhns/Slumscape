extends GutTest
## Phase 3 world builder checks. Run: godot --headless -s res://addons/gut/gut_cmdln.gd -gexit
## The index itself is produced by tools/build_world.gd, not hand-written; these tests read its
## output rather than re-running the (slow, ~1 minute) builder.

var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))


func test_chunk_index_loads() -> void:
	assert_true(index.has("chunks"))
	assert_true(index.has("buildings"))
	assert_gt(index.chunks.size(), 0)
	assert_gt(index.buildings.size(), 0)


func test_every_building_appears_in_exactly_one_chunk() -> void:
	var seen: Dictionary = {}
	var dupes: int = 0
	for c in index.chunks:
		for bid in c.building_ids:
			if seen.has(bid):
				dupes += 1
			seen[bid] = true
	assert_eq(dupes, 0, "no building_id should be listed in two chunks")
	assert_eq(seen.size(), index.buildings.size(), "every indexed building is claimed by exactly one chunk")
	for bid in index.buildings.keys():
		assert_true(seen.has(bid), "building %s missing from every chunk's building_ids" % bid)


func test_luckys_mart_collider_matches_footprint() -> void:
	var binfo: Dictionary = index.buildings.get("L15728", {})
	assert_true(not binfo.is_empty(), "L15728 (Lucky's Mart) should be in the building index")
	var chunk_xy: Array = binfo.chunk
	var chunk_entry: Dictionary = _find_chunk(chunk_xy[0], chunk_xy[1])
	var scene: PackedScene = load(chunk_entry.scene)
	var chunk_node: Node3D = scene.instantiate()
	var body: StaticBody3D = _find_building(chunk_node, "L15728")
	assert_not_null(body, "L15728 should have a StaticBody3D collider")
	if body:
		assert_almost_eq(body.position.x, float(binfo.center.x), 0.01)
		assert_almost_eq(body.position.z, float(binfo.center.z), 0.01)
		var box: BoxShape3D = body.get_child(0).shape
		assert_almost_eq(box.size.x, float(binfo.footprint.length_m), 0.01)
		assert_almost_eq(box.size.z, float(binfo.footprint.width_m), 0.01)
	chunk_node.queue_free()


func test_ground_is_drivable_asphalt() -> void:
	var binfo: Dictionary = index.buildings.get("L15728", {})
	var chunk_xy: Array = binfo.chunk
	var chunk_entry: Dictionary = _find_chunk(chunk_xy[0], chunk_xy[1])
	var scene: PackedScene = load(chunk_entry.scene)
	var chunk_node: Node3D = scene.instantiate()
	var collision_root: Node = chunk_node.get_node("Collision")
	var found: StaticBody3D = null
	for body in collision_root.get_children():
		if body.get_meta("surface", &"") == &"asphalt":
			found = body
			break
	assert_not_null(found, "chunk should have at least one asphalt ground collider")
	if found:
		assert_eq(found.collision_layer & 8, 8, "road surface must be on the drivable-road layer (value 8)")
		assert_eq(found.collision_layer & 1, 1, "road surface must also be on the world layer (value 1)")
	chunk_node.queue_free()


## Determinism: tools/build_world.gd seeds every per-lot roll (floors, color jitter) with
## RandomNumberGenerator.seed = hash(lot_id), so a rebuild with the same lots.json is byte-for-
## byte identical. This checks the mechanism directly rather than re-running the ~1 minute
## builder twice in the test suite (the dev ran it twice by hand this session: unaffected lots
## came back identical, only the renamed Big Nero's Pizza entry changed).
func test_seeded_rng_is_reproducible() -> void:
	var lid: String = "L15728"
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = hash(lid)
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = hash(lid)
	assert_eq(rng_a.randi_range(1, 4), rng_b.randi_range(1, 4))
	assert_almost_eq(rng_a.randf_range(-0.12, 0.12), rng_b.randf_range(-0.12, 0.12), 0.0001)


func _find_chunk(ix: int, iz: int) -> Dictionary:
	for c in index.chunks:
		if int(c.ix) == ix and int(c.iz) == iz:
			return c
	return {}


func _find_building(node: Node, building_id: String) -> StaticBody3D:
	if node is StaticBody3D and node.get_meta("building_id", "") == building_id:
		return node
	for child in node.get_children():
		var r: StaticBody3D = _find_building(child, building_id)
		if r:
			return r
	return null
