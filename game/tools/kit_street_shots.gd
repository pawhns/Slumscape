extends SceneTree
## Street shots of placed kit houses (build_world.gd kit_houses): loads the built chunks around a
## few Mercer Flats houses on their own (no city, no player), with the light rig, and shoots each
## house from across its street at eye height (day and night) and from above.
##   godot -s res://tools/kit_street_shots.gd -- --out=<dir> --count=3
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

var _out: String = "res://../docs/screens/buildings/placed/"
var _count: int = 3


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--count="):
			_count = int(a.substr(8))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	var path: String = ProjectSettings.globalize_path(_out).trim_suffix("/") + "/" + name + ".png"
	root.get_viewport().get_texture().get_image().save_png(path)
	print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var world := Node3D.new()
	root.add_child(world)
	var rig = LightRig.new()
	rig.preset = load("res://data/tuning/light_day.tres")
	world.add_child(rig)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true
	cam.add_child(load("res://scenes/render/print_post.tscn").instantiate())
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	var chunk_of: Dictionary = {}
	for c in idx.chunks:
		chunk_of[str(int(c.ix)) + "," + str(int(c.iz))] = c.scene
	var picks: Array = []
	for id in idx.buildings:
		var b = idx.buildings[id]
		if b.get("district", "") == "MERCER FLATS" and not b.has("place") and float(b.footprint.width_m) >= 11.0 \
				and float(b.footprint.length_m) >= 20.0:
			picks.append(id)
	picks.sort()
	var shots: int = 0
	for id in picks:
		if shots >= _count:
			break
		var b = idx.buildings[id]
		var ix: int = int(b.chunk[0])
		var iz: int = int(b.chunk[1])
		var loaded: Array = []
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var key: String = str(ix + dx) + "," + str(iz + dz)
				if chunk_of.has(key):
					var c: Node3D = load(chunk_of[key]).instantiate()
					world.add_child(c)
					loaded.append(c)
		await _frames(5)
		var house = null
		for n in get_nodes_in_group("rowhouse"):
			if String(n.name).begins_with(id + "_"):
				house = n
				break
		if house != null:
			var xf: Transform3D = house.global_transform
			rig.apply(load("res://data/tuning/light_day.tres"))
			cam.global_position = xf * Vector3(6.0, 1.65, 15.0)
			cam.look_at(xf * Vector3(-2.0, 5.0, 0.0))
			await _frames(8)
			_shot("placed_%s_street_day" % id)
			rig.apply(load("res://data/tuning/light_night.tres"))
			await _frames(8)
			_shot("placed_%s_street_night" % id)
			rig.apply(load("res://data/tuning/light_day.tres"))
			cam.global_position = xf * Vector3(-25.0, 28.0, 40.0)
			cam.look_at(xf * Vector3(0.0, 4.0, -5.0))
			await _frames(8)
			_shot("placed_%s_above_day" % id)
			cam.global_position = xf * Vector3(10.0, 1.65, 90.0)
			cam.look_at(xf * Vector3(0.0, 5.0, 0.0))
			await _frames(8)
			_shot("placed_%s_far_day" % id)
			shots += 1
		for c in loaded:
			c.free()
	quit()
