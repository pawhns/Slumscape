extends SceneTree
## Review shots and placement check for the walk-up bathroom set (furn_tub_a, furn_toilet_a, furn_sink_a).
##   --what=rooms (default): builds row houses of each front width and a few depths with their interiors
##     (the way the street streams them in), then for every bathroom checks by ray that each piece's back
##     is on a wall and that the floor in front of it is clear (toilet 0.5 m, sink and tub 0.4 m), counts
##     which pieces each bathroom got, and shoots some bathrooms from above and from eye height.
##   --what=pieces: the three scenes through their LODs and materials on a tiled floor against a wall,
##     the orange 1.8 m stand-in (L-023), print post on, the game's 75 degree FOV for eye shots: the set
##     day and night, each piece at 1 m, a 3.5 m doorway shot at 1.65 m eye (L-036), joints at arm's
##     length (L-035: claw feet, tub faucet, seat hinges and the raised lid, sink taps), side and top,
##     10 m and 20 m, a forced-LOD sheet, and a set in each of the flats' enamel tints. Prints each scene's mesh AABB against its colliders (R3).
##   --only=<text>: shoot the bathrooms whose key holds this text instead of the first eight.
##   godot -s res://tools/bath_study.gd -- --what=pieces --out=/abs/dir/

const PIECES: Array[String] = ["tub", "toilet", "sink"]
const SCENES: Dictionary = {"tub": "res://scenes/furniture/furn_tub_a.tscn",
	"toilet": "res://scenes/furniture/furn_toilet_a.tscn", "sink": "res://scenes/furniture/furn_sink_a.tscn"}
const BACK: Dictionary = {"tub": 0.38, "toilet": 0.351, "sink": 0.21}    # pivot to back face
const REACH: Dictionary = {"tub": 0.38, "toilet": 0.356, "sink": 0.21}  # pivot to front face
const NEED: Dictionary = {"tub": 0.4, "toilet": 0.5, "sink": 0.4}        # clear floor in front
var _what: String = "rooms"
var _only: String = ""   # --only=<text>: shoot only bathrooms whose key holds it
var _out: String = "res://../docs/screens/furniture/bath/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--what="):
			_what = a.substr(7)
		elif a.begins_with("--only="):
			_only = a.substr(7)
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
	var baths: Dictionary = {}
	for n: Node in world.find_children("*", "Node3D", true, false):
		var parts: PackedStringArray = String(n.name).split("__")
		if parts.size() == 3 and parts[2] in PIECES:
			baths.get_or_add(parts[0] + "__" + parts[1], []).append(n)
	var keys: Array = baths.keys()
	keys.sort()
	var bad: int = 0
	var sets: Dictionary = {}
	var shot: int = 0
	for k: String in keys:
		var ps: Array = baths[k]
		var names: Array = ps.map(func(n: Node3D) -> String: return String(n.name).split("__")[2])
		names.sort()
		sets[",".join(names)] = sets.get(",".join(names), 0) + 1
		var line: String = "%-40s" % k
		for n: Node3D in ps:
			var kind: String = String(n.name).split("__")[2]
			var ex: Array[RID] = []
			for b: Node in n.find_children("*", "StaticBody3D", true, false):
				ex.append((b as StaticBody3D).get_rid())
			var fw: Vector3 = n.global_basis.z
			var mid: Vector3 = n.global_position + Vector3.UP * 0.3
			var q := PhysicsRayQueryParameters3D.create(mid, mid - fw * 1.2)
			q.exclude = ex
			var hb: Dictionary = space.intersect_ray(q)
			var gap: float = (mid.distance_to(hb.position) - float(BACK[kind])) if not hb.is_empty() else INF
			var start: Vector3 = mid + fw * (float(REACH[kind]) + 0.01)
			var qf := PhysicsRayQueryParameters3D.create(start, start + fw * 1.5)
			qf.exclude = ex
			var hf: Dictionary = space.intersect_ray(qf)
			var clear: float = start.distance_to(hf.position) if not hf.is_empty() else 1.5
			var ok: bool = gap >= -0.005 and gap <= 0.07 and clear >= float(NEED[kind])
			if not ok:
				bad += 1
			line += "  %s back %.3f front %.2f%s" % [kind, gap, clear, "" if ok else " BAD"]
		print(line)
		if shot < 8 and (ps.size() >= 2 if _only.is_empty() else k.contains(_only)):
			var c: Vector3 = Vector3.ZERO
			for n: Node3D in ps:
				c += n.global_position
			c /= ps.size()
			cam.fov = 100.0
			cam.global_position = c + Vector3.UP * 2.6
			cam.look_at(c + Vector3(0, 0, -0.01), Vector3.FORWARD)
			await create_timer(0.4).timeout
			root.get_texture().get_image().save_png(_out + "bath_%02d_above.png" % shot)
			# eye height from across the room, where the bath's door is, looking back at the pieces: from
			# the tub's front when it has one (the door wall faces it), else from the toilet's
			var lead: Node3D = ps[0]
			for n: Node3D in ps:
				if String(n.name).ends_with("__tub"):
					lead = n
			var fw: Vector3 = lead.global_basis.z
			var eye: Vector3 = lead.global_position + fw * 1.25 + Vector3.UP * 1.6
			cam.fov = 90.0
			cam.global_position = eye
			cam.look_at(lead.global_position + Vector3.UP * 0.35 - fw * 0.1, Vector3.UP)
			await create_timer(0.4).timeout
			root.get_texture().get_image().save_png(_out + "bath_%02d_eye.png" % shot)
			shot += 1
	print("SETS ", sets)
	print("bathrooms %d, pieces off a wall or blocked in front: %d -> %s" % [keys.size(), bad, "PASS" if bad == 0 else "FAIL"])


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


