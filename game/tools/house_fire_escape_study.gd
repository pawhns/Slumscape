extends SceneTree
## A walk-up's rear fire escape (FireEscape, built with HouseMass), with a 1.8 m stand-in on a
## landing and at the drop ladder's bin height:
##   godot -s res://tools/house_fire_escape_study.gd -- --out=<dir>

var _out: String = "res://docs/screens/buildings/fire_escape/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	_run.call_deferred()


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mi.material_override = mat
	parent.add_child(mi)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig = LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(60, 0.1, 60), Vector3(0, -0.05, -10), Color(0.42, 0.42, 0.43))
	var h: Node3D = HouseAssembler.build({"type": "e", "floors": 4, "width": 8.5, "dress_seed": 4,
		"district": "MERCER FLATS", "fire_escape": true, "side_left": "party", "side_right": "party"})
	world.add_child(h)
	var fe: Dictionary = h.get_meta("fire_escape")
	var depth: float = float(h.get_meta("depth_m"))
	var cx: float = (float(fe.x0) + float(fe.x1)) * 0.5
	var l1: float = float(fe.landings[0].y)
	_box(world, Vector3(0.42, 1.8, 0.24), Vector3(cx - 0.6, l1 + 0.9, -depth - 0.6), Color(0.95, 0.45, 0.1))
	_box(world, Vector3(1.8, 1.3, 1.3), Vector3(cx + 0.55, 0.65, -depth - 0.65), Color(0.3, 0.35, 0.3))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	var shots: Array = [
		["rear", Vector3(cx + 4.0, 2.0, -depth - 9.0), Vector3(cx, 6.0, -depth)],
		["landing", Vector3(cx + 2.2, l1 + 1.6, -depth - 3.2), Vector3(cx, l1 + 0.5, -depth - 0.4)],
		["drop", Vector3(cx - 2.0, 1.6, -depth - 3.0), Vector3(cx + 0.4, 2.6, -depth)],
		["roof", Vector3(cx + 2.5, float(h.get_meta("top_y")) + 2.5, -depth - 2.5), Vector3(cx, float(h.get_meta("top_y")), -depth)],
	]
	for s: Array in shots:
		cam.position = s[1]
		cam.look_at(s[2])
		for preset in ["day", "night"] if s[0] == "rear" else ["day"]:
			rig.apply(load("res://data/tuning/light_%s.tres" % preset))
			await create_timer(0.6).timeout
			var path: String = _out + "%s_%s.png" % [s[0], preset]
			root.get_texture().get_image().save_png(path)
			print("shot: ", path)
	quit()
