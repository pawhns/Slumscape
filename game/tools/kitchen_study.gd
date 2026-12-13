extends SceneTree
## Kitchen runs in real row houses: builds houses of each front width and a few depths (with their
## interiors, the way the street streams them in), then for every fitted piece (fridge, counter,
## stove) checks by ray that its back is on a wall and its front opens into the room, and shoots
## each kitchen from above. Prints a table and a PASS/FAIL line.
##   godot -s res://tools/kitchen_study.gd -- --out=<dir>  (needs a renderer for the shots)

var _out: String = "res://../docs/screens/furniture/kitchens/"
const PIECES: Array[String] = ["fridge", "counter", "stove"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var cam := Camera3D.new()
	cam.current = true
	world.add_child(cam)
	var bad: int = 0
	var kitchens: int = 0
	var shapes: Dictionary = {}
	var x: float = 0.0
	# one streamer that holds every house: each streamer sees all houses in the group, so one per
	# house would unload the others
	var fig := Node3D.new()
	world.add_child(fig)
	var streamer := HouseInteriorStreamer.new()
	streamer.tuning = streamer.tuning.duplicate()
	streamer.tuning.max_loaded = 99
	streamer.tuning.load_radius_m = 1000.0
	streamer.tuning.unload_radius_m = 2000.0
	streamer.tuning.builds_per_tick = 99
	streamer.target = fig
	streamer.lamps_follow_clock = false
	world.add_child(streamer)
	for width: float in [7.0, 8.5, 10.0]:
		for depth: float in [9.5, 11.0, 13.0]:
			for bid: String in ["k_%s_%s_a" % [width, depth], "k_%s_%s_b" % [width, depth]]:
				var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "width": width, "depth_m": depth,
					"building_id": bid, "side_right": "exposed"})
				h.position.x = x
				x += 14.0
				world.add_child(h)
	fig.position = Vector3(x * 0.5, 0, 40)
	streamer.update_now()
	streamer.process_mode = Node.PROCESS_MODE_DISABLED
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	# group the pieces by flat (unit id prefix before the room key)
	var units: Dictionary = {}
	for n: Node in world.find_children("*", "Node3D", true, false):
		var parts: PackedStringArray = String(n.name).split("__")
		if parts.size() == 3 and parts[2] in PIECES:
			units.get_or_add(parts[0] + "__" + parts[1], []).append(n)
	var keys: Array = units.keys()
	keys.sort()
	var shot: int = 0
	for k: String in keys:
		kitchens += 1
		var ps: Array = units[k]
		var names: Array = ps.map(func(n: Node3D) -> String: return String(n.name).split("__")[2])
		var fronts: Array = []
		var line: String = "%-44s" % k
		for n: Node3D in ps:
			var kind: String = String(n.name).split("__")[2]
			var fw: Vector3 = n.global_basis.z
			fronts.append(fw.snapped(Vector3.ONE * 0.01))
			var back: float = {"fridge": 0.36, "counter": 0.31, "stove": 0.33}[kind]
			var reach: float = {"fridge": 0.411, "counter": 0.329, "stove": 0.391}[kind]
			var mid: Vector3 = n.global_position + Vector3.UP * 0.5
			var hb: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid - fw * 1.0))
			var gap: float = (mid.distance_to(hb.position) - back) if not hb.is_empty() else INF
			var start: Vector3 = mid + fw * (reach + 0.02)
			var hf: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + fw * 0.7))
			var clear: float = start.distance_to(hf.position) if not hf.is_empty() else 0.7
			var ok: bool = gap >= -0.005 and gap <= 0.07 and clear >= 0.69
			if not ok:
				bad += 1
			line += "  %s back %.3f front %.2f%s" % [kind, gap, clear, "" if ok else " BAD"]
		var shape: String = ",".join(names)
		if ps.size() == 3:
			shape = "straight" if fronts[0] == fronts[1] and fronts[1] == fronts[2] else "L"
		shapes[shape] = shapes.get(shape, 0) + 1
		print(line, "  [", shape, "]")
		if shot < 12 or k.ends_with("f0__kitchen") or k.contains("front"):   # from above, inside the room
			var c: Vector3 = Vector3.ZERO
			var fsum: Vector3 = Vector3.ZERO
			for n: Node3D in ps:
				c += n.global_position
				fsum += n.global_basis.z
			c /= ps.size()
			c += fsum.normalized() * 0.6
			cam.fov = 95.0
			cam.global_position = c + Vector3.UP * 2.75
			cam.look_at(c + fsum.normalized() * -0.2, fsum.normalized() if fsum.length() > 0.1 else Vector3.FORWARD)
			await create_timer(0.4).timeout
			root.get_texture().get_image().save_png(_out + "kitchen_%02d_%s.png" % [shot, k.replace("__", "_")])
			shot += 1
	print("SHAPES ", shapes)
	print("kitchens %d, pieces off a wall or facing one: %d -> %s" % [kitchens, bad, "PASS" if bad == 0 else "FAIL"])
	quit()
