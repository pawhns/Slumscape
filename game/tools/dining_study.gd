extends SceneTree
## Review shots and placement checks for the armchair (furn_armchair_a) and the kitchen dinette
## (furn_table_a, furn_chair_a).
##   --what=rooms (default): builds row houses of each front width and a few depths with their interiors
##     (the way the street streams them in), then for every kitchen and living room: each table, chair
##     and armchair collider is tested against everything else in the house, shrunk 1 cm (any hit is a
##     clip: a wall, a fixture, another piece), and a walk line is checked in the colliders (a 0.3 m
##     player cylinder on a 0.1 m grid, flood-filled between the room's doorways). Counts which kitchens
##     got a table and how many chairs, which living rooms got an armchair, and shoots some from above
##     and from eye height.
##   --what=pieces: the three scenes through their LODs and materials in a kitchen corner and a living
##     corner, the orange 1.8 m stand-in (L-023), print post on, the game's 75 degree FOV for eye shots:
##     day and night, each piece at 1 m, a 3.5 m doorway shot at 1.65 m eye (L-036), joints at arm's
##     length (L-035), side, back and top, 10 m and 20 m, a forced-LOD sheet, and the flats' dinette and
##     fabric tints. Prints each scene's mesh AABB against its colliders (R3).
##   godot -s res://tools/dining_study.gd -- --what=pieces --out=/abs/dir/

const SCENES: Dictionary = {"table": "res://scenes/furniture/furn_table_a.tscn",
	"chair": "res://scenes/furniture/furn_chair_a.tscn", "armchair": "res://scenes/furniture/furn_armchair_a.tscn",
	"sofa": "res://scenes/furniture/furn_sofa_a.tscn"}
var _what: String = "rooms"
var _out: String = "res://../docs/screens/furniture/dining/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--what="):
			_what = a.substr(7)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	if _what == "pieces":
		await _pieces()
	else:
		await _rooms()
	quit()


# ------------------------------------------------------------------ rooms
func _rids(n: Node) -> Array[RID]:
	var out: Array[RID] = []
	for b: Node in n.find_children("*", "CollisionObject3D", true, false):
		out.append((b as CollisionObject3D).get_rid())
	if n is CollisionObject3D:
		out.append((n as CollisionObject3D).get_rid())
	return out


## Names of what a piece's colliders, each shrunk 1 cm a side, overlap (empty: no clip).
func _clips(space: PhysicsDirectSpaceState3D, piece: Node3D) -> Array[String]:
	var ex: Array[RID] = _rids(piece)
	var hits: Array[String] = []
	for cs: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
		var box := BoxShape3D.new()
		box.size = (cs.shape as BoxShape3D).size - Vector3.ONE * 0.02
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = cs.global_transform
		q.exclude = ex
		for h: Dictionary in space.intersect_shape(q, 8):
			var o: Node = h.collider as Node
			hits.append("%s/%s" % [o.get_parent().name, o.name])
	return hits


## Whether a 0.3 m player cylinder can walk between the room's doorways, in the colliders.
func _walk(space: PhysicsDirectSpaceState3D, unit: Node3D, plan: Dictionary, r: Rect2, ignore: Array[RID] = []) -> bool:
	var fr: Array = plan.frame
	var f := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
	var y: float = plan.y
	var clear: Array[Rect2] = []
	for c: Rect2 in plan.clear:
		clear.append(c)
	var doors: Array[Vector2] = DiningSet.doors_of(r, clear)
	if doors.size() < 2:
		return true
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.3
	cyl.height = 1.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cyl
	q.exclude = ignore
	var step: float = 0.1
	var nx: int = int(r.size.x / step)
	var ny: int = int(r.size.y / step)
	var free: Dictionary = {}
	for j in ny:
		for i in nx:
			var u: float = r.position.x + (i + 0.5) * step
			var d: float = r.position.y + (j + 0.5) * step
			q.transform = Transform3D(Basis(), unit.global_transform * f.p(u, y + 0.08 + cyl.height * 0.5, d))
			if space.intersect_shape(q, 1).is_empty():
				free[Vector2i(i, j)] = true
	var seeds: Array[Vector2i] = []
	for dp: Vector2 in doors:
		var best := Vector2i(-1, -1)
		var bd: float = INF
		for c: Vector2i in free:
			var p := Vector2(r.position.x + (c.x + 0.5) * step, r.position.y + (c.y + 0.5) * step)
			if p.distance_to(dp) < bd:
				bd = p.distance_to(dp)
				best = c
		if bd > 0.75:
			return false
		seeds.append(best)
	var seen: Dictionary = {seeds[0]: true}
	var todo: Array[Vector2i] = [seeds[0]]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if free.has(c + o) and not seen.has(c + o):
				seen[c + o] = true
				todo.append(c + o)
	return seeds.all(func(s: Vector2i) -> bool: return seen.has(s))


