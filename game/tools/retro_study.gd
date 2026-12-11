extends SceneTree
## Retro resolution study: renders day and night street shots with the post shader's pixel grid
## off, at 448 lines (PS2) and at 360 lines, into docs/screens/look/retro_study.png. Windowed only:
##   godot -s res://tools/retro_study.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const LINES: Array = [0.0, 448.0, 360.0]
const PANEL := Vector2i(640, 360)
## position, look target, light preset
const SHOTS: Array = [
	[Vector3(2101.0, 1.7, 1003.0), Vector3(2139.0, 1.5, 1031.0), "day"],
	[Vector3(2105.5, 1.75, 1024.0), Vector3(2125.0, 1.6, 1030.0), "day"],
	[Vector3(2101.0, 1.7, 1003.0), Vector3(2139.0, 1.5, 1031.0), "night"],
]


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
	var posts: Array = []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mat = m.material_override
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path.ends_with("print_run_post.gdshader"):
			posts.append(mat)
	var sheet := Image.create(PANEL.x * LINES.size(), PANEL.y * SHOTS.size(), false, Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		(city.get("rig") as Node).call("apply", load("res://data/tuning/light_%s.tres" % s[2]))
		cam.global_position = s[0]
		cam.look_at(s[1])
		for j in LINES.size():
			for mat in posts:
				mat.set_shader_parameter("retro_lines", LINES[j])
			await create_timer(3.0 if i == 0 and j == 0 else 1.0).timeout
			var frame: Image = root.get_texture().get_image()
			if i == 1:
				frame.save_png(OUT + "retro_%d.png" % int(LINES[j]))
			if i == 2:
				frame.save_png(OUT + "retro_night_%d.png" % int(LINES[j]))
			frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_NEAREST)
			frame.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(j * PANEL.x, i * PANEL.y))
	sheet.save_png(OUT + "retro_study.png")
	print("posts found: ", posts.size())
	quit()
