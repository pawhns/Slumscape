extends SceneTree
## District light study: one Mercer street shot under every district's day, dusk and night preset
## (data/tuning/districts), so the palettes can be judged side by side. Rows are districts.
## Writes docs/screens/look/district_study.png. Windowed only:
##   godot -s res://tools/district_study.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const PANEL := Vector2i(640, 360)
const DISTRICTS: Array = ["mercer_flats", "old_harbor", "container_port", "downtown"]
const TODS: Array = ["day", "dusk", "night"]
const AT := Vector3(2101.0, 1.7, 1003.0)
const LOOK := Vector3(2139.0, 1.5, 1031.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	for c in city.find_children("*", "Node", true, false):
		if is_instance_valid(c) and c.get_script() and (c.get_script() as Script).resource_path.get_file() in ["day_night.gd", "rain.gd"]: # fixed light, dry streets
			c.free() # the clock would override the shot's preset
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	cam.global_position = AT
	cam.look_at(LOOK)
	var sheet := Image.create(PANEL.x * TODS.size(), PANEL.y * DISTRICTS.size(), false, Image.FORMAT_RGB8)
	for i in DISTRICTS.size():
		for j in TODS.size():
			(city.get("rig") as Node).call("apply", load("res://data/tuning/districts/%s_%s.tres" % [DISTRICTS[i], TODS[j]]))
			await create_timer(3.0 if i == 0 and j == 0 else 0.8).timeout
			var frame: Image = root.get_texture().get_image()
			frame.save_png(OUT + "district_%s_%s.png" % [DISTRICTS[i], TODS[j]])
			frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(j * PANEL.x, i * PANEL.y))
	sheet.save_png(OUT + "district_study.png")
	quit()
