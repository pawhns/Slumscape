extends GutTest
## Phase 2 "done when" measurements, part 2: footstep noise by surface and mode,
## tap-vs-hold / kick on every interactable, carrying and throwing the TV.

const SURFACE_ORDER: Array[StringName] = [&"carpet", &"wood", &"concrete", &"metal", &"gravel", &"glass", &"puddle"]
const MODE_DURATIONS: Dictionary = {&"crouch": 2.6, &"walk": 2.1, &"jog": 1.5, &"sprint": 1.0}

var gym: Node3D
var player: Player
var tuning: PlayerMovementTuning
var noises: Array[NoiseEvent] = []


func before_each() -> void:
	gym = load("res://scenes/test/gym.tscn").instantiate()
	add_child_autofree(gym)
	await wait_physics_frames(3)
	player = gym.find_children("*", "Player", true, false)[0]
	tuning = player.tuning
	noises.clear()
	Events.noise_emitted.connect(_on_noise)


func after_each() -> void:
	Events.noise_emitted.disconnect(_on_noise)
	for a: String in ["move_forward", "sprint"]:
		Input.action_release(a)
	player.crouched = false
	player.walk_toggled = false


func _on_noise(n: NoiseEvent) -> void:
	noises.append(n)


func _door(state: StringName) -> Door:
	for d: Node in gym.find_children("*", "Door", true, false):
		if (d as Door).state == state:
			return d
	return null


func _window(state: StringName) -> SashWindow:
	for w: Node in gym.find_children("*", "SashWindow", true, false):
		if (w as SashWindow).state == state:
			return w
	return null


## ---------- 6. Footstep noise: 7 surfaces x 4 modes ----------

func test_footstep_noise_by_surface_and_mode() -> void:
	var base_noise: Dictionary = {&"crouch": tuning.crouch_noise, &"walk": tuning.walk_noise, &"jog": tuning.jog_noise, &"sprint": tuning.sprint_noise}
	var all_ok: bool = true
	for lane: int in SURFACE_ORDER.size():
		var surface: StringName = SURFACE_ORDER[lane]
		var mult: float = float(tuning.surface_noise.get(surface, 1.0))
		for mode_name: StringName in [&"crouch", &"walk", &"jog", &"sprint"]:
			var radius: float = await _walk_lane_mode(lane, mode_name, MODE_DURATIONS[mode_name])
			var expected: float = base_noise[mode_name] * mult
			var ok: bool = radius > 0.0 and absf(radius - expected) <= maxf(0.05, expected * 0.1)
			gut.p("%s/%-7s measured=%6.2f expected=%6.2f  %s" % [surface, mode_name, radius, expected, "PASS" if ok else "FAIL"])
			all_ok = all_ok and ok
	assert_true(all_ok, "see table above for the failing surface/mode combo")


func _walk_lane_mode(lane: int, mode_name: StringName, seconds: float) -> float:
	player.global_position = Vector3(-12.0 + lane * 3.0, 0.1, 3.5)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	match mode_name:
		&"crouch": player.crouched = true
		&"walk": player.walk_toggled = true
		&"sprint": Input.action_press("sprint")
	await wait_physics_frames(2)
	noises.clear()
	Input.action_press("move_forward")
	await wait_seconds(seconds)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	player.crouched = false
	player.walk_toggled = false
	var steps: Array[float] = []
	for n: NoiseEvent in noises:
		if n.type == &"footstep":
			steps.append(n.radius)
	return steps.back() if not steps.is_empty() else -1.0


## ---------- 7. Tap vs hold, kicks, noise radii per door.gd/window.gd/drawer.gd constants ----------

func test_ajar_door_tap_opens() -> void:
	var ajar: Door = _door(&"ajar")
	ajar.interact(player, false)
	assert_eq(ajar.state, &"open")
	assert_eq(noises.back().radius, ajar.noise_tap_m)


func test_jammed_door_resists_interact_and_breaks_by_kicking() -> void:
	var jammed: Door = _door(&"jammed")
	jammed.interact(player, false)
	assert_eq(jammed.state, &"jammed", "a jammed door has no tap/hold case, only kicking")
	var needed: int = Door.KICKS[&"solid"]
	for i: int in needed:
		jammed.hit(player)
		assert_eq(noises.back().radius, jammed.noise_kick_m)
	assert_eq(jammed.state, &"broken", "3 kicks breaks a solid-material door, jammed or not")


