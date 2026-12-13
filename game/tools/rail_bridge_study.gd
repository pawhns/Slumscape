extends SceneTree
## A Rail Cut street bridge (tools/rail_bridge.gd) in the built city: from above, along the street,
## over the lip, from the cut's floor and under the deck, by day, and the underside at night.
## Needs a world build first.
##   godot -s res://tools/rail_bridge_study.gd -- --out=<dir> [--at=<index in the built list>]
## Loads only the chunks round the bridge. Untyped on purpose: SceneTree scripts compile before
## autoloads exist.

var _out: String = "/tmp/rail_bridge/"
var _index: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--at="):
			_index = int(a.substr(5))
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
	var cut = load("res://tools/rail_cut.gd").new(meta, curbs, func(_x, _z): return true, load("res://data/tuning/world_build.tres").rail_bridges_at)
	var br = cut.bridges[_index]
	var x: Transform3D = br.xform()
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	for c in idx.chunks:
		var b: Dictionary = c.bounds
		var dx: float = max(max(b.x0 - br.centre.x, br.centre.x - b.x1), 0.0)
		var dz: float = max(max(b.z0 - br.centre.y, br.centre.y - b.z1), 0.0)
		if Vector2(dx, dz).length() < 75.0:
			world.add_child((load(c.scene) as PackedScene).instantiate())
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 65.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var street := Vector3(br.u.x, 0, br.u.y)   # along the street, local
	var across := Vector3(br.v.x, 0, br.v.y)
	var eye := Vector3(0, 1.8, 0)
	for v in [["above", Vector3(-20, 22, 24), Vector3.ZERO],
			["street", street * -20.0 + eye, street * 10.0 + Vector3(0, 0.6, 0)],
			["sidewalk", street * -13.0 + across * 6.2 + eye, street * 12.0 + across * 6.6 + Vector3(0, 0.9, 0)],
			["joint", street * -10.5 + across * 2.0 + eye, street * -6.0 + across * 5.0],
			["lip", br.at(br.walk + 9.0, br.half_w + 2.4, 1.8), br.at(br.walk, -1.0, 0.2)],
			["cut", Vector3(-25, -4.2, 1.5), Vector3(0, -2.2, 0)],
			["under", Vector3(-9, -4.2, 2.5), Vector3(4, -2.4, -4.5)],
			["soffit", Vector3(-3, -4.2, 4.5), Vector3(2.5, -0.6, -4.0)]]:
		cam.global_position = x * (v[1] as Vector3)
		cam.look_at(x * (v[2] as Vector3))
		await _frames(5)
		_shot("%s_day.png" % v[0])
		if v[0] == "under" or v[0] == "street":
			rig.apply(load("res://data/tuning/light_night.tres"))
			RenderingServer.global_shader_parameter_set("practical_glow", 1.0)
			await _frames(5)
			_shot("%s_night.png" % v[0])
			rig.apply(load("res://data/tuning/light_day.tres"))
			RenderingServer.global_shader_parameter_set("practical_glow", 0.0)
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		if String(mi.get_parent().name).begins_with("RailBridge"):
			print(mi.name, " tris ", mi.mesh.get_faces().size() / 3)
	quit()


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _shot(file: String) -> void:
	print("shot ", file)
	root.get_viewport().get_texture().get_image().save_png(_out + file)
