extends SceneTree
## City review shots from the player's eyes at spawn. Windowed only:
##   godot -s res://tools/city_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

const OUT: String = "C:/slumscape/docs/screens/phase3/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	change_scene_to_file("res://scenes/world/city.tscn")
	await _frames(240)
	var p = current_scene.player
	print("player at ", p.global_position, " on floor ", p.is_on_floor())
	p.global_position += p.global_basis.z * 6.0 # step back to take in the whole front
	p._pitch = 0.15
	p.head.rotation.x = 0.15
	await _frames(30)
	_shot("city_spawn.png")
	p.rotation.y += PI
	await _frames(30)
	_shot("city_spawn_street.png")
	current_scene.rig.apply(load("res://data/tuning/light_night.tres"))
	await _frames(30)
	_shot("city_spawn_street_night.png")
	current_scene.rig.apply(load("res://data/tuning/light_day.tres"))
	# Mercer Flats: in front of the Carver Arms at eye height, then an oblique from 35 m up.
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	var b = idx.buildings["L12395"]
	var xf := Transform3D(Basis(Vector3.UP, b.hero_yaw), Vector3(b.hero_origin[0], 0, b.hero_origin[2]))
	current_scene.set_flying(true)
	var cam = current_scene.fly_cam
	cam.global_position = xf * Vector3(15, 1.65, -14)
	cam.look_at(xf * Vector3(15, 4, 6))
	await _frames(200)
	_shot("city_carver_street.png")
	cam.global_position = xf * Vector3(-30, 35, -50)
	cam.look_at(xf * Vector3(15, 0, 10))
	await _frames(200)
	_shot("city_carver_oblique.png")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(file: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + file)