func _rooms() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.02
	world.add_child(cam)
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
	var x: float = 0.0
	for width: float in [7.0, 8.5, 10.0]:
		for depth: float in [9.5, 11.0, 13.0]:
			for bid: String in ["b_%s_%s_a" % [width, depth], "b_%s_%s_b" % [width, depth]]:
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
	var kitchens: int = 0
	var with_table: int = 0
	var chairs_hist: Dictionary = {}
	var livings: int = 0
	var with_arm: int = 0
	var clips: int = 0
	var blocked: int = 0
	var before: int = 0
	var kitchen_sizes: Array[String] = []
	var shots: Array = []
	var living_shots: Array = []
	var blocked_shots: Array[Vector3] = []
	var tints: Dictionary = {}
	for unit: Node in world.find_children("*_f*", "Node3D", true, false):
		if not unit.has_meta("plan") or not (unit.get_meta("plan") as Dictionary).has("frame"):
			continue
		var plan: Dictionary = unit.get_meta("plan")
		var rooms_node: Node = unit.get_node_or_null("rooms")
		for room: Dictionary in plan.rooms:
			var key: String = room.key
			if not (key.ends_with("kitchen") or key == "living"):
				continue
			var r: Rect2 = room.rect
			var mine: Array[Node3D] = []
			if rooms_node != null:
				for n: Node in rooms_node.get_children():
					var parts: PackedStringArray = String(n.name).split("__")
					if parts.size() == 3 and parts[1] == key and (parts[2] == "table" or parts[2].begins_with("chair_") or parts[2] == "armchair"):
						mine.append(n)
			var line: String = "%-24s %-14s %.2f x %.2f" % [unit.name, key, r.size.x, r.size.y]
			var bad: bool = false
			for n: Node3D in mine:
				var hit: Array[String] = _clips(space, n)
				if not hit.is_empty():
					clips += 1
					bad = true
					line += "  CLIP %s -> %s" % [String(n.name).split("__")[2], ", ".join(hit)]
			var walk_ok: bool = _walk(space, unit, plan, r)
			if not walk_ok:
				var ig: Array[RID] = []
				for n: Node3D in mine:
					ig.append_array(_rids(n))
				if mine.is_empty() or not _walk(space, unit, plan, r, ig):
					before += 1   # blocked by what was there already (the kitchen run), not by these pieces
					line += "  WALK BLOCKED WITHOUT THESE PIECES TOO"
				else:
					blocked += 1
					bad = true
					line += "  WALK BLOCKED BY THESE PIECES"
				if blocked_shots.size() < 4:
					var fr: Array = plan.frame
					var ff := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
					blocked_shots.append((unit as Node3D).global_transform * ff.p(r.get_center().x, plan.y, r.get_center().y))
			if key.ends_with("kitchen"):
				kitchens += 1
				var nch: int = mine.filter(func(n: Node3D) -> bool: return String(n.name).contains("__chair_")).size()
				var has_t: bool = mine.any(func(n: Node3D) -> bool: return String(n.name).ends_with("__table"))
				if has_t:
					with_table += 1
					chairs_hist[nch] = chairs_hist.get(nch, 0) + 1
					tints[WalkupKit.household_dinette(StringName(unit.name), HouseInteriorTuning.new()).to_html()] = true
				else:
					kitchen_sizes.append("%.2fx%.2f" % [r.size.x, r.size.y])
				line += "  table %s chairs %d" % ["yes" if has_t else "no", nch]
				if has_t and shots.size() < 8 and shots.filter(func(x: Array) -> bool: return x[5] == nch).size() < 2:   # two of each chair count
					var fr: Array = plan.frame
					var ff := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
					shots.append([unit, key, mine, (unit as Node3D).global_transform * ff.p(r.get_center().x, plan.y, r.get_center().y), r.size, nch])
			else:
				livings += 1
				var has_a: bool = not mine.is_empty()
				if has_a:
					with_arm += 1
					if living_shots.size() < 3:
						var fr: Array = plan.frame
						var ff := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
						living_shots.append([mine[0], (unit as Node3D).global_transform * ff.p(r.get_center().x, plan.y, r.get_center().y), r.size])
				line += "  armchair %s" % ("yes" if has_a else "no")
			print(line + ("  BAD" if bad else ""))
	# every door leaf swung open: no table, chair or armchair may stand in its sweep
	var placed: Array[Node3D] = []
	for n: Node in world.find_children("*__*", "Node3D", true, false):
		var parts: PackedStringArray = String(n.name).split("__")
		if parts.size() == 3 and (parts[2] == "table" or parts[2].begins_with("chair_") or parts[2] == "armchair"):
			placed.append(n)
	for d: Node in world.find_children("*", "Door", true, false):
		var hinge: Node3D = d.get_parent()
		hinge.rotation.y = deg_to_rad((d as Door).open_angle_deg)
	await physics_frame
	await physics_frame
	var in_swing: int = 0
	for n: Node3D in placed:
		var hit: Array[String] = _clips(space, n).filter(func(h: String) -> bool: return h.contains("door_"))
		if not hit.is_empty():
			in_swing += 1
			print("IN A DOOR'S SWING: %s -> %s" % [n.name, ", ".join(hit)])
	print("pieces checked against open doors %d, in a swing %d" % [placed.size(), in_swing])
	clips += in_swing
	print("KITCHENS %d, with a table %d, chairs %s; kitchens without one: %s" % [kitchens, with_table, chairs_hist, kitchen_sizes])
	print("dinette tints seen: %d" % tints.size())
	print("LIVING ROOMS %d, with an armchair %d" % [livings, with_arm])
	print("rooms with no walk line before these pieces went in: %d (not counted against them)" % before)
	print("clipping pieces %d, rooms these pieces block %d -> %s" % [clips, blocked, "PASS" if clips == 0 and blocked == 0 else "FAIL"])
	var b: int = 0
	for c: Vector3 in blocked_shots:
		cam.fov = 100.0
		cam.global_position = c + Vector3.UP * 2.5
		cam.look_at(c + Vector3(0, 0, -0.01), Vector3.FORWARD)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "blocked_%02d_above.png" % b)
		b += 1
	var li: int = 0
	for ls: Array in living_shots:   # the armchair from the room's far side, at 1.6 m
		var arm: Node3D = ls[0]
		var rc: Vector3 = ls[1]
		var away: Vector3 = rc - arm.global_position
		away.y = 0.0
		var reach: float = minf(1.2, minf((ls[2] as Vector2).x, (ls[2] as Vector2).y) * 0.5 - 0.3)
		cam.fov = 90.0
		cam.global_position = rc + away.normalized() * reach + Vector3.UP * 1.6
		cam.look_at(arm.global_position + Vector3.UP * 0.4, Vector3.UP)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "living_%02d_eye.png" % li)
		li += 1
	# a few kitchens from above and from eye height
	var k: int = 0
	for s: Array in shots:
		var ps: Array = s[2]
		var c := Vector3.ZERO
		for n: Node3D in ps:
			c += n.global_position
		c /= ps.size()
		cam.fov = 100.0
		cam.global_position = c + Vector3.UP * 2.5
		cam.look_at(c + Vector3(0, 0, -0.01), Vector3.FORWARD)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "kitchen_%02d_above.png" % k)
		var tbl: Node3D = ps.filter(func(n: Node3D) -> bool: return String(n.name).ends_with("__table"))[0]
		# from the far side of the room's middle, looking back at the table, at 1.6 m
		var rc: Vector3 = s[3]
		var away: Vector3 = rc - tbl.global_position
		away.y = 0.0
		var reach: float = minf(0.9, minf((s[4] as Vector2).x, (s[4] as Vector2).y) * 0.5 - 0.3)
		var eye: Vector3 = rc + (away.normalized() * reach if away.length() > 0.05 else Vector3.ZERO) + Vector3.UP * 1.6
		cam.fov = 90.0
		cam.global_position = eye
		cam.look_at(tbl.global_position + Vector3.UP * 0.4, Vector3.UP)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "kitchen_%02d_eye.png" % k)
		k += 1


