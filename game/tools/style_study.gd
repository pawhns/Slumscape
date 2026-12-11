extends SceneTree
## Style study: the same street shots under a few post looks, side by side, so the developer can
## pin the look down. Writes docs/screens/look/style_study.png and style_<variant>_<shot>.png.
## Windowed only:
##   godot -s res://tools/style_study.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const PANEL := Vector2i(640, 360)
## Post shader overrides per variant; anything left out keeps the shader default.
const VARIANTS: Array = [
	["now", {}],
	["soft", {"line_strength": 0.35, "grit": 0.25, "misreg_px": 0.0, "gamma_crush": 1.06, "saturation": 1.05,
		"grain_amount": 0.012, "vignette": 0.15, "banding": 0.0,
		"shadow_tone": Vector3(0.97, 0.99, 1.02), "highlight_tone": Vector3(1.03, 1.0, 0.95)}],
	["clean", {"line_strength": 0.0, "grit": 0.0, "misreg_px": 0.0, "gamma_crush": 1.0, "saturation": 1.0,
		"grain_amount": 0.0, "vignette": 0.08, "banding": 0.0,
		"shadow_tone": Vector3(1.0, 1.0, 1.0), "highlight_tone": Vector3(1.0, 1.0, 1.0)}],
]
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
	var defaults: Dictionary = {}
	for v in VARIANTS:
		for k in (v[1] as Dictionary):
			defaults[k] = posts[0].get_shader_parameter(k)
	var sheet := Image.create(PANEL.x * VARIANTS.size(), PANEL.y * SHOTS.size(), false, Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		(city.get("rig") as Node).call("apply", load("res://data/tuning/light_%s.tres" % s[2]))
		cam.global_position = s[0]
		cam.look_at(s[1])
		for j in VARIANTS.size():
			for mat in posts:
				for k in defaults:
					mat.set_shader_parameter(k, (VARIANTS[j][1] as Dictionary).get(k, defaults[k]))
			await create_timer(3.0 if i == 0 and j == 0 else 1.0).timeout
			var frame: Image = root.get_texture().get_image()
			frame.save_png(OUT + "style_%s_%d.png" % [VARIANTS[j][0], i])
			frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(j * PANEL.x, i * PANEL.y))
	sheet.save_png(OUT + "style_study.png")
	print("posts found: ", posts.size())
	quit()
