class_name Player
extends CharacterBody3D
## First-person body. 03_player_and_controls.md, The player body and Camera.
## Origin at the feet. Builds its own head, camera, hands and HUD so the scene stays one node.
## Movement modes: crouch, walk, jog (default), sprint, ladder, swim; plus jump, mantle,
## lean (camera only, never the collision), stamina and fall damage.

const STAND_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.2
const RADIUS: float = 0.3
const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 2

@export var tuning: PlayerMovementTuning = preload("res://data/tuning/player_movement.tres")

var state: PlayerState
var inventory: Inventory = Inventory.new()
var carrier: Carrier
var interactor: Interactor
var head: Node3D
var lean_pivot: Node3D
var camera: Camera3D
var bag_view: BagView
var _hud_layer: CanvasLayer

var mode: StringName = &"jog" ## crouch, walk, jog, sprint, ladder, pipe, swim, mantle
var crouched: bool = false
var walk_toggled: bool = false
var input_locked: bool = false
var using_pad: bool = false

var _shape: CapsuleShape3D
var _collider: CollisionShape3D
var _floor_ray: RayCast3D
var _lean: float = 0.0
var _lean_toggle: int = 0
var _sprint_toggle: bool = false
var _sprint_press_t: float = -1.0
var _jump_buffer: float = 0.0
var _stride: float = 0.0
var _bob_t: float = 0.0
var _zoom: float = 0.0 ## 0 normal, 1 fully zoomed (hold zoom)
var _fall_top: float = 0.0
var _was_on_floor: bool = true
var _floor_y: float = 0.0 ## last ground height, so a jump does not stretch mantle reach
var _volumes: Dictionary = {} ## &"water" / &"ladder" / &"pipe" -> Area3D
var pipe: PipeClimb
var _pitch: float = 0.0
var _spawn: Transform3D
var _drop_press_t: float = -1.0


static func surface_mult(surface: StringName) -> float:
	var t: PlayerMovementTuning = preload("res://data/tuning/player_movement.tres")
	return float(t.surface_noise.get(surface, 1.0))


func _ready() -> void:
	state = PlayerState.new(tuning)
	collision_layer = LAYER_PLAYER
	collision_mask = LAYER_WORLD | 4
	floor_snap_length = 0.3
	_spawn = global_transform
	_shape = CapsuleShape3D.new()
	_shape.radius = RADIUS
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	add_child(_collider)
	_set_height(STAND_HEIGHT)
	head = Node3D.new()
	head.position.y = tuning.head_height
	add_child(head)
	lean_pivot = Node3D.new()
	head.add_child(lean_pivot)
	camera = Camera3D.new()
	camera.current = true
	camera.near = 0.05
	lean_pivot.add_child(camera)
	camera.add_child(preload("res://scenes/render/print_post.tscn").instantiate())
	_floor_ray = RayCast3D.new()
	_floor_ray.target_position = Vector3.DOWN * 0.4
	_floor_ray.position.y = 0.2
	_floor_ray.collision_mask = LAYER_WORLD | 4
	add_child(_floor_ray)
	pipe = PipeClimb.new(self)
	carrier = Carrier.new(self)
	add_child(carrier)
	interactor = Interactor.new(self)
	add_child(interactor)
	bag_view = BagView.new(self)
	add_child(bag_view)
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)
	var hud := InteractHud.new()
	hud.interactor = interactor
	_hud_layer.add_child(hud)
	_hud_layer.add_child(DistrictCard.new())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# A disabled player (the debug fly cam is out) stops redrawing its HUD, which would leave the last
# frame's interaction dots hanging on screen.
func _notification(what: int) -> void:
	if _hud_layer and (what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED):
		_hud_layer.visible = what == NOTIFICATION_ENABLED


func set_volume(kind: StringName, area: Area3D, inside: bool) -> void:
	if inside:
		_volumes[kind] = area
	else:
		_volumes.erase(kind)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not input_locked:
		var m: InputEventMouseMotion = event
		# Slower look while zoomed, so the view moves the same on screen.
		var sens: float = tuning.mouse_sensitivity * float(Settings.values.get("mouse_sensitivity", 1.0)) * lerpf(1.0, tuning.zoom_fov_scale, _zoom)
		_look(-m.relative.x * sens, -m.relative.y * sens * (-1.0 if Settings.values.get("invert_y", false) else 1.0))
		using_pad = false
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory"):
		if carrier.is_holding() and carrier.item.hands == 1 and carrier.stow():
			return
		bag_view.toggle()
		return
	if bag_view.is_open:
		if event.is_action_pressed("secondary"):
			bag_view.toggle_list()
		elif event.is_action_pressed("interact"):
			interactor.press()
		elif event.is_action_released("interact"):
			interactor.release()
		return
	if input_locked:
		return
	_handle_actions(event)


