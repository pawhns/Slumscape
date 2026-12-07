extends GutTest
## Phase 2 "done when" measurements, part 1: movement speeds/accel, jump apex, mantle,
## fall damage, ladder climb, swimming. Reads expected numbers from the live tuning resource
## so this never drifts from data/tuning/player_movement.tres. 03_player_and_controls.md.

var gym: Node3D
var player: Player
var tuning: PlayerMovementTuning
var _collapsed: bool = false


func before_each() -> void:
	gym = load("res://scenes/test/gym.tscn").instantiate()
	add_child_autofree(gym)
	await wait_physics_frames(3)
	player = gym.find_children("*", "Player", true, false)[0]
	tuning = player.tuning
	_collapsed = false
	Events.player_collapsed.connect(_on_collapsed)


func after_each() -> void:
	Events.player_collapsed.disconnect(_on_collapsed)
	for a: String in ["move_forward", "sprint", "jump"]:
		Input.action_release(a)
	player.crouched = false
	player.walk_toggled = false


func _on_collapsed(_cause: StringName) -> void:
	_collapsed = true


func _report(label: String, measured: float, expected: float, tol_frac: float = 0.1) -> bool:
	var ok: bool = absf(measured - expected) <= maxf(0.02, absf(expected) * tol_frac)
	gut.p("%-28s measured=%7.3f  expected=%7.3f  %s" % [label, measured, expected, "PASS" if ok else "FAIL"])
	return ok


## ---------- 1. Top speeds and accel time ----------

func test_top_speeds_and_accel_time() -> void:
	player.global_position = Vector3(0, 0.1, 0)
	player.rotation.y = 0.0

	var crouch_speed: float = await _measure_top_speed(func() -> void: player.crouched = true, tuning.crouch_speed)
	player.crouched = false
	var walk_speed: float = await _measure_top_speed(func() -> void: player.walk_toggled = true, tuning.walk_speed)
	player.walk_toggled = false
	var jog_speed: float = await _measure_top_speed(func() -> void: pass, tuning.jog_speed)
	var sprint_speed: float = await _measure_top_speed(func() -> void: Input.action_press("sprint"), tuning.sprint_speed)
	Input.action_release("sprint")

	assert_true(_report("crouch top speed (m/s)", crouch_speed, tuning.crouch_speed))
	assert_true(_report("walk top speed (m/s)", walk_speed, tuning.walk_speed))
	assert_true(_report("jog top speed (m/s)", jog_speed, tuning.jog_speed))
	assert_true(_report("sprint top speed (m/s)", sprint_speed, tuning.sprint_speed))

	# Time from rest to 90% jog speed, at the fixed accel rate (jog_speed / accel_time).
	player.global_position = Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	await wait_physics_frames(2)
	var target: float = tuning.jog_speed * 0.9
	var start_tick: int = Engine.get_physics_frames()
	Input.action_press("move_forward")
	for i: int in 120:
		await wait_physics_frames(1)
		if Vector2(player.velocity.x, player.velocity.z).length() >= target:
			break
	Input.action_release("move_forward")
	var elapsed: float = float(Engine.get_physics_frames() - start_tick) / float(Engine.physics_ticks_per_second)
	var expected_t: float = target / (tuning.jog_speed / tuning.accel_time)
	assert_true(_report("rest to 90% jog (s)", elapsed, expected_t, 0.3))


func _measure_top_speed(setup: Callable, expected: float) -> float:
	player.global_position = Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	setup.call()
	await wait_physics_frames(2)
	Input.action_press("move_forward")
	await wait_seconds(maxf(0.4, expected / 4.0))
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("move_forward")
	await wait_physics_frames(2)
	return speed


## ---------- 2. Jump apex ----------

func test_jump_apex_height() -> void:
	player.global_position = Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	await wait_physics_frames(3)
	var base_y: float = player.global_position.y
	var apex: float = 0.0
	var e := InputEventAction.new()
	e.action = "jump"
	e.pressed = true
	Input.parse_input_event(e)
	for i: int in 90:
		await wait_physics_frames(1)
		apex = maxf(apex, player.global_position.y - base_y)
		if i > 5 and player.is_on_floor():
			break
	assert_true(_report("jump apex (m)", apex, tuning.jump_apex_m, 0.15))


## ---------- 3. Mantle ----------

## Ledges from gym.gd: x = 12 + 3i, top face at z = 7, heights 0.4/0.8/1.2/1.7.
## mantle_min_m .. mantle_max_m decides which should succeed; 1.7 m is above max and must fail.
## Each height gets its own test (fresh scene from before_each) so one attempt's leftover
## tween/jump state can never bleed into the next.

func test_ledge_0_4_is_a_hop_not_a_mantle() -> void:
	# Below mantle_min the jump (apex 0.45 m) clears it on its own.
	var reached: float = await _try_ledge(12.0, 0.4)
	assert_gt(reached, 0.25, "hopped onto the 0.4 m ledge")


