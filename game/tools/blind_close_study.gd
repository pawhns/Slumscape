extends SceneTree
## A venetian blind alone at arm's length, in a plain wall opening with daylight behind it: shut,
## half open, open, and half pulled up, from the room at three-quarters and from the street. Judges
## the slats' depth (lit tops, dark undersides), the ladder cords, the head rail and the pulls.
##   godot -s res://tools/blind_close_study.gd -- --out=<dir>

var _out: String = "res://../docs/screens/buildings/dressing/blinds/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _wall(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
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


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	# a 1.0 x 1.6 m opening in a 0.3 m wall, sill at 0.85 m; street toward +Z
	var wc := Color(0.86, 0.8, 0.68)
	_wall(world, Vector3(1.0, 0.85, 0.3), Vector3(-1.0, 0.425, 0.0), wc)
	_wall(world, Vector3(1.0, 0.85, 0.3), Vector3(1.0, 0.425, 0.0), wc)
	_wall(world, Vector3(3.0, 0.85, 0.3), Vector3(0.0, 0.425, 0.0), wc)
	_wall(world, Vector3(1.0, 1.6, 0.3), Vector3(-1.0, 1.65, 0.0), wc)
	_wall(world, Vector3(1.0, 1.6, 0.3), Vector3(1.0, 1.65, 0.0), wc)
	_wall(world, Vector3(3.0, 0.6, 0.3), Vector3(0.0, 2.75, 0.0), wc)
	_wall(world, Vector3(4.0, 0.1, 4.0), Vector3(0.0, -0.05, -1.5), Color(0.45, 0.32, 0.2))
	var blind := Blind.new()
	blind.width_m = 0.96
	blind.height_m = 1.58
	blind.position = Vector3(0.0, 2.44, -0.05)
	world.add_child(blind)
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	cam.make_current()
	var states: Array = [["shut", 0.0, 0.0], ["half", 0.5, 0.0], ["open", 1.0, 0.0], ["lifted", 1.0, 0.5]]
	for st in states:
		blind.set_tilt(st[1])
		blind.set_lift(st[2])
		cam.position = Vector3(-0.55, 1.75, -1.0)
		cam.look_at(Vector3(0.05, 1.7, -0.05))
		await create_timer(0.5).timeout
		_save("blind_%s_room_day" % st[0])
	blind.set_tilt(0.5)
	blind.set_lift(0.0)
	cam.position = Vector3(0.3, 1.9, -0.45)
	cam.look_at(Vector3(0.3, 2.3, -0.05))
	await create_timer(0.5).timeout
	_save("blind_rail_close_day")
	cam.position = Vector3(0.4, 1.6, 2.2)
	cam.look_at(Vector3(0.0, 1.65, 0.0))
	await create_timer(0.5).timeout
	_save("blind_half_street_day")
	quit()


func _save(name: String) -> void:
	var path: String = _out + name + ".png"
	root.get_texture().get_image().save_png(path)
	print("shot: ", path)