func _handle_actions(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		interactor.press()
	elif event.is_action_released("interact"):
		interactor.release()
	elif event.is_action_pressed("primary"):
		if carrier.is_holding():
			carrier.start_charge()
		elif interactor.target:
			interactor.target.hit(self)
	elif event.is_action_released("primary"):
		carrier.release_charge()
	elif event.is_action_pressed("drop"):
		_drop_press_t = 0.0
	elif event.is_action_released("drop"):
		carrier.drop(_drop_press_t >= tuning.hold_threshold_s)
		_drop_press_t = -1.0
	elif event.is_action_pressed("jump"):
		_jump_buffer = 0.4
	elif event.is_action_pressed("crouch_toggle"):
		_try_crouch(not crouched)
	elif event.is_action_pressed("sprint"):
		_sprint_press_t = 0.0
		if Settings.is_toggle("sprint"):
			_sprint_toggle = not _sprint_toggle
	elif event.is_action_released("sprint"):
		# The stick click is both: a quick tap toggles jog/walk, a hold sprints.
		if _sprint_press_t >= 0.0 and _sprint_press_t < tuning.hold_threshold_s and event is InputEventJoypadButton:
			walk_toggled = not walk_toggled
		_sprint_press_t = -1.0
	elif event.is_action_pressed("jog_toggle") and event is InputEventKey:
		walk_toggled = not walk_toggled
	elif event.is_action_pressed("lean_left") and Settings.is_toggle("lean_left"):
		_lean_toggle = 0 if _lean_toggle == -1 else -1
	elif event.is_action_pressed("lean_right") and Settings.is_toggle("lean_right"):
		_lean_toggle = 0 if _lean_toggle == 1 else 1



func _process(delta: float) -> void:
	if _drop_press_t >= 0.0:
		_drop_press_t += delta
	if _sprint_press_t >= 0.0:
		_sprint_press_t += delta
	if input_locked or bag_view.is_open:
		return
	var stick := Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down"))
	if stick.length() > 0.0:
		var curved: Vector2 = stick.normalized() * pow(stick.length(), tuning.stick_curve)
		var slow: float = tuning.interact_slowdown if interactor.target else 1.0
		var rate: float = tuning.stick_sensitivity * slow * delta
		_look(-curved.x * rate, -curved.y * rate)
	_update_camera(delta)


func _look(yaw: float, pitch: float) -> void:
	rotate_y(yaw)
	_pitch = clampf(_pitch + pitch, deg_to_rad(-88), deg_to_rad(88))
	head.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if mode == &"mantle":
		return
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_update_crouch_hold()
	var wish: Vector3 = Vector3.ZERO
	if not input_locked and not bag_view.is_open:
		var v: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = global_basis * Vector3(v.x, 0.0, v.y)
	if _volumes.has(&"ladder"):
		_ladder_move(wish, delta)
	elif pipe.physics(wish, delta):
		pass
	elif _volumes.has(&"water"):
		_swim_move(wish, delta)
	else:
		_ground_move(wish, delta)
	move_and_slide()
	if is_on_floor():
		_floor_y = global_position.y
	_push_ajar_doors()
	_land_and_fall()
	_footsteps(delta)
	carrier.physics_tick(delta)
	interactor.physics_tick(delta)
	var drain: float = 0.0
	if mode == &"sprint" and velocity.length() > 0.5:
		drain = tuning.sprint_drain
	elif mode == &"swim":
		drain = tuning.swim_cold_drain
	elif mode == &"pipe":
		drain = pipe.drain(tuning)
	state.tick_stamina(delta, drain)


func _ground_move(wish: Vector3, delta: float) -> void:
	mode = _pick_mode(wish)
	var speed: float = _speed_for(mode)
	var target: Vector3 = wish * speed
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	var rate: float = tuning.jog_speed / tuning.accel_time
	if target.length() < horiz.length():
		rate = tuning.sprint_speed / tuning.sprint_stop_time
	if not is_on_floor():
		rate *= tuning.air_control
	horiz = horiz.move_toward(target, rate * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	if not is_on_floor():
		velocity.y -= tuning.gravity * delta
	if _jump_buffer > 0.0 and not crouched:
		if _try_mantle():
			return
		if is_on_floor():
			velocity.y = sqrt(2.0 * tuning.gravity * tuning.jump_apex_m)


func _pick_mode(wish: Vector3) -> StringName:
	if crouched:
		return &"crouch"
	var load_kg: float = inventory.weight_kg() + (carrier.item.weight_kg if carrier.is_holding() else 0.0)
	if carrier.two_handed() or load_kg > tuning.max_load_kg or walk_toggled:
		return &"walk"
	var sprint_held: bool = _sprint_toggle if Settings.is_toggle("sprint") else Input.is_action_pressed("sprint")
	var forward: bool = wish.dot(-global_basis.z) > 0.5
	if sprint_held and forward and state.stamina > 0.0 and is_on_floor():
		return &"sprint"
	return &"jog"


func _speed_for(m: StringName) -> float:
	match m:
		&"crouch":
			return tuning.crouch_speed
		&"walk":
			return tuning.walk_speed
		&"sprint":
			return tuning.sprint_speed
	var load_kg: float = inventory.weight_kg() + (carrier.item.weight_kg if carrier.is_holding() else 0.0)
	return tuning.jog_speed * (tuning.heavy_load_mult if load_kg > tuning.heavy_load_kg else 1.0)


func _ladder_move(wish: Vector3, _delta: float) -> void:
	mode = &"ladder"
	var forward: float = wish.dot(-global_basis.z)
	velocity = Vector3(wish.x, 0.0, wish.z) * 0.5
	velocity.y = forward * tuning.ladder_speed
	if _jump_buffer > 0.0:
		_jump_buffer = 0.0
		velocity = global_basis.z * 2.0 + Vector3.UP * 2.0
		_volumes.erase(&"ladder")
	_fall_top = global_position.y


func _swim_move(wish: Vector3, delta: float) -> void:
	mode = &"swim"
	var area: Area3D = _volumes[&"water"]
	var surface_y: float = area.get_meta(&"surface_y", area.global_position.y)
	var target: Vector3 = wish * tuning.swim_speed
	velocity.x = move_toward(velocity.x, target.x, 4.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 4.0 * delta)
	# Float with the head just above the surface; jump climbs out at the edge.
	var want_y: float = surface_y - tuning.head_height + 0.2
	velocity.y = clampf((want_y - global_position.y) * 3.0, -2.0, 2.0)
	if _jump_buffer > 0.0 and _try_mantle():
		return
	_fall_top = global_position.y


## 03: automatic when jumping into a ledge between 0.5 m and 1.6 m high. Takes 0.6 s. Loud.
## dir, reach and the height window default to the body's facing and the tuning; a pipe tops out
## toward its wall with its own reach and window.
func _try_mantle(dir: Vector3 = Vector3.ZERO, reach: float = -1.0, lo: float = -1.0, hi: float = -1.0) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var fwd: Vector3 = -global_basis.z if dir == Vector3.ZERO else dir
	fwd.y = 0.0
	fwd = fwd.normalized()
	reach = tuning.mantle_reach_m if reach < 0.0 else reach
	lo = tuning.mantle_min_m if lo < 0.0 else lo
	hi = tuning.mantle_max_m if hi < 0.0 else hi
	var feet: Vector3 = global_position
	if not is_on_floor() and mode not in [&"swim", &"pipe"]:
		feet.y = _floor_y
	var probe: Vector3 = feet + fwd * reach
	var q := PhysicsRayQueryParameters3D.create(probe + Vector3.UP * (hi + 0.3), probe + Vector3.UP * (lo - 0.05), LAYER_WORLD)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit or hit.normal.y < 0.7:
		return false
	var h: float = hit.position.y - feet.y
	if h < lo or h > hi:
		return false
	# Room to stand (crouched at least) on top.
	var room := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS * 0.9
	cap.height = CROUCH_HEIGHT
	room.shape = cap
	room.transform = Transform3D(Basis(), hit.position + Vector3.UP * (CROUCH_HEIGHT * 0.5 + 0.05))
	room.collision_mask = LAYER_WORLD
	if not space.intersect_shape(room, 1).is_empty():
		return false
	_jump_buffer = 0.0
	mode = &"mantle"
	velocity = Vector3.ZERO
	NoiseEvent.emit(&"footstep", global_position, tuning.mantle_noise, self, &"mantle")
	var top: Vector3 = hit.position + fwd * 0.15
	var tw: Tween = create_tween()
	tw.tween_property(self, "global_position:y", top.y + 0.02, tuning.mantle_time * 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "global_position", top + Vector3.UP * 0.02, tuning.mantle_time * 0.4)
	tw.finished.connect(func() -> void:
		mode = &"walk"
		_fall_top = global_position.y)
	return true


func _land_and_fall() -> void:
	var on_floor: bool = is_on_floor()
	if not on_floor:
		_fall_top = maxf(_fall_top, global_position.y) if not _was_on_floor else global_position.y
	elif not _was_on_floor:
		var height: float = _fall_top - global_position.y
		if height > 1.0:
			NoiseEvent.emit(&"footstep", global_position, tuning.land_noise * surface_mult(_floor_surface()), self, &"land")
		var dmg: float = state.fall_damage(height)
		if dmg > 0.0 and state.damage(dmg):
			_collapse(&"fall")
	_was_on_floor = on_floor


## Phase 2 has no hospital yet: collapsing puts you back at the spawn point, healed.
func _collapse(cause: StringName) -> void:
	Events.player_collapsed.emit(cause)
	global_transform = _spawn
	velocity = Vector3.ZERO
	state.health = tuning.health_max


func _footsteps(delta: float) -> void:
	var horiz: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = horiz > 0.3 and (is_on_floor() or mode in [&"ladder", &"swim"])
	if not moving:
		return
	_stride += horiz * delta
	_bob_t += horiz * delta
	var stride: float = tuning.stride_m * (0.7 if mode == &"crouch" else 1.0)
	if _stride < stride:
		return
	_stride = 0.0
	var base: float = tuning.jog_noise
	match mode:
		&"crouch": base = tuning.crouch_noise
		&"walk": base = tuning.walk_noise
		&"sprint": base = tuning.sprint_noise
		&"ladder": base = tuning.ladder_noise
		&"swim": base = tuning.swim_noise
	var surface: StringName = _floor_surface()
	var mult: float = 1.0 if mode in [&"ladder", &"swim"] else surface_mult(surface)
	var sound: StringName = &"swim" if mode == &"swim" else (&"step_ladder" if mode == &"ladder" else StringName("step_" + surface))
	NoiseEvent.emit(&"footstep", global_position, base * mult, self, sound)


func _floor_surface() -> StringName:
	return Surfaces.of(_floor_ray.get_collider()) if _floor_ray.is_colliding() else Surfaces.DEFAULT


## Walking into an ajar door with something in both hands shoves it open (03).
func _push_ajar_doors() -> void:
	if not carrier.two_handed():
		return
	for i: int in get_slide_collision_count():
		var d: Interactable = Interactable.from_collider(get_slide_collision(i).get_collider())
		if d is Door and (d as Door).state == &"ajar":
			(d as Door).push(self)


func _update_crouch_hold() -> void:
	if input_locked:
		return
	if Input.is_action_just_pressed("crouch_hold") and Settings.is_toggle("crouch_hold"):
		_try_crouch(not crouched)
	elif Input.is_action_just_pressed("crouch_hold"):
		_try_crouch(true)
	elif Input.is_action_just_released("crouch_hold") and not Settings.is_toggle("crouch_hold"):
		_try_crouch(false)


func _try_crouch(want: bool) -> void:
	if want == crouched:
		return
	if not want and test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT)):
		return # ceiling in the way
	crouched = want
	_set_height(CROUCH_HEIGHT if crouched else STAND_HEIGHT)


