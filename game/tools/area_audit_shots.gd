extends SceneTree
## Oblique close-ups of launch-area audit finds (tools/area_audit.gd): for each --at=x,z,label the
## chunks within 70 m are loaded, a camera looks down at the spot from 18 m up and 22 m off, then
## the chunks are freed. Untyped on purpose: SceneTree scripts compile before autoloads exist.
##   godot -s res://tools/area_audit_shots.gd -- --out=<dir> --at=2198,1080,overlap --at=...

var _out: String = "/tmp/area_shots/"
var _spots: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--at="):
			var p: PackedStringArray = a.substr(5).split(",")
			_spots.append([Vector3(float(p[0]), 0.0, float(p[1])), p[2], float(p[3]) if p.size() > 3 else 18.0])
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
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var cl = CityLandmarks.new()
	world.add_child(cl)
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	for s in _spots:
		var at: Vector3 = s[0]
		var loaded: Array = []
		for c in idx.chunks:
			var bx: Dictionary = c.bounds
			var dx: float = max(max(bx.x0 - at.x, at.x - bx.x1), 0.0)
			var dz: float = max(max(bx.z0 - at.z, at.z - bx.z1), 0.0)
			if Vector2(dx, dz).length() < 70.0:
				var ch: Node3D = (load(c.scene) as PackedScene).instantiate()
				world.add_child(ch)
				loaded.append(ch)
		var h: float = s[2]
		cam.global_position = at + Vector3(-h * 0.7, h, h * 0.9)
		cam.look_at(at)
		await _frames(4)
		root.get_viewport().get_texture().get_image().save_png(_out + "%s.png" % s[1])
		print("shot ", s[1])
		for ch in loaded:
			ch.queue_free()
		await _frames(2)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
