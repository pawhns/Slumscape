extends SceneTree
## Shots inside the Carver Arms walk-up: lobby with mailboxes, a landing, a flat door.
##   godot -s res://tools/carver_study.gd -- --out=<dir>

var _out: String = "res://../docs/screens/buildings/interiors/carver/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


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
	var c = (load("res://scenes/interiors/carver_arms.tscn") as PackedScene).instantiate()
	c.spawn_extras = false
	world.add_child(c)
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 70.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	var x0: float = c.UNIT_W + c.CORE_WALL
	var cw: float = c.CORE_W - c.CORE_WALL * 2.0
	var fh: float = c.FLOOR_H
	# the lobby from just inside the street door, looking at the mailboxes on the B wall
	cam.position = Vector3(x0 + 0.4, 1.65, 0.3)
	cam.look_at(Vector3(x0 + cw, 1.2, 1.6))
	await _shot(rig, "lobby_mailboxes", ["day", "night"])
	# down the lobby to the stair
	cam.position = Vector3(x0 + cw * 0.5, 1.65, 0.2)
	cam.look_at(Vector3(x0 + cw * 0.5, 1.4, 5.0))
	await _shot(rig, "lobby", ["day"])
	# second-floor landing, both flat doors
	cam.position = Vector3(x0 + cw * 0.5, fh + 1.65, c.STAIR_FZ + 0.4)
	cam.look_at(Vector3(x0 + cw * 0.5, fh + 0.9, c.STAIR_FZ - 1.2))
	await _shot(rig, "landing_2", ["day", "night"])
	quit()