func test_window_tap_and_hold() -> void:
	var w: SashWindow = _window(&"closed")
	w.interact(player, false)
	assert_eq(w.state, &"open", "tap")
	assert_eq(noises.back().radius, w.noise_tap_m)
	w.interact(player, true)
	assert_eq(w.state, &"closed", "hold is the careful version")
	assert_eq(noises.back().radius, w.noise_careful_m)


func test_locked_window_unlatches_only_from_inside() -> void:
	var w: SashWindow = _window(&"locked")
	# Outside: dot(player - window, inside_dir) <= 0.
	player.global_position = w.global_position - w.global_basis * w.inside_dir * 1.0
	w.interact(player, false)
	assert_eq(w.state, &"locked", "the latch is on the inside")
	player.global_position = w.global_position + w.global_basis * w.inside_dir * 1.0
	w.interact(player, false)
	assert_eq(w.state, &"closed")
	assert_eq(noises.back().radius, w.noise_careful_m)


func test_drawer_tap_and_hold() -> void:
	var d: Drawer = gym.find_children("*", "Drawer", true, false)[0]
	d.interact(player, false)
	assert_true(d.is_open)
	assert_eq(noises.back().radius, d.noise_tap_m)
	d.interact(player, true)
	assert_false(d.is_open)
	assert_eq(noises.back().radius, d.noise_careful_m)


func test_light_switch_toggles_and_is_quiet() -> void:
	var sw: LightSwitch = gym.find_children("*", "LightSwitch", true, false)[0]
	var was_on: bool = sw.is_on
	sw.interact(player, false)
	assert_eq(sw.is_on, not was_on)
	assert_eq(noises.back().radius, sw.noise_m)
	sw.interact(player, true) # no careful/tap distinction for a switch
	assert_eq(sw.is_on, was_on)


## ---------- 8. Carry the TV through the ajar door, then throw it ----------

func test_tv_carried_through_door_and_thrown() -> void:
	var tv: RigidBody3D = gym.get_node("loot_tv_crt_27")
	var pickup: Pickup = tv.find_children("*", "Pickup", false, false)[0]
	pickup.interact(player, false)
	assert_true(player.carrier.is_holding())
	assert_true(player.carrier.two_handed(), "the TV is a two-handed item")

	# Push through the ajar door at o+(0.5,0,4) with o=(-6,0,-18) -> world (-5.5,0,-14).
	var ajar: Door = _door(&"ajar")
	player.global_position = Vector3(-5.5, 0.1, -13.0)
	player.rotation.y = 0.0
	await wait_physics_frames(2)
	ajar.interact(player, false)
	assert_eq(ajar.state, &"open", "two-handed push opens an ajar door")
	assert_eq(noises.back().radius, ajar.noise_push_m, "pushing with the TV is loud")
	await wait_seconds(ajar.tap_time_s + 0.2) # let the swing tween finish so the slab isn't mid-swing in the way

	Input.action_press("move_forward")
	await wait_seconds(1.5)
	Input.action_release("move_forward")
	var got_through: bool = player.global_position.z < -14.0
	assert_true(player.mode == &"walk", "two-handed forces walk")
	assert_true(got_through, "carried the TV into the room")
	assert_true(player.carrier.is_holding(), "didn't drop it crossing the threshold")

	# Throw it: charge then release.
	player.carrier.start_charge()
	await wait_seconds(0.6)
	player.carrier.release_charge()
	await wait_physics_frames(1)
	var measured_speed: float = tv.linear_velocity.length()
	var frac: float = (0.6 - tuning.throw_charge_min_s) / (tuning.throw_charge_max_s - tuning.throw_charge_min_s)
	var base_speed: float = lerpf(tuning.throw_speed_min, tuning.throw_speed_max, frac)
	var expected_speed: float = base_speed / (1.0 + 30.0 / 15.0) # TV weighs 30 kg
	gut.p("TV throw speed measured=%.2f expected=%.2f  got_through_doorway=%s" % [measured_speed, expected_speed, got_through])
	assert_false(player.carrier.is_holding(), "left the hands")
	assert_true(measured_speed > 0.5, "flew, did not just drop")
	assert_true(absf(measured_speed - expected_speed) <= maxf(0.3, expected_speed * 0.2))
