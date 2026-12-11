extends SceneTree
## Fire escape review: for two fire escapes from data/world/route_kit_index.json, one shot from the
## yard and one from the first landing looking up the ladder through the hatch above, saved as a
## 2x2 sheet to docs/screens/look/fire_escape_sheet.png. Windowed:
##   godot -s res://tools/fire_escape_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

const OUT: String = "C:/slumscape/docs/screens/look/fire_escape_sheet.png"
const PANEL: Vector2i = Vector2i(800, 450)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(PANEL * 2)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/route_kit_index.json"))
	var escapes: Array = index.fire_escapes
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	for c in city.find_children("*", "Node", true, false):
		if is_instance_valid(c) and c.get_script() and (c.get_script() as Script).resource_path.get_file() in ["day_night.gd", "rain.gd"]: # fixed light, dry streets
			c.free()
	await create_timer(2.0).timeout
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	(city.get("rig") as Node).call("apply", load("res://data/tuning/light_day.tres"))
	var sheet := Image.create(PANEL.x * 2, PANEL.y * 2, false, Image.FORMAT_RGB8)
	for i in 2:
		var e: Dictionary = escapes[i * 7 % escapes.size()]
		var wall := Vector3(e.wall_x, 0.0, e.wall_z)
		var n := Vector3(e.normal_x, 0.0, e.normal_z)
		var along := Vector3(e.along_x, 0.0, e.along_z)
		cam.global_position = wall + n * 6.0 + along * 2.0 + Vector3.UP * 1.7
		await create_timer(4.0 if i == 0 else 2.0).timeout # chunks stream in round the camera
		cam.look_at(wall + Vector3.UP * float(e.ground_floor_h))
		await create_timer(0.5).timeout
		_panel(sheet, Vector2i(0, i))
		# Stand on the first landing beside its hatch and look up at the next.
		cam.global_position = wall + n * 0.6 + Vector3.UP * (float(e.ground_floor_h) + 1.6)
		cam.look_at(cam.global_position + Vector3.UP * 3.0 + n * 0.3 + along * 0.5)
		await create_timer(0.5).timeout
		_panel(sheet, Vector2i(1, i))
	sheet.save_png(OUT)
	quit()


func _panel(sheet: Image, at: Vector2i) -> void:
	var f: Image = root.get_texture().get_image()
	f.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_NEAREST)
	f.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(f, Rect2i(Vector2i.ZERO, PANEL), at * PANEL)
