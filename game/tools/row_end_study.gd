extends SceneTree
## Row ends: one exposed side wall per house, for judging whether the big blank walls fill naturally
## and differ from house to house (SideDetail). Each house stands alone on a pavement with the
## orange 1.8 m stand-in at its corner; it is shot from the street at eye height and from across
## the lot, then freed.
##   godot -s res://tools/row_end_study.gd -- --out=<dir> [--count=8] [--night]

var _out: String = "res://../docs/screens/buildings/row_ends/"
var _count: int = 8
var _night: bool = false
const TYPES: Array[String] = ["a", "b", "c", "d", "e"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--count="):
			_count = int(a.substr(8))
		elif a == "--night":
			_night = true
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


func _shot(rig: LightRig, name: String) -> void:
	for preset: String in (["day", "night"] if _night else ["day"]):
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.5).timeout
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
	_box(world, Vector3(80, 0.1, 80), Vector3(0, -0.05, -10), Color(0.42, 0.41, 0.4))
	_box(world, Vector3(80, 0.15, 4.75), Vector3(0, 0.0, 2.4), Color(0.6, 0.6, 0.58))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	for i in _count:
		var spec: Dictionary = {"type": TYPES[i % TYPES.size()], "floors": 3 + i % 2, "width": [7.0, 8.5, 10.0][i % 3],
			"district": "MERCER FLATS", "dress_seed": 100 + i * 7, "side_left": "exposed", "side_right": "party"}
		var h: Node3D = HouseAssembler.build(spec)
		world.add_child(h)
		var hx: float = float(spec.width) * 0.5
		var depth: float = float(h.get_meta("depth_m"))
		var top: float = float(h.get_meta("top_y"))
		var guy := Node3D.new()
		world.add_child(guy)
		_box(guy, Vector3(0.42, 1.8, 0.24), Vector3(-hx - 1.2, 0.9, 1.0), Color(0.95, 0.45, 0.1))
		await create_timer(0.6).timeout
		cam.position = Vector3(-hx - 9.0, 1.65, 5.0)
		cam.look_at(Vector3(-hx, top * 0.45, -depth * 0.45))
		await _shot(rig, "end_%d_street" % i)
		cam.position = Vector3(-hx - 17.0, top * 0.5, -depth * 0.5)
		cam.look_at(Vector3(-hx, top * 0.5, -depth * 0.5))
		await _shot(rig, "end_%d_across" % i)
		h.queue_free()
		guy.queue_free()
	quit()
