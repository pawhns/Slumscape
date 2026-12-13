extends SceneTree
## Billboards (Billboard): every face on a rooftop frame on a rowhouse, and the pole kind beside
## them, day and night, with the orange 1.8 m stand-in, to judge scale, read and the lamps.
##   godot -s res://tools/billboard_study.gd -- --out=<dir>

var _out: String = "/tmp/billboards/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	mi.material_override = m
	parent.add_child(mi)


func _shot(rig: LightRig, name: String, presets: Array) -> void:
	for preset: String in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if preset == "night" else 0.0)
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png(_out + "%s_%s.png" % [name, preset])
		print("shot ", name, " ", preset)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(200, 0.1, 80), Vector3(0, -0.05, -10), Color(0.42, 0.41, 0.4))
	_box(world, Vector3(200, 0.15, 4.75), Vector3(0, 0.0, 2.4), Color(0.6, 0.6, 0.58))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var names: Array = Billboard.face_names()
	var x: float = 0.0
	for i in names.size():
		var spec: Dictionary = {"type": ["a", "b", "c", "e"][i % 4], "floors": 3, "width": 8.5, "dress_seed": 40 + i,
			"side_left": "party", "side_right": "party"}
		var h: Node3D = HouseAssembler.build(spec)
		h.position = Vector3(x, 0, 0)
		world.add_child(h)
		var b: Node3D = Billboard.build({"kind": "roof", "face": names[i], "seed": i, "days": 212 - i * 37})
		b.position = Vector3(x, float(h.get_meta("top_y")), -float(h.get_meta("depth_m")) * 0.4)
		world.add_child(b)
		x += 8.5
	var p: Node3D = Billboard.build({"kind": "pole", "face": "seaborne", "back": "sudz_light", "height_m": 10.0, "seed": 9})
	p.position = Vector3(-14.0, 0, -6.0)
	world.add_child(p)
	_box(world, Vector3(0.42, 1.8, 0.24), Vector3(-12.0, 0.9, -4.0), Color(0.95, 0.45, 0.1))
	await create_timer(0.8).timeout
	# a face at a time, from across the street at eye height
	for i in names.size():
		cam.position = Vector3(i * 8.5, 1.65, 22.0)
		cam.look_at(Vector3(i * 8.5, 14.0, -4.0))
		await _shot(rig, "face_%d_%s" % [i, names[i]], ["day"])
	cam.position = Vector3(-30.0, 1.65, 30.0)
	cam.look_at(Vector3(10.0, 10.0, -5.0))
	await _shot(rig, "street", ["day", "night"])
	cam.position = Vector3(-6.0, 1.65, 10.0)
	cam.look_at(Vector3(-14.0, 9.0, -6.0))
	await _shot(rig, "pole", ["day", "night"])
	cam.position = Vector3(-13.0, 12.5, -3.0)
	cam.look_at(Vector3(-14.0, 11.0, -6.0))
	await _shot(rig, "pole_catwalk", ["day"])
	cam.position = Vector3(4.0, 14.0, -14.0)
	cam.look_at(Vector3(0.0, 11.0, -4.0))
	await _shot(rig, "roof_back", ["day"])
	quit()
