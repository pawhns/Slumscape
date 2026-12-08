extends GutTest
## Phase 3 done-when: the motel cut takes a little over a minute and a half at a jog from the motel
## door to the park, about as long as the street: it is for cover, not speed (01_world.md, the motel cut).

const PARK := Vector3(2065.0, 0.0, 939.0) ## Mercer Park's lot centre (design/map/lots_v2.json L13699)

var move: PlayerMovementTuning = preload("res://data/tuning/player_movement.tres")


func test_each_step_of_the_climb_is_mantleable_and_the_wall_is_not() -> void:
	var motel: Node3D = load("res://scenes/interiors/harborview_motor_inn.tscn").instantiate()
	motel.set("spawn_extras", false)
	add_child_autofree(motel)
	var tops: Array[float] = [0.0]
	for n: String in ["CutDumpster", "CutAC", "CutGarage"]:
		tops.append(_top(motel.get_node(n)))
	for i in range(1, tops.size()):
		var step: float = tops[i] - tops[i - 1]
		assert_between(step, move.mantle_min_m, move.mantle_max_m, "step %d up to %.2f m" % [i, tops[i]])
	var reach: float = move.jump_apex_m + move.mantle_max_m
	assert_gt(_top(motel.get_node("CutWall")), reach, "the wall can't be climbed straight from the yard")
	assert_gt(tops[2], reach, "the AC unit needs the dumpster first")
	assert_almost_eq(tops[3], _top(motel.get_node("CutWall")), 0.05, "the garage roof steps onto the wall top")


func test_the_cut_takes_about_a_minute_and_a_half() -> void:
	var city: City = load("res://scenes/world/city.tscn").instantiate()
	add_child_autofree(city)
	await wait_seconds(1.0)
	# Stream in everything between the motel and the park.
	city.set_flying(true)
	city.fly_cam.global_position = Vector3(2115.0, 30.0, 780.0)
	await wait_seconds(8.0)
	var map: RID = city.get_world_3d().navigation_map
	var b: Dictionary = {}
	for rec: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(City.INDEX_PATH)) as Dictionary).buildings.values():
		if rec.get("place", "") == City.SPAWN_PLACE:
			b = rec
	var o: Array = b.hero_origin
	var m := Transform3D(Basis(Vector3.UP, float(b.hero_yaw)), Vector3(o[0], o[1], o[2]))
	var park: Vector3 = NavigationServer3D.map_get_closest_point(map, PARK)
	var door: Vector3 = m * City.SPAWN_LOCAL

	# The cut: through the breezeway, the fence gap behind the ice machine, the yard, then up and over.
	var walk: Array[Vector3] = [door, m * Vector3(14, 0, 10), m * Vector3(14, 0, -1), m * Vector3(9, 0, -1.5),
		m * Vector3(9, 0, -3.5), m * Vector3(8.9, 0, -5.5), m * Vector3(8.3, 0, -6.9), m * Vector3(6, 0, -7.6)]
	var drop: Vector3 = (city.find_children("CutDrop", "", true, false)[0] as Node3D).global_position
	var on_foot: float = _length(walk) + _length(NavigationServer3D.map_get_path(map, drop, park, true))
	var cut_s: float = on_foot / move.jog_speed + 3.0 * move.mantle_time + 1.0 # three mantles and the drop
	var street_s: float = _length(NavigationServer3D.map_get_path(map, door, park, true)) / move.jog_speed
	gut.p("motel cut %.0f s, best route without climbing %.0f s" % [cut_s, street_s])
	assert_between(cut_s, 85.0, 115.0, "a little over a minute and a half")
	assert_lt(absf(cut_s - street_s), 15.0, "about as long as the street route")


func _top(body: Node3D) -> float:
	var shape: BoxShape3D = (body.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape
	return body.position.y + shape.size.y * 0.5


func _length(points: Variant) -> float:
	var total: float = 0.0
	for i in range(1, points.size()):
		total += (points[i] as Vector3).distance_to(points[i - 1])
	return total
