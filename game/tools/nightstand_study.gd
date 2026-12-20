extends SceneTree
## Review shots and placement checks for the nightstands (furn_nightstand_a, furn_nightstand_b).
##   --what=rooms (default): builds row houses of each front width and a few depths with their interiors
##     (as the street streams them in), then for every bedroom: the bed, how many nightstands stand beside
##     it and on which side, each one's colliders shrunk 1 cm tested against everything else in the house
##     (a hit is a clip), whether its back is on the bed's head wall and it faces the bed's way, whether a
##     walk line between the room's doorways survives (0.3 m player cylinder, flood fill), every door leaf
##     swung open against it, the count per flat, and the type and wood picked by neighbouring floors.
##     Shoots a few bedrooms from eye height.
##   --what=pieces: both types through their LODs and materials beside the bed in a room corner, the
##     orange 1.8 m stand-in (L-023), print post on, 75 degree FOV for eye shots: day and night, 1 m
##     close-ups, the joints at arm's length, a 3.5 m doorway shot at 1.65 m eye, side, back and top, 10 m
##     and 20 m, a forced-LOD sheet and the wood tints. Prints each scene's mesh AABB against its
##     colliders (R3).
##   godot -s res://tools/nightstand_study.gd -- --what=pieces --out=/abs/dir/

const SCENES: Array[String] = ["res://scenes/furniture/furn_nightstand_a.tscn",
	"res://scenes/furniture/furn_nightstand_b.tscn"]
const BED: String = "res://scenes/furniture/furn_bed_a.tscn"
var _what: String = "rooms"
var _out: String = "res://../docs/screens/furniture/nightstand/"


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


func _plan_of(unit: Node3D, plan: Dictionary, n: Node3D) -> Vector2:
	var fr: Array = plan.frame
	var f := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
	var rel: Vector3 = n.global_position - unit.global_transform * f.origin
	return Vector2(rel.dot(f.u_dir), rel.dot(f.d_dir))


