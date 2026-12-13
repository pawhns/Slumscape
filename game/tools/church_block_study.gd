extends SceneTree
## St. Brendan's in the built city (data/world/landmarks.json): from above (orthographic, its
## block and the next), from across its street by day and night, from the corner, and down the
## gaps either side; then every collider within reach of its lot, with overlaps and gaps to the
## church. Needs a world build first.
##   godot -s res://tools/church_block_study.gd -- --out=<dir>
## Loads only the chunks round the lot. Untyped on purpose: SceneTree scripts compile before\n## autoloads exist.

var _out: String = "/tmp/church_block/"
var _yard: bool = false   # --yard: shoot inside the churchyard too


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a == "--yard":
			_yard = true
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(_out)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/landmarks.json"))
	var e = null
	for x in data.entries:
		if x.kind == "st_brendans":
			e = x
	var at := Vector3(e.pos[0], 0.0, e.pos[2])
	var fwd := Vector3(sin(e.yaw), 0, cos(e.yaw))
	var rt := Vector3(fwd.z, 0, -fwd.x)
	var world := Node3D.new()
	root.add_child(world)
	var rig = LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	for c in idx.chunks:   # the chunks within reach of the lot, as the streamer would load them
		var bx: Dictionary = c.bounds
		var dx: float = max(max(bx.x0 - at.x, at.x - bx.x1), 0.0)
		var dz: float = max(max(bx.z0 - at.z, at.z - bx.z1), 0.0)
		if Vector2(dx, dz).length() < 75.0:
			world.add_child((load(c.scene) as PackedScene).instantiate())
	var cl = CityLandmarks.new()
	world.add_child(cl)   # builds every landmark from landmarks.json, the church among them
	var cam := Camera3D.new()
	cam.current = true
	cam.far = 2000.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var man := MeshInstance3D.new()   # the 1.8 m stand-in at the foot of the steps
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 1.8, 0.24)
	man.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.95, 0.45, 0.1)
	man.material_override = mm
	world.add_child(man)
	man.global_position = at + fwd * 10.6 + rt * 1.2 + Vector3(0, 1.05, 0)
	await _frames(4)
	_report(at, fwd, rt)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 140.0
	cam.global_position = at + Vector3(0, 120.0, 0)
	cam.look_at(at, -fwd)
	rig._env.fog_enabled = false   # a plan, not a view: no fog
	await _frames(4)
	_shot("top_day.png")
	rig.apply(load("res://data/tuning/light_day.tres"))
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 60.0
	var views: Array = [["street", fwd * 24.0 + rt * 3.0, Vector3(0, 9, 0)], ["corner", fwd * 20.0 + rt * 18.0, Vector3(0, 8, 0)],
		["gap_right", rt * 13.5 + fwd * 14.0, rt * 13.0 - fwd * 10.0 + Vector3(0, 2, 0)],
		["gap_left", -rt * 13.5 + fwd * 14.0, -rt * 13.0 - fwd * 10.0 + Vector3(0, 2, 0)]]
	if _yard:   # inside the yard: down the right path, and from the back by the calvary
		views = [views[0], views[1], ["path", rt * 6.7 + fwd * 9.0, rt * 7.5 - fwd * 12.0 + Vector3(0, 1.0, 0)],
			["yard_back", -rt * 4.0 - fwd * 26.0, fwd * 2.0 + Vector3(0, 6, 0)],
			["yard_above", rt * 22.0 - fwd * 38.0 + Vector3(0, 16.0, 0), -fwd * 12.0],
			["side_street", rt * 25.0 - fwd * 13.0, rt * 14.0 - fwd * 22.0 + Vector3(0, 1.2, 0)],
			["old_track", rt * 14.3 + fwd * 7.0, rt * 14.3 - fwd * 12.0 + Vector3(0, 0.9, 0)],
			["old_stones", rt * 14.6 - fwd * 13.5, rt * 12.6 - fwd * 5.0 + Vector3(0, 0.8, 0)],
			["side_gate", rt * 6.4 + fwd * 13.0, rt * 7.6 - fwd * 4.0 + Vector3(0, 1.2, 0)],
			["alley", -rt * 11.9 + fwd * 14.5, -rt * 11.7 + Vector3(0, 0.6, 0)],
			["portal", fwd * 13.5, fwd * 8.0 + Vector3(0, 5.0, 0)],
			["memorial", -rt * 6.2 + fwd * 5.6, -rt * 3.0 + fwd * 5.4 + Vector3(0, 1.5, 0)]]
	for v in views:
		cam.global_position = at + v[1] + Vector3(0, 1.65, 0)
		cam.look_at(at + v[2])
		await _frames(4)
		_shot("%s_day.png" % v[0])
		if v[0] == "street":
			rig.apply(load("res://data/tuning/light_night.tres"))
			RenderingServer.global_shader_parameter_set("practical_glow", 1.0)
			await _frames(4)
			_shot("street_night.png")
			rig.apply(load("res://data/tuning/light_day.tres"))
			RenderingServer.global_shader_parameter_set("practical_glow", 0.0)
	quit()


## Every box collider within 35 m of the lot centre, in the church's own axes (x along the
## street, z toward it), so overlaps and the gaps beside it read off directly.
func _report(at: Vector3, fwd: Vector3, rt: Vector3) -> void:
	var lines: Array = []
	for cs in _all(root, []):
		if not (cs is CollisionShape3D) or not (cs.shape is BoxShape3D):
			continue
		var p: Vector3 = cs.global_position - at
		if Vector2(p.x, p.z).length() > 35.0:
			continue
		var owner_name: String = str(cs.get_parent().get_parent().name) + "/" + str(cs.get_parent().name)
		var half: Vector3 = cs.shape.size * 0.5
		var b: Basis = cs.global_transform.basis
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var c: Vector3 = p + b * Vector3(half.x * sx, 0, half.z * sz)
				var q := Vector2(c.dot(rt), c.dot(fwd))
				lo = Vector2(min(lo.x, q.x), min(lo.y, q.y))
				hi = Vector2(max(hi.x, q.x), max(hi.y, q.y))
		lines.append("%s  x %.2f..%.2f  z %.2f..%.2f  top %.1f" % [owner_name, lo.x, hi.x, lo.y, hi.y, cs.global_position.y + half.y])
	lines.sort()
	var f := FileAccess.open(_out + "colliders.txt", FileAccess.WRITE)
	for l in lines:
		f.store_line(l)
	print("colliders near the church: ", lines.size())


func _all(n: Node, acc: Array) -> Array:
	acc.append(n)
	for c in n.get_children():
		_all(c, acc)
	return acc


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(file: String) -> void:
	print("shot ", file)
	root.get_viewport().get_texture().get_image().save_png(_out + file)
