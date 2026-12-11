extends SceneTree
## Audit: a top-down shot of EVERY junction, sharp corner, dead end and alley mouth in the built
## chunks, as numbered 4x4 sheets, plus a JSON of positions. Windowed:
##   godot -s res://tools/_corner_audit.gd [-- --only=12,40]   (--only: low shots of those numbers)

const OUT: String = "C:/Users/pawhn/AppData/Local/Temp/claude/s/179942500797/scratchpad/audit/"
const SIZE_M: float = 26.0
const TILE: int = 320


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var only: Array = []
	var size_m: float = SIZE_M
	var stride: int = 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			size_m = float(a.substr(7))
		if a.begins_with("--stride="):
			stride = int(a.substr(9))
		if a.begins_with("--only="):
			for t in a.substr(7).split(","):
				only.append(int(t))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_field.json"))
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	var cs: float = float(idx.get("chunk_size_m", 60.0))
	var org := Vector2(float(idx.world_offset.x), float(idx.world_offset.z))
	var built: Dictionary = {}
	for c: Dictionary in idx.chunks:
		built[Vector2i(int(c.ix), int(c.iz))] = true
	var nodes: Array = [] ## [pos, dirs, alley, half]
	for l: Array in meta.lines:
		_add(nodes, Vector2(l[0], l[1]), Vector2(l[2], l[3]), false, float(l[4]))
	for al: Array in meta.get("alleys", []):
		_add(nodes, Vector2(al[0][0], al[0][1]), Vector2(al[1][0], al[1][1]), true, 2.0)
	var picks: Array = []
	for n: Array in nodes:
		var key := Vector2i(floori((n[0].x - org.x) / cs), floori((n[0].y - org.y) / cs))
		if not built.has(key):
			continue
		var dirs: Array = n[1]
		var kind: String = ""
		if dirs.size() >= 3:
			kind = "junction"
		elif dirs.size() == 1:
			kind = "dead_end"
		elif n[2]:
			kind = "alley_mouth"
		elif absf((dirs[0] as Vector2).dot(dirs[1])) <= 0.9:
			kind = "corner"
		if kind != "":
			picks.append([n[0], dirs, kind, n[3]])
	picks.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y or (a[0].y == b[0].y and a[0].x < b[0].x))
	var listing: Array = []
	for i in picks.size():
		listing.append({"i": i, "kind": picks[i][2], "x": picks[i][0].x, "z": picks[i][0].y})
	var f := FileAccess.open(OUT + "nodes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(listing, "\t"))
	f.close()

	DisplayServer.window_set_size(Vector2i(TILE * 2, TILE * 2) if only.is_empty() else Vector2i(960, 540))
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	for c in city.find_children("*", "Node", true, false):
		if c.get_script() and ((c.get_script() as Script).resource_path.ends_with("district_card.gd")):
			(c as CanvasItem).hide()
		if is_instance_valid(c) and c.get_script() and (c.get_script() as Script).resource_path.get_file() in ["day_night.gd", "rain.gd"]: # fixed light, dry streets
			c.free()
	(city.get("rig") as Node).call("apply", load("res://data/tuning/light_day.tres"))
	for we in city.find_children("*", "WorldEnvironment", true, false):
		(we as WorldEnvironment).environment.fog_enabled = false
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	var streamer = city.get("streamer")
	var marker := Node3D.new()
	root.add_child(marker)
	streamer.target = marker
	if only.is_empty():
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = size_m
		var at: String = ""
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--at="):
				at = a.substr(5)
		if at != "": # --at=x:z;x:z  aerial shots at those points instead of the nodes
			picks = []
			for t: String in at.split(";"):
				var xz: PackedStringArray = t.split(":")
				picks.append([Vector2(float(xz[0]), float(xz[1])), [], "at", false])
		if stride > 1:
			var thin: Array = []
			for k in range(0, picks.size(), stride):
				thin.append(picks[k])
			picks = thin
		var sheet: Image
		for i in picks.size():
			var p: Vector2 = picks[i][0]
			await _stream(streamer, marker, Vector3(p.x, 40.0, p.y))
			cam.global_position = Vector3(p.x, 40.0, p.y)
			cam.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
			await create_timer(0.25).timeout
			var img: Image = root.get_texture().get_image()
			img.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			if i % 16 == 0:
				sheet = Image.create(TILE * 4, TILE * 4, false, Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, TILE, TILE), Vector2i((i % 4) * TILE, ((i % 16) / 4) * TILE))
			if i % 16 == 15 or i == picks.size() - 1:
				sheet.save_png(OUT + "sheet_%02d.png" % (i / 16))
		print("nodes: ", picks.size())
	else:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		for i: int in only:
			var p: Vector2 = picks[i][0]
			var dirs: Array = picks[i][1]
			var half: float = picks[i][3]
			# One shot per quadrant, standing on the sidewalk back along one leg, looking at the corner.
			for q in dirs.size():
				var d: Vector2 = dirs[q]
				var side := Vector2(-d.y, d.x)
				var stand: Vector2 = p + d * (half + 7.0) + side * (half + 1.5)
				var look: Vector2 = p + d * (half * 0.5) + side * (half + 1.0)
				var eye := Vector3(stand.x, 1.7, stand.y)
				await _stream(streamer, marker, eye)
				cam.global_position = eye
				cam.look_at(Vector3(look.x, 0.0, look.y))
				await create_timer(0.3).timeout
				root.get_texture().get_image().save_png(OUT + "low_%03d_%d.png" % [i, q])
	quit()


func _add(nodes: Array, a: Vector2, b: Vector2, alley: bool, half: float) -> void:
	if a.distance_to(b) < 0.01:
		return
	var d: Vector2 = (b - a).normalized()
	for pair: Array in [[a, -d], [b, d]]:
		var hit: bool = false
		for n: Array in nodes:
			if (n[0] as Vector2).distance_to(pair[0]) < 1.0:
				(n[1] as Array).append(pair[1])
				n[2] = n[2] or alley
				hit = true
				break
		if not hit:
			nodes.append([pair[0], [pair[1]], alley, half])


func _stream(streamer, marker: Node3D, at: Vector3) -> void:
	marker.global_position = at
	for frame in 240:
		streamer.update_now()
		var here: Vector2i = streamer.key_at(at)
		var ok: bool = true
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if not streamer.is_loaded(here + Vector2i(dx, dz)):
					ok = false
		if ok:
			return
		await create_timer(1.0 / 60.0).timeout
