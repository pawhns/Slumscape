extends SceneTree
## Phase 3A comparison rig: frames the concept panels' shots on a Mercer Flats street and writes a
## sheet with each concept panel (docs/bible/img/final_look.jpg) beside the game's frame.
## Every Look lock task is judged on this sheet. Windowed only:
##   godot -s res://tools/look_compare.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const CONCEPT: String = "res://../docs/bible/img/final_look.jpg"
const OUT: String = "C:/slumscape/docs/screens/look/"
const PANEL := Vector2i(800, 450)
## The street: two points on its centre line (world m), and its curb offset from the centre.
const STREET_A := Vector2(2092.0, 1008.0)
const STREET_B := Vector2(2139.0, 1031.0)
const CURB_M: float = 8.0
const SIDE: float = 1.0 ## which side of the street the sidewalk shots stand on
## name, concept panel's top-left in final_look.jpg, light preset, [across m, along m, eye y, yaw deg, pitch deg]
const SHOTS: Array = [
	["day_street", Vector2i(0, 0), "day", [-3.0, 0.0, 1.7, 0.0, -2.0]],
	["night_street", Vector2i(0, 900), "night", [-3.0, 0.0, 1.7, 0.0, -2.0]],
	["day_close", Vector2i(800, 1350), "day", [11.5, 0.0, 1.75, -12.0, -4.0]],
	["night_close", Vector2i(0, 1350), "night", [11.5, 0.0, 1.75, -12.0, -4.0]],
	["first_person", Vector2i(800, 450), "day", [9.3, 0.0, 1.7, 25.0, -55.0]],
	["curb_close", Vector2i(800, 450), "day", [6.6, 0.0, 0.7, 18.0, -18.0]], # low on the road, along the curb face
	["drain_close", Vector2i(800, 450), "day", [6.4, 7.6, 1.1, 30.0, -38.0]], # a storm drain inlet, about 9 m along this street piece
	["corner_close", Vector2i(800, 450), "day", [6.5, 40.5, 1.7, 45.0, -50.0]], # the X crossing at STREET_B: corner curbs, gutters and joints
]
## Phase 3B pass 2c: a rowhouse back yard with its fire escape, data/world/route_kit_index.json's
## first placed one. No concept panel exists for this (it's pass-2 whitebox, not the look-locked
## street), so the sheet reuses "day_street"'s panel; judge the game frame (saved on its own too).
const ROUTE_KIT_INDEX: String = "res://data/world/route_kit_index.json"
## Phase 3B pass 2d: one look shot per starter block, from a player-height point on its chase
## loop, looking toward the next waypoint. game/scenes/world/blocks/*.tres.
const BLOCKS_DIR: String = "res://scenes/world/blocks"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(PANEL * 2)
	DirAccess.make_dir_recursive_absolute(OUT)
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	for c in city.find_children("*", "Node", true, false):
		if is_instance_valid(c) and c.get_script() and (c.get_script() as Script).resource_path.get_file() in ["day_night.gd", "rain.gd"]: # fixed light, dry streets
			c.free() # the clock would re-apply its own preset between shots
	await create_timer(2.0).timeout
	var player_cam: Camera3D = (city.get("player") as Node).find_children("*", "Camera3D", true, false)[0]
	city.call("set_flying", true)
	city.set_process_input(false) # the mouse must not turn the camera mid-shot
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	cam.fov = player_cam.fov
	var d: Vector2 = (STREET_B - STREET_A).normalized()
	var n := Vector2(-d.y, d.x) * SIDE
	var concept := Image.load_from_file(ProjectSettings.globalize_path(CONCEPT))
	var sheet := Image.create(PANEL.x * 2, PANEL.y * SHOTS.size(), false, Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		var p: Array = s[3]
		(city.get("rig") as Node).call("apply", load("res://data/tuning/light_%s.tres" % s[2]))
		var at: Vector2 = STREET_A + n * float(p[0]) + d * float(p[1])
		cam.global_position = Vector3(at.x, float(p[2]), at.y)
		var ahead: Vector2 = d.rotated(deg_to_rad(float(p[3])) * SIDE)
		cam.look_at(cam.global_position + Vector3(ahead.x, 0.0, ahead.y))
		cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(p[4])))
		await create_timer(3.0 if i == 0 else 0.5).timeout # first shot waits for chunks to stream in
		var frame: Image = root.get_texture().get_image()
		frame.save_png(OUT + "%s.png" % s[0])
		frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
		frame.convert(Image.FORMAT_RGB8)
		var panel: Image = concept.get_region(Rect2i(s[1], PANEL))
		panel.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(panel, Rect2i(Vector2i.ZERO, PANEL), Vector2i(0, i * PANEL.y))
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x, i * PANEL.y))
	sheet.save_png(OUT + "compare.png")
	print("sheet: ", OUT, "compare.png")
	await _route_kit_shot(cam, city)
	await _block_route_shots(cam, city)
	quit()


