extends SceneTree
## Scripted demo of Phases 1 and 2 for the developer. Record with Godot's movie writer:
##   godot --write-movie C:/slumscape/docs/demo/demo.avi --fixed-fps 30 --resolution 1280x720 -s res://tools/demo_video.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

const FPS: float = 30.0

var _label: Label
var p


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_make_caption()

	change_scene_to_file("res://scenes/debug/sim_debug_map.tscn")
	await _wait(0.3)
	current_scene._set_speed(100.0)
	_cap("Phase 1: the city runs on its own, here at 100x: commutes, corner dealing, arrests")
	await _wait(9.0)

	change_scene_to_file("res://scenes/test/style_corner.tscn")
	await _wait(0.3)
	_cap("Phase 2 style test: graybox Mercer Flats corner, day")
	await _sway(current_scene.get_node("Camera3D"), 4.5)
	current_scene.set_night(true)
	_cap("Night: sodium pools, lit windows, dark spots to hide in")
	await _sway(current_scene.get_node("Camera3D"), 4.5)

	change_scene_to_file("res://scenes/test/gym.tscn")
	await _wait(0.3)
	p = current_scene.find_children("*", "CharacterBody3D", true, false)[0]

	_cap("Gym: noise overlay (F3). Sprinting across seven surfaces: carpet to glass")
	root.get_node("Debug").noise_overlay = true
	_place(Vector3(-14.5, 0.1, -2.0), -PI / 2, -0.32)
	await _wait(0.6)
	Input.action_press("sprint")
	await _walk(4.0)
	Input.action_release("sprint")
	await _wait(1.0)

	_cap("Crouching is quiet: smaller rings")
	_place(Vector3(-14.5, 0.1, 1.0), -PI / 2, -0.32)
	p.crouched = true
	await _walk(4.0)
	p.crouched = false
	await _wait(0.8)

	_cap("Mantle: 0.8 m and 1.2 m ledges climb, 1.7 m is too high")
	for x: float in [15.0, 18.0, 21.0]:
		_place(Vector3(x, 0.1, 9.0), 0.0, -0.2)
		await _wait(0.4)
		_tap("jump", 0.0)
		Input.action_press("move_forward")
		await _wait(0.25)
		_tap("jump", 0.0)
		await _wait(1.4)
		Input.action_release("move_forward")
		await _wait(0.4)

	_cap("Kick a hollow door: one kick breaks it, loud (20 m)")
	_place(Vector3(-10.5, 0.1, -12.7), 0.0, -0.15)
	await _wait(0.8)
	_tap("primary", 0.1)
	await _wait(1.6)

	_cap("A 30 kg TV takes two hands: it blocks the view and forces a walk")
	_place(Vector3(-5.5, 0.1, -11.8), 0.0, -0.05)
	var tv = current_scene.get_node("loot_tv_crt_27")
	tv.find_children("*", "Pickup", false, false)[0].interact(p, false)
	await _wait(1.5)
	_cap("Walking into an ajar door pushes it open, loudly")
	await _walk(2.6)
	_cap("Throw: hold to charge, release. Heavy things don't go far")
	await _turn(0.5, -0.1, 0.5)
	_tap("primary", 0.8)
	await _wait(2.2)

	_cap("Pockets and a volume-based bag, looked into in first person (Tab)")
	_place(Vector3(0.0, 0.1, 8.0), 0.0, 0.0)
	var db = load("res://scripts/util/item_db.gd")
	for id: String in ["cash_roll", "loot_wallet", "food_canned_beans", "loot_laptop", "tool_flashlight", "junk_bottle"]:
		p.inventory.add(db.get_item(StringName(id)))
	await _wait(0.5)
	_tap("inventory", 0.0)
	await _wait(3.5)
	_tap("inventory", 0.0)
	await _wait(0.5)

	_cap("Night in the gym: streetlight pool, footsteps still ring")
	current_scene.rig.apply(load("res://data/tuning/light_night.tres"))
	_place(Vector3(30.0, 0.1, 22.0), 0.0, -0.3)
	await _wait(0.5)
	await _walk(3.5)
	change_scene_to_file("res://scenes/test/style_corner.tscn")
	await _wait(0.3)
	current_scene.set_night(true)
	_cap("Slumscape, Phase 2. Next: the whole city in whitebox, then street by street")
	await _sway(current_scene.get_node("Camera3D"), 3.5)
	quit()


func _make_caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.6)
	bar.position = Vector2(0, 660)
	bar.size = Vector2(1280, 60)
	layer.add_child(bar)
	_label.position = Vector2(32, 670)
	layer.add_child(_label)


func _cap(text: String) -> void:
	_label.text = text


func _wait(seconds: float) -> void:
	for i in int(seconds * FPS):
		await process_frame


func _place(pos: Vector3, yaw: float, pitch: float) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.rotation.y = yaw
	p._pitch = pitch
	p.head.rotation.x = pitch


func _walk(seconds: float) -> void:
	Input.action_press("move_forward")
	await _wait(seconds)
	Input.action_release("move_forward")


func _turn(yaw_by: float, pitch: float, seconds: float) -> void:
	var y0: float = p.rotation.y
	var p0: float = p._pitch
	var n: int = int(seconds * FPS)
	for i in n:
		var t: float = float(i + 1) / n
		p.rotation.y = y0 + yaw_by * t
		p._pitch = lerpf(p0, pitch, t)
		p.head.rotation.x = p._pitch
		await process_frame


func _tap(action: String, hold_s: float) -> void:
	_send(action, true)
	await _wait(hold_s)
	_send(action, false)


func _send(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func _sway(cam: Camera3D, seconds: float) -> void:
	var base: float = cam.rotation.y
	var n: int = int(seconds * FPS)
	for i in n:
		cam.rotation.y = base + sin(float(i) / n * PI) * 0.08
		await process_frame
