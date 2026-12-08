extends SceneTree
## Phase 3 interiors review shots. Windowed only (headless does not render):
##   godot -s res://tools/interiors_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist (see tools/gym_shots.gd).

const OUT: String = "C:/slumscape/docs/screens/phase3/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	change_scene_to_file("res://scenes/test/interiors.tscn")
	await _frames(20)
	var p = current_scene.find_children("*", "CharacterBody3D", true, false)[0]

	# Motel exterior from the lot, facing the two-story block and the pole sign.
	_place(p, Vector3(11, 0.1, 30), 0.0, 0.12)
	await _frames(10)
	_shot("interiors_01_motel_exterior.png")

	# The upper walkway, seen from the lot below so the railing and rooms read clearly.
	_place(p, Vector3(2, 3.3, 8.3), -PI / 2, -0.05)
	await _frames(10)
	_shot("interiors_02_motel_walkway.png")

	# Inside room 2 (the player's room: x 4..8, z 0..6), facing the door and window.
	_place(p, Vector3(6, 0.1, 2), 3.14, -0.05)
	await _frames(10)
	_shot("interiors_03_motel_room_interior.png")

	# Carver Arms stair core, standing at its ground-floor foot, looking up the flight.
	_place(p, Vector3(30 + 7, 0.1, 0.5), 3.14159, 0.2)
	await _frames(10)
	_shot("interiors_04_carver_arms_stair.png")

	# Inside a procedural unit (demo_unit_a), showing its furnished room grid.
	_place(p, Vector3(30 + 20 + 3, 0.1, 3), 0.0, -0.1)
	await _frames(10)
	_shot("interiors_05_procedural_unit.png")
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
