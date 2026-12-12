extends GutTest
## Door variants: every dressed rowhouse front gets a real front door from the door kit, hung in
## its frame on a hinge, with the kick rule of its build, picked by the street-level household.

const TYPES: Array[String] = ["a", "b", "c", "d", "e"]


func _house(v: String, sd: int, district: String = "MERCER FLATS") -> Node3D:
	var h: Node3D = HouseAssembler.build({"type": v, "floors": 3, "district": district, "dress_seed": sd,
		"door": Color(0.3, 0.5, 0.35)})
	add_child_autofree(h)
	return h


func _door_anchor(h: Node3D) -> Dictionary:
	for a: Dictionary in h.get_meta("anchors"):
		if a.kind == "door":
			return a
	return {}


func test_every_front_hangs_a_real_door_in_its_frame() -> void:
	var cat: FrontDressingCatalog = load(FrontDresser.CATALOG_PATH)
	for v in TYPES:
		var h: Node3D = _house(v, 3)
		var hinge: Node3D = h.get_node_or_null("front_door")
		assert_not_null(hinge, "type %s has a front door" % v)
		if hinge == null:
			continue
		var d: Door = hinge.get_node("door")
		var pick: Dictionary = h.get_meta("dressing").door
		assert_eq(d.material, cat.door_builds[pick.leaf], "kick rule follows the leaf's build")
		assert_eq(d.state, &"locked")
		var a: Dictionary = _door_anchor(h)
		# the leaf spans the frame's opening: its middle on the frame's centre line, at the leaf depth
		var mid: Vector3 = hinge.global_transform * Vector3(float(a.leaf_w) * 0.5, 0.0, 0.0)
		var off: Vector3 = mid - (a.o as Vector3)
		assert_almost_eq(off.dot(a.right), 0.0, 0.01, "type %s leaf centred in the frame" % v)
		assert_almost_eq(off.dot(a.out), -float(a.leaf_d), 0.01, "type %s leaf at the frame's depth" % v)
		assert_almost_eq(off.y, 0.0, 0.01, "type %s leaf stands on the threshold" % v)
		var leaf: MeshInstance3D = hinge.get_node("leaf")
		var size: Vector3 = leaf.get_aabb().size * leaf.scale
		assert_almost_eq(size.y, float(a.leaf_h), 0.02, "fills the frame's height")
		assert_gt(size.y, 1.8 + 0.2, "a 1.8 m player walks through without ducking")


func test_door_swings_into_the_house() -> void:
	var h: Node3D = _house("a", 3)
	var hinge: Node3D = h.get_node("front_door")
	var a: Dictionary = _door_anchor(h)
	var edge_closed: Vector3 = hinge.global_transform * Vector3(float(a.leaf_w), 1.0, 0.0)
	hinge.rotate_object_local(Vector3.UP, deg_to_rad(90.0))
	var edge_open: Vector3 = hinge.global_transform * Vector3(float(a.leaf_w), 1.0, 0.0)
	assert_lt((edge_open - edge_closed).dot(a.out), -0.5, "opens inward, away from the street")


func test_households_and_altered_fronts_choose_leaves() -> void:
	var seen: Dictionary = {}
	var wood_original: int = 0
	var wood_altered: int = 0
	for sd in 40:
		for v: String in ["a", "d"]:
			var probe: Node3D = HouseAssembler.build({"type": v, "floors": 3, "district": "MERCER FLATS", "dress_seed": sd})
			var pick: Dictionary = probe.get_meta("dressing").door
			seen[pick.leaf] = true
			var wood: bool = pick.leaf == "door_panel4" or pick.leaf == "door_brownstone"
			if wood:
				if v == "a":
					wood_original += 1
				else:
					wood_altered += 1
			probe.free()
	assert_gte(seen.size(), 4, "a Mercer Flats street shows at least four kinds of door")
	assert_gt(wood_original, wood_altered * 2, "altered fronts (type d's aluminium frame) rarely keep wood doors")


func test_same_seed_same_door() -> void:
	var p1: Dictionary = _house("b", 9).get_meta("dressing").door
	var p2: Dictionary = _house("b", 9).get_meta("dressing").door
	assert_eq(str(p1), str(p2))