func _plan_dir(unit: Node3D, plan: Dictionary, v: Vector3) -> Vector2:
	var fr: Array = plan.frame
	var f := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
	var lv: Vector3 = unit.global_transform.basis.inverse() * v
	return Vector2(lv.dot(f.u_dir), lv.dot(f.d_dir)).normalized()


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
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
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
	var tune := HouseInteriorTuning.new()
	var bedrooms: int = 0
	var with_bed: int = 0
	var counts: Dictionary = {}   # nightstands per bedroom with a bed -> rooms
	var types: Dictionary = {}
	var clips: int = 0
	var blocked: int = 0
	var off_wall: int = 0
	var before: int = 0
	var placed: Array[Node3D] = []
	var shots: Array = []
	var none: Array[String] = []
	var picks_by_house: Dictionary = {}
	var flats: Dictionary = {}   # "<unit>/<flat>" -> [beds, nightstands]
	for unit: Node in world.find_children("*_f*", "Node3D", true, false):
		if not unit.has_meta("plan") or not (unit.get_meta("plan") as Dictionary).has("frame"):
			continue
		var plan: Dictionary = unit.get_meta("plan")
		var rooms_node: Node = unit.get_node_or_null("rooms")
		var house_key: String = String(unit.name).rsplit("_f", true, 1)[0]
		var uid := StringName(unit.name)
		var vpick: int = WalkupKit.household_pick(uid, "nightstand", SCENES.size())
		var wood: Color = WalkupKit.household_nightstand(uid, tune)
		(picks_by_house.get_or_add(house_key, []) as Array).append("%s/%s" % ["ab"[vpick], wood.to_html(false)])
		for room: Dictionary in plan.rooms:
			var key: String = room.key
			var fk: String = "%s/%s" % [unit.name, room.get("flat", "")]
			var fl: Array = flats.get_or_add(fk, [0, 0])
			if room.get("template", &"") != &"bedroom":
				continue
			bedrooms += 1
			var r: Rect2 = room.rect
			var bed: Node3D = null
			if rooms_node != null:
				bed = rooms_node.get_node_or_null(NodePath("%s__%s__bed" % [unit.name, key]))
			var line: String = "%-24s %-10s %.2f x %.2f" % [unit.name, key, r.size.x, r.size.y]
			if bed == null:
				print(line + "  no bed")
				continue
			with_bed += 1
			fl[0] += 1
			var mine: Array[Node3D] = []
			for suffix: String in ["nightstand", "nightstand_2"]:
				var n: Node3D = rooms_node.get_node_or_null(NodePath("%s__%s__%s" % [unit.name, key, suffix]))
				if n != null:
					mine.append(n)
			counts[mine.size()] = int(counts.get(mine.size(), 0)) + 1
			fl[1] += mine.size()
			var bed_front: Vector2 = _plan_dir(unit, plan, bed.global_transform.basis.z)
			var bp: Vector2 = _plan_of(unit, plan, bed)
			line += "  bed facing %s" % [bed_front]
			if mine.is_empty():
				none.append("%s/%s %.2fx%.2f" % [unit.name, key, r.size.x, r.size.y])
				line += "  NO NIGHTSTAND"
			var bad: bool = false
			for n: Node3D in mine:
				placed.append(n)
				var tn: String = String(n.scene_file_path.get_file().get_basename()).right(1)
				types[tn] = int(types.get(tn, 0)) + 1
				var np: Vector2 = _plan_of(unit, plan, n)
				var nf: Vector2 = _plan_dir(unit, plan, n.global_transform.basis.z)
				line += "  [%s side %d at (%.2f, %.2f)" % [tn, int(n.get_meta("side", 0)), np.x, np.y]
				# back on the bed's head wall: its centre as far behind the bed's centre along the bed's
				# front as the bed's own half length minus its half depth
				if nf.distance_to(bed_front) > 0.01:
					off_wall += 1
					bad = true
					line += " FACES %s" % [nf]
				var hit: Array[String] = _clips(space, n)
				if not hit.is_empty():
					clips += 1
					bad = true
					line += " CLIP -> %s" % ", ".join(hit)
				line += "]"
			var ign: Array[RID] = []
			for n: Node3D in mine:
				ign.append_array(_rids(n))
			if not mine.is_empty() and not _walk(space, unit, plan, r):
				if not _walk(space, unit, plan, r, ign):
					before += 1
					line += "  WALK BLOCKED WITHOUT THEM TOO"
				else:
					blocked += 1
					bad = true
					line += "  WALK BLOCKED BY THEM"
			if not mine.is_empty() and shots.size() < 4 and shots.filter(func(s: Array) -> bool: return s[3] == mine.size()).size() < 2:
				shots.append([unit, plan, r, bed, mine[0], mine.size(), bp, bed_front])
			print(line + ("  BAD" if bad else ""))
	# every door leaf swung open: no nightstand may stand in its sweep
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
	print("nightstands checked against open doors %d, in a swing %d" % [placed.size(), in_swing])
	print("bedrooms %d, with a bed %d; nightstands per bed %s; types %s" % [bedrooms, with_bed, counts, types])
	print("beds without one: %s" % [none])
	var by_flat: Dictionary = {}
	var bare: Array = []
	for fkey: String in flats:
		var fl2: Array = flats[fkey]
		if int(fl2[0]) == 0:
			continue
		by_flat[fl2[1]] = int(by_flat.get(fl2[1], 0)) + 1
		if int(fl2[1]) == 0:
			bare.append(fkey)
	print("flats with a bed %d, nightstands per flat %s, flats with a bed and none %s" % [by_flat.values().reduce(func(a: int, b: int) -> int: return a + b, 0), by_flat, bare])
	var same: int = 0
	var pairs: int = 0
	for hk: String in picks_by_house:
		var picks: Array = picks_by_house[hk]
		print("type/wood by floor %s: %s" % [hk, picks])
		for i in range(1, picks.size()):
			pairs += 1
			if picks[i] == picks[i - 1]:
				same += 1
	print("neighbouring floors with the same type and wood: %d of %d" % [same, pairs])
	print("rooms with no walk line before the nightstands went in: %d (not counted against them)" % before)
	var fails: int = clips + blocked + in_swing + off_wall + bare.size()
	print("clipping %d, blocking a walk line %d, in a door swing %d, facing wrong %d, bare flats %d -> %s" % [clips, blocked,
		in_swing, off_wall, bare.size(), "PASS" if fails == 0 else "FAIL"])
	for d: Node in world.find_children("*", "Door", true, false):
		(d.get_parent() as Node3D).rotation.y = 0.0
	var k: int = 0
	for s: Array in shots:   # from near the wall facing the bed's head, at 1.6 m, looking at the bedside
		var unit: Node3D = s[0]
		var plan: Dictionary = s[1]
		var r: Rect2 = s[2]
		var ns: Node3D = s[4]
		var bp: Vector2 = s[6]
		var bf: Vector2 = s[7]
		var fr: Array = plan.frame
		var f := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
		var np: Vector2 = _plan_of(unit, plan, ns)
		var c: Vector2 = r.get_center()
		var cp := Vector2(c.x, c.y)
		if absf(bf.y) > 0.5:
			cp.y = (r.position.y + 0.4) if bf.y < 0.0 else (r.end.y - 0.4)
			cp.x = clampf(bp.x - signf(np.x - bp.x) * 0.6, r.position.x + 0.4, r.end.x - 0.4)
		else:
			cp.x = (r.position.x + 0.4) if bf.x < 0.0 else (r.end.x - 0.4)
			cp.y = clampf(bp.y - signf(np.y - bp.y) * 0.6, r.position.y + 0.4, r.end.y - 0.4)
		cam.fov = 75.0
		cam.global_position = unit.global_transform * f.p(cp.x, float(plan.y) + 1.6, cp.y)
		cam.look_at(ns.global_position + Vector3.UP * 0.4, Vector3.UP)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "room_%02d_%d.png" % [k, s[5]])
		var near: Array[String] = []
		for o: Node in unit.find_children("*", "Node3D", true, false):
			var o3: Node3D = o as Node3D
			if o3 != ns and not o3 is MeshInstance3D and not o3 is CollisionShape3D and o3.global_position.distance_to(ns.global_position) < 0.9:
				near.append(String(o3.name))
		print("shot %d: %s %s, within 0.9 m: %s" % [k, unit.name, r, near])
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


