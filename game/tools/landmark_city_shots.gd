extends SceneTree
## Landmarks and billboards in the built city (data/world/landmarks.json): from the motel, the
## player's start, looking toward each landmark by day and night, then two billboards from the
## street. Needs a world build first.
##   godot -s res://tools/landmark_city_shots.gd -- --out=<dir>
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

var _out: String = "/tmp/landmark_city/"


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
	change_scene_to_file("res://scenes/world/city.tscn")
	await _frames(240)
	var city = current_scene
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/landmarks.json"))
	var spawn: Vector3 = city.player.global_position
	city.set_flying(true)
	var cam = city.fly_cam
	cam.fov = 60.0
	for n in city.get_children():   # hold the light: the day-night clock would undo rig.apply()
		var cls: String = n.get_script().get_global_name() if n.get_script() else ""
		if cls == "DayNight" or cls == "Rain":
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var seen := {}
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for e in data.entries:
		if only == "billboards" or e.kind == "billboard" or seen.has(e.kind):
			continue
		seen[e.kind] = true
		var at := Vector3(e.pos[0], 0, e.pos[2])
		var d: Vector3 = (at - spawn) * Vector3(1, 0, 1)
		cam.global_position = spawn + Vector3(0, 24.0, 0)   # over the roofs round the motel
		cam.look_at(at + Vector3(0, 24.0, 0))
		await _frames(60)
		print(e.kind, " at ", int(d.length()), " m")
		_shot("from_motel_%s_day.png" % e.kind)
		city.rig.apply(load("res://data/tuning/light_night.tres"))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0)
		await _frames(30)
		_shot("from_motel_%s_night.png" % e.kind)
		city.rig.apply(load("res://data/tuning/light_day.tres"))
	# billboards: the first rooftop and the first pole board, from the road in front of them
	var done := {}
	for e in data.entries:
		if e.kind != "billboard" or done.has(e.spec.kind):
			continue
		done[e.spec.kind] = true
		var at := Vector3(e.pos[0], e.pos[1], e.pos[2])
		var fwd := Vector3(sin(e.yaw), 0, cos(e.yaw))
		var side := Vector3(fwd.z, 0, -fwd.x)
		var back: float = 13.0 if e.spec.kind == "roof" else 30.0   # roofs face the road; poles look along it
		var eye: float = 1.65 if e.spec.kind == "roof" else 9.0   # a pole stands among yards: look from a roof's height
		cam.global_position = Vector3(at.x, 0, at.z) + fwd * back + Vector3(0, eye, 0)
		var top: float = float(e.spec.get("height_m", 0.0)) + 2.0 if e.spec.kind == "pole" else 4.0
		cam.look_at(at + Vector3(0, top, 0))
		await _frames(120)
		_shot("billboard_%s_day.png" % e.spec.kind)
		city.rig.apply(load("res://data/tuning/light_night.tres"))
		await _frames(30)
		_shot("billboard_%s_night.png" % e.spec.kind)
		city.rig.apply(load("res://data/tuning/light_day.tres"))
	# the skyline over the rooftops, from 40 m up over the motel looking west to the mill and Trust
	cam.global_position = spawn + Vector3(0, 40.0, 0)
	cam.look_at(spawn + Vector3(-300.0, 30.0, 60.0))
	await _frames(60)
	_shot("skyline_west_day.png")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(file: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(_out + file)
	print("shot ", file)
