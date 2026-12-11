extends SceneTree
## Wall paper review: from 2.5 m back, at eye height, looks at six placed paper pieces (posters,
## flyers, notices, picked at random with a fixed seed) and saves a 2x3 sheet to
## docs/screens/look/paper_sheet.png, plus one close shot 0.8 m from a cluster to prove
## legibility, saved to docs/screens/look/paper_close.png. Windowed:
##   godot -s res://tools/paper_shots.gd
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

const OUT_SHEET: String = "C:/slumscape/docs/screens/look/paper_sheet.png"
const OUT_CLOSE: String = "C:/slumscape/docs/screens/look/paper_close.png"
const LC = preload("res://tools/look_compare.gd")
const PANEL: Vector2i = Vector2i(800, 450)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("paper_shots: hard timeout, quitting")
		quit(1))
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
	cam.global_position = Vector3(LC.STREET_A.x, 1.7, LC.STREET_A.y)
	await create_timer(5.0).timeout # chunks stream in round the camera

	# Real placed paper: centres of paper quads (any surface whose material samples a paper_atlas),
	# wherever the paper shader (shared with graffiti) put them, anywhere currently streamed in.
	# Paper is sparse (one atlas set per whole city, like graffiti), so unlike litter_shots this
	# does not restrict to one street: it takes whatever is loaded within the streamer's load
	# radius around the camera and uses that.
	var targets: Array = []
	var normals: Array = []
	for mi: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(s)
			if not (mat is ShaderMaterial):
				continue
			var atlas: Texture2D = (mat as ShaderMaterial).get_shader_parameter("atlas")
			if atlas == null or not String(atlas.resource_path).contains("paper_atlas"):
				continue
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_NORMAL]
			for q in range(0, v.size(), 6):
				var c: Vector3 = mi.global_transform * ((v[q] + v[q + 2]) * 0.5)
				targets.append(c)
				normals.append((mi.global_transform.basis * n[q]).normalized())
	print("paper pieces streamed in: ", targets.size())
	if targets.is_empty():
		print("no paper pieces loaded near the look street; nothing to shoot")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var sheet := Image.create(PANEL.x * 2, PANEL.y * 3, false, Image.FORMAT_RGB8)
	for i in 6:
		var idx: int = rng.randi_range(0, targets.size() - 1)
		var t: Vector3 = targets[idx]
		var n: Vector3 = normals[idx]
		cam.global_position = t + n * 2.5 + Vector3(0.0, 1.7 - t.y, 0.0)
		cam.look_at(t)
		print("panel ", i, " looks at ", t)
		await create_timer(3.0 if i == 0 else 0.6).timeout
		var f: Image = root.get_texture().get_image()
		f.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_NEAREST)
		f.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(f, Rect2i(Vector2i.ZERO, PANEL), Vector2i((i % 2) * PANEL.x, (i / 2) * PANEL.y))
	sheet.save_png(OUT_SHEET)

	# Close shot: 0.8 m from the first target, to prove legibility.
	var t0: Vector3 = targets[0]
	var n0: Vector3 = normals[0]
	cam.global_position = t0 + n0 * 0.8 + Vector3(0.0, 1.7 - t0.y, 0.0)
	cam.look_at(t0)
	await create_timer(0.6).timeout
	var close: Image = root.get_texture().get_image()
	close.convert(Image.FORMAT_RGB8)
	close.save_png(OUT_CLOSE)
	quit()
