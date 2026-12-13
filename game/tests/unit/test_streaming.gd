extends GutTest
## Phase 3 done-when: the city boots with no loading screen and a 20 m/s fly-through
## never reaches a chunk that hasn't loaded.


func test_city_boots_and_player_lands_at_the_motel() -> void:
	var city: City = load("res://scenes/world/city.tscn").instantiate()
	add_child_autofree(city)
	await wait_seconds(4.0)
	assert_eq(city.player.process_mode, Node.PROCESS_MODE_INHERIT, "ground streamed in, player released")
	assert_true(city.player.is_on_floor(), "standing on the world, not falling through it")
	assert_almost_eq(city.player.global_position.y, 0.15, 0.3)
	var motel: Array = city.find_children("*", "Node3D", true, false).filter(
		func(n: Node) -> bool: return n.scene_file_path.ends_with("harborview_motor_inn.tscn"))
	assert_eq(motel.size(), 1, "the hero motel streams in with its chunk")


func test_fly_through_at_20_mps_never_reaches_an_unloaded_chunk() -> void:
	var probe := Node3D.new()
	add_child_autofree(probe)
	var streamer := ChunkStreamer.new()
	streamer.target = probe
	probe.global_position = Vector3(1800, 2, 900)
	add_child_autofree(streamer)
	streamer.update_now()
	await wait_seconds(3.0) # the initial load, behind the boot screen in the game
	var misses: int = 0
	var checked: int = 0
	# East across the launch area, then north: about 40 s of flying.
	for leg: Vector3 in [Vector3(2650, 2, 900), Vector3(2650, 2, 500)]:
		while probe.global_position.distance_to(leg) > 1.0:
			await wait_physics_frames(1)
			probe.global_position = probe.global_position.move_toward(leg, 20.0 / Engine.physics_ticks_per_second)
			var k: Vector2i = streamer.key_at(probe.global_position)
			if streamer._paths.has(k):
				checked += 1
				if not streamer.is_loaded(k):
					misses += 1
	assert_gt(checked, 1000)
	assert_eq(misses, 0, "chunks missing under a 20 m/s flyer")


func test_citizens_materialize_on_streamed_ground_in_the_city() -> void:
	var city: City = load("res://scenes/world/city.tscn").instantiate()
	add_child_autofree(city)
	# Run the sim to the first citizen out on the street, and stand 60 m from them.
	var walker: CitizenRecord = null
	for i in 24 * 60:
		for c: CitizenRecord in World.sim.active_citizens():
			if c.activity == &"travel":
				walker = c
		if walker:
			break
		World.sim.advance_minutes(1)
	assert_not_null(walker, "someone goes out within a day")
	var p: Vector2 = World.sim.pos_of(walker.travel_from)
	city.set_flying(true)
	city.fly_cam.global_position = Vector3(p.x, 1.7, p.y + 60.0)
	# chunks load in the background, slower when the whole suite is running
	await wait_until(func() -> bool: return city.materializer.get_child_count() > 0, 30.0)
	await wait_seconds(2.0)
	var bodies: Array = city.materializer.get_children()
	gut.p("materialized: %d" % bodies.size())
	assert_gt(bodies.size(), 0, "someone near the player has a body")
	for b: Node3D in bodies:
		assert_true(city.streamer.is_loaded(city.streamer.key_at(b.global_position)), "body stands on a loaded chunk")
		assert_lt(Vector2(b.global_position.x, b.global_position.z).distance_to(Vector2(city.fly_cam.global_position.x, city.fly_cam.global_position.z)), 140.0, "body stays near where it spawned")
		assert_almost_eq(b.global_position.y, 0.15, 1.0, "standing on the ground, not floating or fallen")
