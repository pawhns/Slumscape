extends SceneTree
## The Rail Cut's street bridges (tools/rail_bridge.gd) in the built city: each from the street, from
## the cut's floor and from above, by day, and from the floor at night. Needs a world build first.
##   godot -s res://tools/rail_bridge_study.gd -- --out=<dir> [--only=<index along the cut>]
## Loads only the chunks along the cut. Untyped on purpose: SceneTree scripts compile before
## autoloads exist.

var _out: String = "/tmp/rail_bridge/"
var _only: int = -1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--only="):
			_only = int(a.substr(7))
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig = LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_field.json"))
	var curbs = load("res://tools/curb_mesher.gd").new(meta, Image.load_from_file(ProjectSettings.globalize_path("res://data/world/street_field.png")))
	var cut = load("res://tools/rail_cut.gd").new(meta, curbs, func(_x, _z): return true, load("res://data/tuning/world_build.tres").rail_bridges)
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	for c in idx.chunks:
		var b: Dictionary = c.bounds
		for br in cut.bridges:
			if _only >= 0 and br.index != _only:
				continue
			var dx: float = max(max(b.x0 - br.centre.x, br.centre.x - b.x1), 0.0)
			var dz: float = max(max(b.z0 - br.centre.y, br.centre.y - b.z1), 0.0)
			if Vector2(dx, dz).length() < 75.0:
				world.add_child((load(c.scene) as PackedScene).instantiate())
				break
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 65.0
	cam.far = 1500.0
	world.add_child(cam)
	for night in [false, true]:
		rig.apply(load("res://data/tuning/light_%s.tres" % ("night" if night else "day")))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if night else 0.0)
		for br in cut.bridges:
			if _only >= 0 and br.index != _only:
				continue
			var x: Transform3D = br.xform()
			var street := Vector3(br.u.x, 0, br.u.y)   # along the street, local
			var across := Vector3(br.v.x, 0, br.v.y)
			var edge: float = br.walk / absf(br.u.y)   # the deck's reach along the cut
			for v in [["above", Vector3(-20, 22, 24), Vector3.ZERO, false],
					["street", street * -15.0 - across * (br.walk - 2.0) + Vector3(0, 1.8, 0), street * 6.0 + across * br.walk + Vector3(0, 1.0, 0), false],
					["cut", Vector3(-edge - 15.0, -4.2, 1.5), Vector3(-edge, -1.4, 0), true],
					["back", Vector3(edge + 15.0, -4.2, -1.5), Vector3(edge, -1.4, 0), false],
					["under", Vector3(-edge - 1.0, -4.2, 2.5), Vector3(4, -2.4, -4.5), false]]:
				if night and not v[3]:
					continue
				cam.global_position = x * (v[1] as Vector3)
				cam.look_at(x * (v[2] as Vector3))
				await _frames(5)
				_shot("%d_%s_%s.png" % [br.index, v[0], "night" if night else "day"])
	quit()


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _shot(file: String) -> void:
	print("shot ", file)
	root.get_viewport().get_texture().get_image().save_png(_out + file)