## Phase 3B pass 2c proof shot: a rowhouse back yard with its fire escape, data/world's first
## placed one, stood back far enough in the yard to see the landings and the drop ladder over its
## bin. World position, not the street rig's STREET_A/STREET_B frame (no concept panel to match).
func _route_kit_shot(cam: Camera3D, city: Node3D) -> void:
	var idx_path: String = ProjectSettings.globalize_path(ROUTE_KIT_INDEX)
	if not FileAccess.file_exists(idx_path):
		return
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(idx_path))
	var sample: Dictionary = idx.get("sample_fire_escape", {})
	if sample.is_empty():
		return
	(city.get("rig") as Node).call("apply", load("res://data/tuning/light_day.tres"))
	var wall := Vector2(float(sample.wall_x), float(sample.wall_z))
	var normal := Vector2(float(sample.normal_x), float(sample.normal_z))
	var stand: Vector2 = wall + normal * 7.0
	cam.global_position = Vector3(stand.x, 1.7, stand.y)
	cam.look_at(Vector3(wall.x, float(sample.height_m) * 0.5, wall.y))
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png(OUT + "rowhouse_back_fire_escape.png")
	print("route kit shot: ", OUT, "rowhouse_back_fire_escape.png")


## One shot per starter block: stand at a ground "walk" waypoint on its chase loop, player eye
## height, looking toward the next waypoint. No concept panel for this either; judge the frame.
func _block_route_shots(cam: Camera3D, city: Node3D) -> void:
	(city.get("rig") as Node).call("apply", load("res://data/tuning/light_day.tres"))
	var dir := DirAccess.open(BLOCKS_DIR)
	if dir == null:
		return
	var files: Array[String] = []
	for f: String in dir.get_files():
		if f.ends_with(".tres"):
			files.append(f)
	files.sort()
	for f: String in files:
		var block: Resource = load(BLOCKS_DIR + "/" + f)
		var block_name: String = String(block.block_id)
		var loops: Array = (block.routes as Array).filter(func(r: Dictionary) -> bool: return r.kind == "chase_loop")
		if not loops.is_empty():
			var wps: Array = loops[0].waypoints
			var at_i: int = 0
			for i in wps.size():
				if wps[i].how in ["start", "walk"] and absf(wps[i].pos.y) < 0.01:
					at_i = i
					break
			var at: Vector3 = wps[at_i].pos
			var ahead: Vector3 = wps[(at_i + 1) % wps.size()].pos
			cam.global_position = Vector3(at.x, 1.7, at.z)
			cam.look_at(Vector3(ahead.x, 1.7, ahead.z))
			await create_timer(0.5).timeout
			root.get_texture().get_image().save_png(OUT + "%s_chase_loop.png" % block_name)
			print("block route shot: ", OUT, "%s_chase_loop.png" % block_name)
		# One shot from the roof route, standing on its first "roof" waypoint, looking toward
		# wherever the route goes next (the roof walk, or the ladder down).
		var roofs: Array = (block.routes as Array).filter(func(r: Dictionary) -> bool: return r.kind == "roof_route")
		if not roofs.is_empty():
			var rwps: Array = roofs[0].waypoints
			var r_i: int = -1
			for i in rwps.size():
				if rwps[i].how == "roof":
					r_i = i
					break
			if r_i >= 0 and r_i + 1 < rwps.size():
				var rat: Vector3 = rwps[r_i].pos
				var rahead: Vector3 = rwps[r_i + 1].pos
				cam.global_position = Vector3(rat.x, rat.y + 1.7, rat.z)
				cam.look_at(Vector3(rahead.x, rahead.y + 1.7, rahead.z))
				await create_timer(0.5).timeout
				root.get_texture().get_image().save_png(OUT + "%s_roof_route.png" % block_name)
				print("block roof route shot: ", OUT, "%s_roof_route.png" % block_name)