func _set_height(h: float) -> void:
	_shape.height = h
	_collider.position.y = h * 0.5


func _update_camera(delta: float) -> void:
	var head_y: float = tuning.crouch_head_height if crouched else tuning.head_height
	var bob_scale: float = tuning.bob_scale * float(Settings.values.get("bob_scale", 1.0))
	var bob: float = sin(_bob_t * TAU / tuning.stride_m) * tuning.bob_amount * bob_scale * clampf(Vector2(velocity.x, velocity.z).length() / tuning.jog_speed, 0.0, 1.5)
	head.position.y = move_toward(head.position.y, head_y, (tuning.head_height - tuning.crouch_head_height) / tuning.crouch_blend_time * delta)
	camera.position.y = bob
	# Hold to zoom: just the eyes squinting down the street, so it eases in and out.
	_zoom = move_toward(_zoom, 1.0 if Input.is_action_pressed("zoom") else 0.0, delta / tuning.zoom_time)
	camera.fov = float(Settings.values.get("fov", tuning.fov)) * lerpf(1.0, tuning.zoom_fov_scale, smoothstep(0.0, 1.0, _zoom))
	var want: float = 0.0
	if Settings.is_toggle("lean_left") or Settings.is_toggle("lean_right"):
		want = float(_lean_toggle)
	else:
		want = Input.get_action_strength("lean_right") - Input.get_action_strength("lean_left")
	_lean = move_toward(_lean, want, delta / tuning.lean_time)
	var offset: float = _lean * tuning.lean_offset_m
	# Lean stops at walls: the camera moves, the body does not, and it never clips through.
	if absf(offset) > 0.01:
		var side: Vector3 = global_basis.x * signf(offset)
		var q := PhysicsRayQueryParameters3D.create(head.global_position, head.global_position + side * (absf(offset) + 0.15), LAYER_WORLD)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			offset = signf(offset) * maxf(0.0, head.global_position.distance_to(hit.position) - 0.15)
	lean_pivot.position.x = offset
	lean_pivot.rotation.z = -_lean * deg_to_rad(tuning.lean_angle_deg)