# ------------------------------------------------------------------ pieces
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _meshes(n: Node, acc: Array) -> Array:
	if n is MeshInstance3D:
		acc.append(n)
	for c in n.get_children():
		_meshes(c, acc)
	return acc


func _check(piece: Node3D) -> void:
	var mesh_box := AABB()
	for mi: MeshInstance3D in _meshes(piece, []):
		if mi.visibility_range_begin == 0.0:
			mesh_box = mi.global_transform * mi.get_aabb()
		for s in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.get_surface_override_material(s) as BaseMaterial3D
			print("  ", mi.name, " surface ", s, " ", mi.mesh.surface_get_name(s), ": ", m.resource_name,
				" tex ", m.albedo_texture != null, " vcol ", m.vertex_color_use_as_albedo, " range ",
				mi.visibility_range_begin, "-", mi.visibility_range_end)
	var col := AABB()
	var first := true
	for cs: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
		var a: AABB = cs.global_transform * AABB(-(cs.shape as BoxShape3D).size * 0.5, (cs.shape as BoxShape3D).size)
		col = a if first else col.merge(a)
		first = false
	var worst: float = 0.0
	for i in 3:
		worst = maxf(worst, maxf(absf(mesh_box.position[i] - col.position[i]), absf(mesh_box.end[i] - col.end[i])))
	print("%s mesh %s colliders %s: R3 worst %.4f m %s" % [piece.name, mesh_box, col, worst, "ok" if worst <= 0.02 else "OVER"])


