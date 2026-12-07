extends GutTest
## Phase 2 behaviour in the real gym scene, driven by simulated input:
## footstep radii by surface, tap vs hold on doors, kicks, carrying a TV through an ajar door.

var gym: Node3D
var player: Player
var noises: Array[NoiseEvent] = []


func before_each() -> void:
	gym = load("res://scenes/test/gym.tscn").instantiate()
	add_child_autofree(gym)
	await wait_physics_frames(3)
	player = gym.find_children("*", "Player", true, false)[0]
	noises.clear()
	Events.noise_emitted.connect(_on_noise)


func after_each() -> void:
	Events.noise_emitted.disconnect(_on_noise)
	for a: String in ["move_forward", "sprint", "interact"]:
		Input.action_release(a)


func _on_noise(n: NoiseEvent) -> void:
	noises.append(n)


## Real input events, as a key press would make (action_press alone sends no event).
func _send(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func _footsteps() -> Array[float]:
	var out: Array[float] = []
	for n: NoiseEvent in noises:
		if n.type == &"footstep":
			out.append(n.radius)
	return out


func _walk_lane(surface_index: int, seconds: float) -> void:
	# Lanes run along z from 4 to -8 at x = -12 + 3i. Face -z and jog.
	player.global_position = Vector3(-12 + surface_index * 3.0, 0.1, 3.5)
	player.rotation.y = 0.0
	await wait_physics_frames(2)
	noises.clear()
	Input.action_press("move_forward")
	await wait_seconds(seconds)
	Input.action_release("move_forward")


func test_jog_on_concrete_is_eight_metres() -> void:
	await _walk_lane(2, 1.5)
	var steps: Array[float] = _footsteps()
	assert_gt(steps.size(), 1)
	assert_almost_eq(steps[steps.size() - 1], 8.0, 0.01)


func test_metal_is_louder_and_carpet_quieter() -> void:
	await _walk_lane(3, 1.5)
	assert_almost_eq(_footsteps().back(), 8.0 * 1.6, 0.01)
	await _walk_lane(0, 1.5)
	assert_almost_eq(_footsteps().back(), 8.0 * 0.5, 0.01)


func test_jog_reaches_speed_quickly() -> void:
	player.global_position = Vector3(-6, 0.1, 3.5)
	await wait_physics_frames(2)
	Input.action_press("move_forward")
	await wait_seconds(0.25)
	assert_almost_eq(Vector2(player.velocity.x, player.velocity.z).length(), 3.6, 0.2)


func _door(caption_state: StringName) -> Door:
	for d: Node in gym.find_children("*", "Door", true, false):
		if (d as Door).state == caption_state:
			return d
	return null


func test_door_tap_is_loud_and_hold_is_quiet() -> void:
	var d: Door = _door(&"closed")
	d.interact(player, false)
	assert_eq(d.state, &"open")
	assert_eq(noises.back().radius, 6.0)
	d.interact(player, true)
	assert_eq(d.state, &"closed")
	assert_eq(noises.back().radius, 1.0)


func test_interactor_tap_and_hold() -> void:
	# Stand outside the hollow door, looking straight at it, and use the real input action.
	var d: Door = _door(&"closed")
	player.global_position = Vector3(d.global_position.x - 0.3, 0.05, d.global_position.z + 1.4)
	player.rotation.y = 0.0
	await wait_physics_frames(3)
	assert_eq(player.interactor.target, d, "looking at the door")
	_send("interact", true)
	await wait_physics_frames(2)
	_send("interact", false)
	await wait_physics_frames(2)
	assert_eq(d.state, &"open", "quick press is a tap")
	assert_eq(noises.back().radius, 6.0)
	await wait_seconds(0.6)
	# The slab has swung into the room, edge-on from out here: face it from inside.
	var slab: Node3D = d.get_parent().find_children("*", "AnimatableBody3D", false, false)[0]
	var normal: Vector3 = slab.global_basis.z.normalized()
	player.global_position = slab.global_position + normal * 1.2 - Vector3(0, slab.global_position.y - 0.05, 0)
	player.rotation.y = atan2(normal.x, normal.z)
	await wait_physics_frames(3)
	assert_eq(player.interactor.target, d, "looking at the open door")
	_send("interact", true)
	await wait_seconds(0.45)
	_send("interact", false)
	await wait_physics_frames(2)
	assert_eq(d.state, &"closed", "a long press is the careful version")
	assert_eq(noises.back().radius, 1.0)


func test_kicks_by_material() -> void:
	var hollow: Door = _door(&"closed")
	hollow.hit(player)
	assert_eq(hollow.state, &"broken")
	assert_eq(noises.back().radius, 20.0)
	var steel: Door = _door(&"locked")
	for i: int in 6:
		steel.hit(player)
	assert_eq(steel.state, &"locked", "steel never breaks")


func test_locked_door_opens_with_its_key() -> void:
	var steel: Door = _door(&"locked")
	steel.interact(player, false)
	assert_eq(steel.state, &"locked")
	player.inventory.add(ItemDb.get_item(&"key_gym_door"))
	steel.interact(player, false)
	assert_eq(steel.state, &"closed")


func test_tv_two_handed_blocks_doors_but_pushes_ajar_ones() -> void:
	var tv: RigidBody3D = gym.get_node("loot_tv_crt_27")
	var p: Pickup = tv.find_children("*", "Pickup", false, false)[0]
	p.interact(player, false)
	assert_true(player.carrier.two_handed())
	var closed: Door = _door(&"closed")
	closed.interact(player, false)
	assert_eq(closed.state, &"closed", "hands full")
	var ajar: Door = _door(&"ajar")
	ajar.interact(player, false)
	assert_eq(ajar.state, &"open")
	assert_eq(noises.back().radius, 8.0, "pushing with the TV is loud")
	await wait_physics_frames(2)
	assert_eq(player.mode, &"walk", "two-handed forces walk")


func test_throw_and_window_smash() -> void:
	var w: SashWindow = gym.find_children("*", "SashWindow", true, false)[0]
	assert_true(w.hit(player))
	assert_eq(w.state, &"broken")
	assert_eq(noises.back().radius, 25.0)
	var brick: RigidBody3D = gym.get_node("junk_brick")
	(brick.find_children("*", "Pickup", false, false)[0] as Pickup).interact(player, false)
	player.carrier.start_charge()
	await wait_seconds(0.6)
	player.carrier.release_charge()
	assert_false(player.carrier.is_holding())
	assert_gt(brick.linear_velocity.length(), 3.0)


func test_fall_damage_from_platforms() -> void:
	player.global_position = Vector3(17, 5.0, -3)
	await wait_seconds(1.5)
	assert_lt(player.state.health, 100.0, "a 5 m drop hurts")
	assert_gt(player.state.health, 0.0)
