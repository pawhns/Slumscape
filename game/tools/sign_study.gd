extends SceneTree
## The painted ads on row ends, one shot each, square on from across a street (12 m) and from the
## pavement below, to check every line of them reads in game (developer, 2026-12-12: free of
## grammatical errors and readable). Tries house seeds until each of the six ads has turned up.
##   godot -s res://tools/sign_study.gd -- --out=<dir>

var _out: String = "/tmp/signs/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var done: Dictionary = {}
	var seed: int = 0
	while done.size() < 6 and seed < 300:
		seed += 1
		var h: Node3D = HouseAssembler.build({"type": "a", "floors": 4, "width": 8.5, "dress_seed": seed, "side_right": "party"})
		var found: Array = (h.get_meta("side_signs") as Array).filter(func(s: Dictionary) -> bool: return not done.has(str(s.px)))
		if found.is_empty():
			h.free()
			continue
		world.add_child(h)
		var s: Dictionary = found[0]
		done[str(s.px)] = true
		var r: Rect2 = s.rect
		var mass: Node3D = h.get_node("mass")
		var c: Vector3 = mass.to_global(Vector3(-4.25, r.get_center().y, -r.get_center().x))
		var out: Vector3 = (mass.global_basis * Vector3.LEFT).normalized()
		await create_timer(0.5).timeout
		cam.position = c + out * 12.0
		cam.look_at(c)
		await create_timer(0.3).timeout
		root.get_texture().get_image().save_png(_out + "sign_%d_across.png" % done.size())
		cam.position = Vector3(c.x, 1.65, c.z) + out * 5.0 + (mass.global_basis * Vector3.BACK) * 3.0
		cam.look_at(c)
		await create_timer(0.3).timeout
		root.get_texture().get_image().save_png(_out + "sign_%d_below.png" % done.size())
		print("shot sign ", s.px, " seed ", seed)
		h.queue_free()
	quit()