func _pieces() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.62, 0.62, 0.6))     # hex tile floor, grey
	var wall := _box(world, Vector3(6, 2.7, 0.12), Vector3(0.6, 1.35, -0.06), Color(0.66, 0.74, 0.7))   # back wall
	var side := _box(world, Vector3(0.12, 2.7, 2.6), Vector3(-0.84, 1.35, 1.24), Color(0.66, 0.74, 0.7))  # tub end wall
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(2.75, 0.9, 1.0), Color(1.0, 0.45, 0.1))
	# a walk-up bathroom as FixtureRun lays it: tub in the corner, toilet beside it, sink beyond, backs on the wall
	var tub: Node3D = (load(SCENES.tub) as PackedScene).instantiate()
	tub.position = Vector3(0.0, 0, 0.38 + 0.005)
	world.add_child(tub)
	var toilet: Node3D = (load(SCENES.toilet) as PackedScene).instantiate()
	toilet.position = Vector3(1.56 + 0.005 + 0.36, 0, 0.35 + 0.005)
	world.add_child(toilet)
	var sink: Node3D = (load(SCENES.sink) as PackedScene).instantiate()
	sink.position = Vector3(toilet.position.x + 0.36 + 0.3 + 0.1, 0, 0.21 + 0.005)
	world.add_child(sink)
	for p: Node3D in [tub, toilet, sink]:
		_check(p)
	var cam := Camera3D.new()
	cam.far = 200.0
	cam.near = 0.02
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	var both: Array = ["day", "night"]
	var mid := Vector3(1.0, 0.5, 0.4)
	await _shot(rig, cam, "set_three_quarter", Vector3(3.3, 1.75, 3.4), mid, 55.0, both)
	await _shot(rig, cam, "set_doorway_3m5", Vector3(1.6, 1.65, 3.9), Vector3(1.1, 0.55, 0.3), 75.0, both)
	stand.visible = false
	await _shot(rig, cam, "tub_closeup_1m", Vector3(0.25, 1.25, 1.2), Vector3(-0.35, 0.45, 0.38), 75.0, ["day"])
	await _shot(rig, cam, "toilet_closeup_1m", toilet.position + Vector3(0.55, 1.05, 0.95), toilet.position + Vector3(0, 0.5, 0.05), 75.0, ["day"])
	await _shot(rig, cam, "sink_closeup_1m", sink.position + Vector3(0.45, 1.25, 0.85), sink.position + Vector3(0, 0.82, 0.0), 75.0, ["day"])
	# joints at arm's length
	await _shot(rig, cam, "joint_claw_foot", tub.position + Vector3(0.95, 0.28, 0.75), tub.position + Vector3(0.58, 0.08, 0.27), 45.0, ["day"])
	await _shot(rig, cam, "joint_tub_faucet", tub.position + Vector3(-0.15, 0.95, 0.45), tub.position + Vector3(-0.63, 0.53, 0.0), 50.0, ["day"])
	await _shot(rig, cam, "joint_lid_hinges", toilet.position + Vector3(0.5, 0.75, 0.35), toilet.position + Vector3(0.0, 0.48, -0.15), 50.0, ["day"])
	await _shot(rig, cam, "joint_sink_taps", sink.position + Vector3(0.3, 1.15, 0.45), sink.position + Vector3(0.0, 0.88, 0.08), 50.0, ["day"])
	wall.visible = false
	side.visible = false
	await _shot(rig, cam, "set_back", Vector3(1.3, 1.5, -3.2), Vector3(1.0, 0.45, 0.3), 55.0, ["day"])
	await _shot(rig, cam, "set_top", Vector3(1.0, 4.2, 0.45), Vector3(1.0, 0.0, 0.4), 50.0, ["day"])
	await _shot(rig, cam, "set_side", Vector3(-3.2, 0.7, 0.5), Vector3(0.5, 0.45, 0.4), 40.0, ["day"])
	wall.visible = true
	side.visible = true
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(2.0, 1.6, 10.0), mid, 75.0, ["day"])
	await _shot(rig, cam, "dist_20m", Vector3(3.0, 1.6, 20.0), mid, 75.0, ["day"])
	# LOD sheet: each piece three times, LOD0, LOD1, LOD2 left to right, forced on
	for p: Node3D in [tub, toilet, sink]:
		p.visible = false
	stand.visible = false
	var row: int = 0
	for key: String in PIECES:
		for i in 3:
			var l: Node3D = (load(SCENES[key]) as PackedScene).instantiate()
			l.position = Vector3(-1.2 + i * 1.9, 0, 0.4 + row * 1.2)
			world.add_child(l)
			var k: int = 0
			for mi: MeshInstance3D in _meshes(l, []):
				mi.visible = k == i
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				k += 1
		row += 1
	await _shot(rig, cam, "lods", Vector3(0.7, 3.4, 5.4), Vector3(0.7, 0.2, 1.4), 55.0, ["day"])
	# the flats' enamel (HouseInteriorTuning.china_colors, distinct ones): a set in each, back to the wall
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.visible = false
	side.visible = false
	var tints: Array[Color] = []
	for c: Color in HouseInteriorTuning.new().china_colors:
		if not tints.has(c):
			tints.append(c)
	for i in tints.size():
		var x0: float = -1.0 + i * 1.1
		var at: Dictionary = {"tub": Vector3(x0 - 0.2, 0, 1.4 + 0.38), "toilet": Vector3(x0 - 0.3, 0, 0.355), "sink": Vector3(x0 + 0.35, 0, 0.215)}
		for key: String in PIECES:
			var pc: FurniturePiece = (load(SCENES[key]) as PackedScene).instantiate()
			pc.position = at[key]
			if key == "tub":
				pc.rotation.y = -PI * 0.5   # taps to the wall
				pc.position = Vector3(x0, 0, 1.75)
			world.add_child(pc)
			pc.set_tint(tints[i])
	await _shot(rig, cam, "tints", Vector3(0.1, 2.2, 4.4), Vector3(0.1, 0.4, 0.9), 55.0, ["day"])