func _inst(i: int, pos: Vector3, parent: Node3D, yaw: float = 0.0) -> FurniturePiece:
	var n: FurniturePiece = (load(SCENES[i]) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n




func _pieces() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	var tune := HouseInteriorTuning.new()
	_box(world, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.55, 0.42, 0.3))       # floorboards
	var wall := _box(world, Vector3(5.0, 2.7, 0.12), Vector3(0, 1.35, -0.06), Color(0.8, 0.76, 0.66))
	var bed: Node3D = (load(BED) as PackedScene).instantiate()
	bed.position = Vector3(0, 0, 0.99)
	world.add_child(bed)
	if bed.has_method("set_tint"):
		bed.call("set_tint", tune.fabric_colors[0])
	var gap: float = 0.04
	var sizes: Array[Vector3] = [Vector3(0.476, 0.647, 0.371), Vector3(0.51, 0.64, 0.434)]
	var xa: float = -(0.74 + gap + sizes[0].x * 0.5)
	var xb: float = 0.74 + gap + sizes[1].x * 0.5
	var a: FurniturePiece = _inst(0, Vector3(xa, 0, sizes[0].z * 0.5), world)
	var b: FurniturePiece = _inst(1, Vector3(xb, 0, sizes[1].z * 0.5), world)
	a.set_tint(tune.nightstand_colors[0])
	b.set_tint(tune.nightstand_colors[3])
	_check(a)
	_check(b)
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(1.75, 0.9, 1.1), Color(1.0, 0.45, 0.1))
	var cam := Camera3D.new()
	cam.far = 200.0
	cam.near = 0.02
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.4, 1.8)
	lamp.light_color = tune.lamp_color
	lamp.light_energy = tune.lamp_energy
	lamp.omni_range = tune.lamp_range_m
	world.add_child(lamp)
	await create_timer(1.0).timeout
	await _shot(rig, cam, "bedside_three_quarter", Vector3(1.9, 1.6, 2.9), Vector3(0.0, 0.45, 0.4), 60.0, ["day", "night"])
	await _shot(rig, cam, "doorway_3m5", Vector3(0.6, 1.65, 3.6), Vector3(0.0, 0.4, 0.3), 75.0, ["day"])
	stand.visible = false
	await _shot(rig, cam, "a_closeup_1m", Vector3(xa + 0.35, 1.05, 0.95), Vector3(xa, 0.45, 0.15), 75.0, ["day"])
	await _shot(rig, cam, "b_closeup_1m", Vector3(xb - 0.3, 1.05, 0.98), Vector3(xb, 0.45, 0.18), 75.0, ["day"])
	await _shot(rig, cam, "a_cubby", Vector3(xa - 0.1, 0.42, 0.85), Vector3(xa, 0.3, 0.1), 60.0, ["day"])
	await _shot(rig, cam, "a_joint_legs", Vector3(xa - 0.32, 0.16, 0.6), Vector3(xa, 0.12, 0.15), 45.0, ["day"])
	await _shot(rig, cam, "b_joint_drawers", Vector3(xb + 0.42, 0.42, 0.55), Vector3(xb, 0.35, 0.2), 45.0, ["day"])
	await _shot(rig, cam, "top", Vector3(0.0, 2.0, 0.55), Vector3(0.0, 0.6, 0.25), 70.0, ["day"])
	wall.visible = false
	bed.visible = false
	await _shot(rig, cam, "side", Vector3(xb + 1.4, 0.55, sizes[1].z * 0.5), Vector3(xb, 0.33, sizes[1].z * 0.5), 45.0, ["day"])
	await _shot(rig, cam, "back", Vector3(0.0, 0.9, -1.8), Vector3(0.0, 0.35, 0.2), 60.0, ["day"])
	wall.visible = true
	bed.visible = true
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(0.5, 1.6, 10.2), Vector3(0.0, 0.4, 0.2), 75.0, ["day"])
	# LOD sheet: each type three times, LOD0, LOD1, LOD2 left to right, forced on
	for n: Node3D in [a, b, bed, stand]:
		n.visible = false
	wall.visible = false
	for i in 2:
		for j in 3:
			var l: FurniturePiece = _inst(i, Vector3(-0.8 + j * 0.8, 0, 0.3 + i * 0.8), world)
			l.set_tint(tune.nightstand_colors[0])
			var m: int = 0
			for mi: MeshInstance3D in _meshes(l, []):
				mi.visible = m == j
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				m += 1
	await _shot(rig, cam, "lods", Vector3(0.0, 1.9, 3.2), Vector3(0.0, 0.3, 0.7), 50.0, ["day"])
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.queue_free()
	await process_frame
	wall.visible = true
	# the households' woods: both types in each
	var k: int = 0
	for c: Color in tune.nightstand_colors:
		var t: FurniturePiece = _inst(k % 2, Vector3(-2.1 + k * 0.6, 0, 0.25), world)
		t.set_tint(c)
		k += 1
	await _shot(rig, cam, "tints", Vector3(-0.3, 1.5, 2.6), Vector3(-0.3, 0.35, 0.3), 60.0, ["day"])
