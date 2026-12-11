extends SceneTree
## Building sides: a short row whose end house is exposed, a tall house beside a low one, each with
## its mass behind (what the world builder will place), shot from the row end, side-on and from the
## back corner, with the orange 1.8 m stand-in. For judging whether sides read as part of the house.
##   godot -s res://tools/side_study.gd -- --out=<dir> [--old-mass]

const MASS_DEPTH_M: float = 12.0
var _out: String = "res://../docs/screens/buildings/sides/"
var _old_mass: bool = false   # the plain sooty box the earlier studies used, for a before shot


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a == "--old-mass":
			_old_mass = true
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


func _tex(name: String, tile_m: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.albedo_texture = load("res://assets/textures/%s.png" % name)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s.png" % [name, preset]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(80, 0.1, 60), Vector3(0, -0.05, -5), _mat(Color(0.45, 0.45, 0.46)))
	_box(world, Vector3(80, 0.15, 4.75), Vector3(0, 0.0, 2.4), _tex("concrete_sidewalk", 2.0) if ResourceLoader.exists("res://assets/textures/concrete_sidewalk.png") else _mat(Color(0.6, 0.6, 0.58)))
	# a row: [type, floors, width, areaway]; the left end is exposed, the middle house is taller
	var row: Array = [["b", 3, 7.0, false], ["e", 4, 8.5, true], ["a", 3, 7.0, false], ["c", 2, 7.0, false]]
	var x: float = 0.0
	var houses: Array = []
	for r: Array in row:
		var spec: Dictionary = {"type": r[0], "floors": r[1], "width": r[2], "areaway": r[3],
			"district": "MERCER FLATS", "dress_seed": 3 + int(x)}
		var h: Node3D = HouseAssembler.build(spec)
		h.position = Vector3(x + float(r[2]) * 0.5, 0, 0)
		world.add_child(h)
		houses.append(h)
		if _old_mass:
			var y: float = float(h.get_meta("top_y"))
			_box(h, Vector3(r[2], y, MASS_DEPTH_M), Vector3(0, y * 0.5, -0.32 - MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))
		x += float(r[2])
	_box(world, Vector3(0.42, 1.8, 0.24), Vector3(-1.5, 0.9, 2.0), _mat(Color(0.95, 0.45, 0.1)))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	cam.position = Vector3(-7.0, 1.65, 6.0)
	cam.look_at(Vector3(2.0, 5.0, -2.0))
	await _shot(rig, "row_end", ["day", "night"])
	cam.position = Vector3(-12.0, 4.0, -5.0)
	cam.look_at(Vector3(0.0, 5.0, -5.0))
	await _shot(rig, "side_on", ["day"])
	cam.position = Vector3(-8.0, 6.0, -18.0)
	cam.look_at(Vector3(4.0, 5.0, -4.0))
	await _shot(rig, "back_corner", ["day", "night"])
	cam.position = Vector3(10.0, 16.0, 8.0)
	cam.look_at(Vector3(10.0, 9.0, -3.0))
	await _shot(rig, "step_roofs", ["day"])
	cam.position = Vector3(2.5, 1.65, -16.5)
	cam.look_at(Vector3(4.5, 3.0, -12.0))
	await _shot(rig, "yard", ["day"])
	cam.position = Vector3(-2.4, 4.5, -6.0)
	cam.look_at(Vector3(0.0, 6.5, -8.0))
	await _shot(rig, "side_close", ["day"])
	# pipes: each climbable run on the end houses, close, then one with a 1.8 m stand-in hanging on it
	var n: int = 0
	for h: Node3D in [houses[0], houses[1]]:
		for run: Dictionary in h.get_meta("pipe_runs", []):
			var base: Vector3 = h.to_global(run.base)
			var out: Vector3 = run.out
			var al: Vector3 = run.al
			var mid: float = clampf((float(run.y0) + float(run.y1)) * 0.5, 2.0, 5.0)
			cam.position = base + out * 2.2 + al * 1.3 + Vector3.UP * (mid - 1.0)
			cam.look_at(base + Vector3.UP * mid)
			await _shot(rig, "pipe_%d" % n, ["day"])
			cam.position = base + out * 1.6 + al * 0.9 + Vector3.UP * (float(run.y1) + 0.4)
			cam.look_at(base + Vector3.UP * (float(run.y1) - 0.6))
			await _shot(rig, "pipe_%d_top" % n, ["day"])
			n += 1
	var dr: Dictionary = houses[0].get_meta("pipe_runs")[0]
	var hold: Vector3 = houses[0].to_global(PipeClimb.hold_point(dr, 2.6, 0.3, load("res://data/tuning/player_movement.tres")))
	_box(world, Vector3(0.42, 1.8, 0.24), hold + Vector3.UP * 0.9, _mat(Color(0.95, 0.45, 0.1)))
	cam.position = hold + (dr.out as Vector3) * 3.2 + (dr.al as Vector3) * 2.0 + Vector3.UP * 0.2
	cam.look_at(hold + Vector3.UP * 1.6)
	await _shot(rig, "pipe_climber", ["day"])
	quit()
