extends GutTest
## Phase 3 interiors done-when: procedural units are seed-stable and persist moved furniture
## through the building record; the building record round-trips interior_state as JSON; the
## motel has its 7 rooms plus an office, and room 2 is locked until the player holds its key.

var _parents: Array[Node3D] = []


func after_each() -> void:
	for p: Node3D in _parents:
		if is_instance_valid(p):
			p.queue_free()
	_parents.clear()


func _new_parent() -> Node3D:
	var p := Node3D.new()
	add_child_autofree(p)
	_parents.append(p)
	return p


func _chair_of(unit: Node3D, unit_id: StringName) -> RigidBody3D:
	return unit.get_node("%s__armchair" % unit_id)


func test_same_unit_id_gives_identical_layout_twice() -> void:
	var a: Node3D = InteriorAssembler.build_unit(&"unit_x", _new_parent(), BuildingRecord.new())
	var b: Node3D = InteriorAssembler.build_unit(&"unit_x", _new_parent(), BuildingRecord.new())
	assert_eq(_chair_of(a, &"unit_x").position, _chair_of(b, &"unit_x").position)


func test_different_unit_ids_differ() -> void:
	var a: Node3D = InteriorAssembler.build_unit(&"unit_x", _new_parent(), BuildingRecord.new())
	var b: Node3D = InteriorAssembler.build_unit(&"unit_y", _new_parent(), BuildingRecord.new())
	assert_ne(_chair_of(a, &"unit_x").position, _chair_of(b, &"unit_y").position)


func test_moving_furniture_survives_unload_and_reload() -> void:
	var record := BuildingRecord.new()
	var parent_a: Node3D = _new_parent()
	var unit: Node3D = InteriorAssembler.build_unit(&"unit_z", parent_a, record)
	var chair: RigidBody3D = _chair_of(unit, &"unit_z")
	var moved: Vector3 = chair.position + Vector3(1.3, 0, -0.4)
	chair.position = moved
	InteriorAssembler.save_state(unit, &"unit_z", record)
	unit.queue_free()
	var parent_b: Node3D = _new_parent()
	var reloaded: Node3D = InteriorAssembler.build_unit(&"unit_z", parent_b, record)
	assert_almost_eq(_chair_of(reloaded, &"unit_z").position, moved, Vector3(0.001, 0.001, 0.001))


func test_building_record_round_trips_interior_state_through_json() -> void:
	var record := BuildingRecord.new()
	var parent: Node3D = _new_parent()
	var unit: Node3D = InteriorAssembler.build_unit(&"unit_w", parent, record)
	_chair_of(unit, &"unit_w").position += Vector3(0.5, 0, 0.5)
	InteriorAssembler.save_state(unit, &"unit_w", record)
	var parsed: Variant = JSON.parse_string(JSON.stringify(record.to_dict()))
	var back: BuildingRecord = BuildingRecord.new().from_dict(parsed)
	assert_true(back.interior_state.has("unit_w"))
	assert_has(back.interior_state["unit_w"], "unit_w__armchair")


func _motel() -> Node3D:
	var m: Node3D = load("res://scenes/interiors/harborview_motor_inn.tscn").instantiate()
	add_child_autofree(m)
	return m


func _room_labels(motel: Node3D) -> Array[String]:
	var out: Array[String] = []
	for l: Label3D in motel.find_children("*", "Label3D", true, false):
		out.append(l.text)
	return out


func test_motel_has_seven_rooms_and_an_office() -> void:
	var labels: Array[String] = _room_labels(_motel())
	for n: int in range(1, 8):
		assert_true(labels.has("Room %d" % n), "Room %d label present" % n)
	assert_true(labels.has("Office"), "office label present")


func _door_keyed(motel: Node3D, key_id: StringName) -> Door:
	for d: Door in motel.find_children("*", "Door", true, false):
		if d.key_id == key_id:
			return d
	return null


func test_room_2_is_locked_until_the_player_holds_its_key() -> void:
	var motel: Node3D = _motel()
	var player: Player = motel.find_children("*", "Player", true, false)[0]
	var door: Door = _door_keyed(motel, &"key_motel_room_2")
	assert_eq(door.state, &"locked")
	door.interact(player, false)
	assert_eq(door.state, &"locked", "no key yet")
	player.inventory.add(ItemDb.get_item(&"key_motel_room_2"))
	door.interact(player, false)
	assert_eq(door.state, &"closed", "unlocked with its key")