func test_mantle_ledge_0_8_succeeds() -> void:
	await _assert_ledge(15.0, 0.8)


func test_mantle_ledge_1_2_succeeds() -> void:
	await _assert_ledge(18.0, 1.2)


func test_mantle_ledge_1_7_too_high() -> void:
	await _assert_ledge(21.0, 1.7)


func _assert_ledge(x: float, h: float) -> void:
	var expect_ok: bool = h >= tuning.mantle_min_m and h <= tuning.mantle_max_m
	var reached: float = await _try_ledge(x, h)
	var got_ok: bool = reached >= h - 0.15
	gut.p("mantle %.1fm ledge: expected_ok=%s reached_top=%s (y=%.3f)  %s" % [h, expect_ok, got_ok, reached, "PASS" if got_ok == expect_ok else "FAIL"])
	assert_eq(got_ok, expect_ok, "ledge %.1f m" % h)


func _try_ledge(x: float, h: float) -> float:
	player.global_position = Vector3(x, 0.1, 7.6)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.mode = &"jog"
	await wait_physics_frames(3)
	var e := InputEventAction.new()
	e.action = "jump"
	e.pressed = true
	Input.parse_input_event(e)
	Input.action_press("move_forward")
	# Peak height, not final: the ledge is only 2 m deep, so jogging on runs off its far side.
	var top: float = player.global_position.y
	for i: int in 80:
		await wait_physics_frames(1)
		top = maxf(top, player.global_position.y)
	Input.action_release("move_forward")
	return top - 0.1


## ---------- 4. Fall damage ----------
## Teleport onto a drop tower top (3/5/9 m, x = 12 + 5i, top y = h, z = -8) and walk off
## the far (non-ladder) edge, away from the spawn point.

func _walk_off_tower(h: float, x: float) -> void:
	player.global_position = Vector3(x, h + 0.05, -8.0)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	await wait_physics_frames(5)
	Input.action_press("move_forward")
	await wait_seconds(0.6)
	Input.action_release("move_forward")
	# Flight time ~ sqrt(2h/g) plus settle.
	await wait_seconds(sqrt(2.0 * h / tuning.gravity) + 1.0)


func test_fall_damage_3m_is_safe() -> void:
	await _walk_off_tower(3.0, 12.0)
	_report("health after 3 m fall", player.state.health, 100.0, 0.02)
	assert_eq(player.state.health, 100.0, "below the safe height, no damage")


func test_fall_damage_5m_is_partial() -> void:
	await _walk_off_tower(5.0, 17.0)
	var expected_dmg: float = tuning.health_max * clampf((5.0 - tuning.fall_safe_m) / (tuning.fall_lethal_m - tuning.fall_safe_m), 0.0, 1.0)
	var measured_dmg: float = 100.0 - player.state.health
	assert_true(_report("fall damage from 5 m", measured_dmg, expected_dmg, 0.15))
	assert_gt(player.state.health, 0.0)
	assert_lt(player.state.health, 100.0)


func test_fall_damage_9m_collapses() -> void:
	await _walk_off_tower(9.0, 22.0)
	gut.p("9 m fall: collapsed=%s health=%.1f (expect collapsed + healed to %.0f)" % [_collapsed, player.state.health, tuning.health_max])
	assert_true(_collapsed, "lethal height collapses the player")
	assert_eq(player.state.health, tuning.health_max, "collapse heals back to full, per _collapse()")


## ---------- 5. Ladder and swimming ----------

func test_ladder_climbs_up() -> void:
	# Tower 0 (h=3): ladder volume sits around x=12, z=-6.2, spanning y 0..h+0.6.
	player.global_position = Vector3(12.0, 1.0, -6.2)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	await wait_physics_frames(3)
	assert_eq(player.mode, &"ladder", "standing inside the ladder volume")
	var start_y: float = player.global_position.y
	Input.action_press("move_forward")
	await wait_seconds(2.5)
	Input.action_release("move_forward")
	var climbed: float = player.global_position.y - start_y
	_report("ladder climb in 2.5s (m)", climbed, tuning.ladder_speed * 2.5, 0.25)
	assert_gt(climbed, 1.0, "actually went up")


func test_swim_does_not_sink() -> void:
	# Pool water volume: center (-3,1,18), surface_y meta = 2.0.
	player.global_position = Vector3(-3.0, 1.0, 18.0)
	player.velocity = Vector3.ZERO
	await wait_physics_frames(3)
	assert_eq(player.mode, &"swim", "inside the pool's water volume")
	await wait_seconds(2.0)
	var expected_y: float = 2.0 - tuning.head_height + 0.2
	_report("swim float height (y)", player.global_position.y, expected_y, 0.5)
	assert_gt(player.global_position.y, -0.5, "did not sink through the floor of the tank")
	assert_true(player.mode == &"swim", "still swimming, not stuck")
