extends SceneTree
## Litter review: from eye height 3 m back, looks at six decals placed near the look_compare street
## (decals of every kind, picked at random with a fixed seed), and saves a 2x3 sheet to docs/screens/look/litter_sheet.png. Windowed:
##   godot -s res://tools/litter_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

const OUT: String = "C:/slumscape/docs/screens/look/litter_sheet.png"
const LC = preload("res://tools/look_compare.gd")
const PANEL: Vector2i = Vector2i(800, 450)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(PANEL * 2)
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
	# Aim at real decals: centres of decal quads (surface 1 of each chunk mesh) near the look street,
	# so the sheet shows what was placed rather than whatever a fixed framing happens to catch.
	cam.global_position = Vector3(LC.STREET_A.x, 1.7, LC.STREET_A.y)
	await create_timer(5.0).timeout # chunks stream in round the camera
	var targets: Array = []
	for mi: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() < 2:
			continue
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		for q in range(0, v.size(), 6):
			var c: Vector3 = mi.global_transform * ((v[q] + v[q + 2]) * 0.5)
			if Vector2(c.x, c.z).distance_to(LC.STREET_A) < 90.0:
				targets.append(c)
	print("decals near the look street: ", targets.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sheet := Image.create(PANEL.x * 2, PANEL.y * 3, false, Image.FORMAT_RGB8)
	for i in 6:
		var t: Vector3 = targets[rng.randi_range(0, targets.size() - 1)]
		var back := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * 3.0
		cam.global_position = t + back + Vector3(0.0, 1.7, 0.0)
		cam.look_at(t)
		print("panel ", i, " looks at ", t)
		await create_timer(3.0 if i == 0 else 0.6).timeout
		var f: Image = root.get_texture().get_image()
		f.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_NEAREST)
		f.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(f, Rect2i(Vector2i.ZERO, PANEL), Vector2i((i % 2) * PANEL.x, (i / 2) * PANEL.y))
	sheet.save_png(OUT)
	quit()
