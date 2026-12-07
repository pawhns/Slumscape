extends SceneTree
## Gym review shots plus frame time at 1080p and 4K. Windowed only (headless does not render):
##   godot -s res://tools/gym_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist, so naming Player here fails.

const OUT: String = "C:/slumscape/docs/screens/phase2/"
const TIMED_FRAMES: int = 120


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	change_scene_to_file("res://scenes/test/gym.tscn")
	await _frames(20)
	var p = current_scene.find_children("*", "CharacterBody3D", true, false)[0]

	# Ajar solid door at (-5.5, 0, -14): stand in front, look at the panel so the label shows.
	_place(p, Vector3(-5.05, 0.1, -12.6), 0.0, -0.15)
	for i in 30:
		await physics_frame  # let the interactor ray and 0.15 s occlusion check catch up
	print("door target: ", p.interactor.target)
	_shot("01_door_label.png")

	# Sprint down the concrete lane with the overlay on: footstep rings by speed.
	root.get_node("Debug").noise_overlay = true
	_place(p, Vector3(0, 0.1, 6), 0.0, -0.35)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 90:
		await physics_frame  # render frames are uncapped, so count physics ticks for real movement
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _frames(2)
	_shot("03_noise_overlay.png")
	root.get_node("Debug").noise_overlay = false
	await _frames(150)

	_place(p, Vector3(0, 0.1, 8), 0.0, -0.1)
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(3840, 2160)]:
		DisplayServer.window_set_size(size)
		for night: bool in [false, true]:
			current_scene.rig.apply(load("res://data/tuning/light_%s.tres" % ("night" if night else "day")))
			await _frames(15)
			var t0: int = Time.get_ticks_usec()
			await _frames(TIMED_FRAMES)
			print("gym %dx%d %s: %.2f ms" % [size.x, size.y, "night" if night else "day", (Time.get_ticks_usec() - t0) / 1000.0 / TIMED_FRAMES])
	quit()


func _place(p, pos: Vector3, yaw: float, pitch: float) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.rotation.y = yaw
	p.head.rotation.x = pitch
	p._pitch = pitch


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(file: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + file)