func _shot(rig: LightRig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float, presets: Array) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at, Vector3.UP if absf(pos.x - at.x) + absf(pos.z - at.z) > 0.01 else Vector3.FORWARD)
	for p in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % p))
		await create_timer(0.5).timeout
		var path: String = _out + "%s_%s.png" % [name, p]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _inst(key: String, pos: Vector3, yaw: float = 0.0, parent: Node3D = null) -> Node3D:
	var n: Node3D = (load(SCENES[key]) as PackedScene).instantiate()
	if n is RigidBody3D:
		(n as RigidBody3D).freeze = true   # the study holds them where they are put
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _pieces() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.6, 0.58, 0.54))       # linoleum, grey-tan
	var wall := _box(world, Vector3(7, 2.7, 0.12), Vector3(1.0, 1.35, -0.06), Color(0.8, 0.76, 0.66))   # back wall
	var side := _box(world, Vector3(0.12, 2.7, 3.0), Vector3(-1.06, 1.35, 1.44), Color(0.8, 0.76, 0.66))  # kitchen end wall
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(3.6, 0.9, 1.4), Color(1.0, 0.45, 0.1))
	# a small kitchen's table pushed against the wall on its long side, three chairs, one pulled out
	var tz: float = 0.381 + 0.05
	var table := _inst("table", Vector3(0.0, 0, tz), 0.0, world)
	var c_off: float = 0.381 + 0.479 - 0.263 - 0.1   # table half depth, chair front edge tucked 0.1
	var ch_front := _inst("chair", Vector3(0.05, 0, tz + c_off + 0.06), PI + deg_to_rad(5.0), world)
	var ch_left := _inst("chair", Vector3(-0.457 - 0.479 + 0.263 + 0.1, 0, tz), PI * 0.5, world)
	var ch_right := _inst("chair", Vector3(0.457 + 0.479 - 0.263 - 0.1 + 0.05, 0, tz + 0.02), -PI * 0.5 + deg_to_rad(-6.0), world)
	# the living corner: sofa against the back wall, the armchair angled to it
	var sofa := _inst("sofa", Vector3(3.0, 0, 0.45), 0.0, world)
	var arm := _inst("armchair", Vector3(1.75, 0, 1.15), deg_to_rad(55.0), world)
	for p: Node3D in [table, ch_front, arm]:
		_check(p)
	for key: String in ["table", "chair", "armchair"]:
		var t: FurniturePiece = (load(SCENES[key]) as PackedScene).instantiate()
		print(key, " tint_surface ", t.tint_surface, " root ", t.get_class())
		t.free()
	var tune := HouseInteriorTuning.new()
	for n: FurniturePiece in [table, ch_front, ch_left, ch_right]:
		n.set_tint(tune.dinette_colors[0])
	sofa.set_tint(tune.fabric_colors[0])
	arm.set_tint(tune.fabric_colors[1])
	var cam := Camera3D.new()
	cam.far = 200.0
	cam.near = 0.02
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	var both: Array = ["day", "night"]
	await _shot(rig, cam, "set_three_quarter", Vector3(2.6, 1.9, 3.9), Vector3(1.2, 0.45, 0.7), 60.0, both)
	await _shot(rig, cam, "dinette_doorway_3m5", Vector3(0.6, 1.65, 3.9), Vector3(0.0, 0.5, 0.5), 75.0, both)
	await _shot(rig, cam, "armchair_doorway_3m5", Vector3(1.4, 1.65, 4.6), Vector3(2.0, 0.45, 0.9), 75.0, ["day"])
	stand.visible = false
	await _shot(rig, cam, "table_closeup_1m", Vector3(0.55, 1.35, 1.25), Vector3(0.0, 0.72, 0.35), 75.0, ["day"])
	await _shot(rig, cam, "chair_closeup_1m", ch_front.position + Vector3(0.7, 0.95, 0.75), ch_front.position + Vector3(0, 0.5, 0), 75.0, ["day"])
	await _shot(rig, cam, "armchair_closeup_1m", arm.position + Vector3(0.2, 1.2, 1.05), arm.position + Vector3(0, 0.45, 0), 75.0, ["day"])
	# joints at arm's length
	await _shot(rig, cam, "joint_band_corner", Vector3(0.75, 0.9, 0.95), Vector3(0.457, 0.74, 0.431 + 0.33), 40.0, ["day"])
	await _shot(rig, cam, "joint_table_leg_foot", Vector3(0.9, 0.25, 1.4), Vector3(0.37, 0.05, 0.75), 45.0, ["day"])
	ch_right.visible = false
	await _shot(rig, cam, "joint_chair_rail_post", ch_front.position + Vector3(0.75, 0.55, 0.35), ch_front.position + Vector3(0.2, 0.42, -0.18), 45.0, ["day"])
	await _shot(rig, cam, "joint_pad_on_post", ch_front.position + Vector3(0.55, 1.0, 0.65), ch_front.position + Vector3(0.21, 0.7, -0.21), 40.0, ["day"])
	ch_right.visible = true
	await _shot(rig, cam, "joint_armchair_leg", arm.position + Vector3(0.95, 0.35, 0.2), arm.position + Vector3(0.0, 0.1, 0.0), 45.0, ["day"])
	wall.visible = false
	side.visible = false
	await _shot(rig, cam, "set_back", Vector3(1.0, 1.4, -3.2), Vector3(1.0, 0.45, 0.6), 60.0, ["day"])
	await _shot(rig, cam, "set_top", Vector3(1.2, 4.6, 0.9), Vector3(1.2, 0.0, 0.85), 55.0, ["day"])
	await _shot(rig, cam, "set_side", Vector3(-3.2, 0.7, 0.8), Vector3(0.5, 0.45, 0.6), 40.0, ["day"])
	wall.visible = true
	side.visible = true
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(1.5, 1.6, 10.5), Vector3(1.2, 0.45, 0.7), 75.0, ["day"])
	await _shot(rig, cam, "dist_20m", Vector3(2.0, 1.6, 20.5), Vector3(1.2, 0.45, 0.7), 75.0, ["day"])
	# LOD sheet: each piece three times, LOD0, LOD1, LOD2 left to right, forced on
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.visible = false
	stand.visible = false
	var row: int = 0
	for key: String in ["table", "chair", "armchair"]:
		for i in 3:
			var l: Node3D = _inst(key, Vector3(-0.6 + i * 1.3, 0, 0.6 + row * 1.15), 0.0, world)
			var j: int = 0
			for mi: MeshInstance3D in _meshes(l, []):
				mi.visible = j == i
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				j += 1
		row += 1
	await _shot(rig, cam, "lods", Vector3(0.7, 3.6, 5.6), Vector3(0.7, 0.2, 1.6), 55.0, ["day"])
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.queue_free()
	await process_frame
	# the flats' tints: a table and chair in each dinette colour, then the armchair in each fabric
	side.visible = false
	var i: int = 0
	for c: Color in tune.dinette_colors:
		var tb: FurniturePiece = _inst("table", Vector3(-1.8 + i * 1.15, 0, 0.45), 0.0, world)
		var cc: FurniturePiece = _inst("chair", Vector3(-1.8 + i * 1.15, 0, 0.45 + 0.6), PI, world)
		tb.set_tint(c)
		cc.set_tint(c)
		i += 1
	await _shot(rig, cam, "tints_dinette", Vector3(1.1, 2.4, 4.6), Vector3(1.1, 0.4, 0.8), 60.0, ["day"])
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.queue_free()
	await process_frame
	i = 0
	for c: Color in tune.fabric_colors:
		var a: FurniturePiece = _inst("armchair", Vector3(-1.9 + i * 0.98, 0, 0.5), 0.0, world)
		a.set_tint(c)
		i += 1
	await _shot(rig, cam, "tints_armchair", Vector3(1.0, 2.0, 4.4), Vector3(1.0, 0.4, 0.6), 60.0, ["day"])
