extends SceneTree
## Review shots and placement checks for the walk-up radiator (furn_radiator_a_s08, _s11, _s14).
##   --what=rooms (default): builds row houses of each front width and a few depths with their interiors
##     (as the street streams them in), then for every living room, kitchen and bedroom: the radiator's
##     colliders, shrunk 1 cm, tested against everything else in the house (a hit is a clip), where it
##     went (under a window, an outside wall, an inside wall), which length, whether a walk line between
##     the room's doorways survives it (0.3 m player cylinder, flood fill), every door leaf swung open
##     against it, the entry hall's radiator, and the paint picked by neighbouring floors. Shoots a few
##     rooms from eye height.
##   --what=pieces: the three lengths through their LODs and materials against a wall under a window,
##     the orange 1.8 m stand-in (L-023), print post on, 75 degree FOV for eye shots: day and night,
##     1 m close-ups of both ends, the joints at arm's length, a 3.5 m doorway shot at 1.65 m eye, end,
##     back and top, 10 m and 20 m, a forced-LOD sheet and the paint tints. Prints each scene's mesh AABB
##     against its colliders (R3).
##   godot -s res://tools/radiator_study.gd -- --what=pieces --out=/abs/dir/

const SCENES: Array[String] = ["res://scenes/furniture/furn_radiator_a_s14.tscn",
	"res://scenes/furniture/furn_radiator_a_s11.tscn", "res://scenes/furniture/furn_radiator_a_s08.tscn",
	"res://scenes/furniture/furn_radiator_a_s05.tscn"]
const LENGTHS: Array[float] = [1.034, 0.844, 0.653, 0.463]
var _what: String = "rooms"
var _out: String = "res://../docs/screens/furniture/radiator/"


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


func _length_of(n: Node) -> String:
	return String(n.scene_file_path.get_file().get_basename()).right(3)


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
	var rooms_seen: Dictionary = {}    # room kind -> [rooms, with a radiator]
	var fits: Dictionary = {}
	var lengths: Dictionary = {}
	var clips: int = 0
	var blocked: int = 0
	var before: int = 0
	var placed: Array[Node3D] = []
	var shots: Array = []
	var none: Array[String] = []
	var tints_by_house: Dictionary = {}
	var tune := HouseInteriorTuning.new()
	var near_door: int = 0
	var flats: Dictionary = {}   # "<unit>/<flat>" -> radiators in it
	var seconds: int = 0
	for unit: Node in world.find_children("*_f*", "Node3D", true, false):
		if not unit.has_meta("plan") or not (unit.get_meta("plan") as Dictionary).has("frame"):
			continue
		var plan: Dictionary = unit.get_meta("plan")
		var rooms_node: Node = unit.get_node_or_null("rooms")
		var house_key: String = String(unit.name).rsplit("_f", true, 1)[0]
		var pick: Color = WalkupKit.household_radiator(StringName(unit.name), tune)
		(tints_by_house.get_or_add(house_key, []) as Array).append(pick.to_html(false))
		for room: Dictionary in plan.rooms:
			var key: String = room.key
			var tpl: StringName = room.get("template", &"")
			if not tpl in [&"living_room", &"kitchen", &"bedroom", &"bathroom"]:
				continue
			var r: Rect2 = room.rect
			var fk: String = "%s/%s" % [unit.name, room.get("flat", "")]
			flats[fk] = int(flats.get(fk, 0))
			if r.get_area() < 3.0 and tpl == &"kitchen":
				print("%-24s %-14s %.2f x %.2f  kitchenette, none by design" % [unit.name, key, r.size.x, r.size.y])
				continue
			for suffix: String in ["radiator", "radiator_2"]:
				var mine: Node3D = null
				if rooms_node != null:
					mine = rooms_node.get_node_or_null(NodePath("%s__%s__%s" % [unit.name, key, suffix]))
				if mine == null and (suffix != "radiator" or tpl == &"bathroom"):
					continue   # a second radiator, or one in a bathroom, only counts where there is one
				var stat: Array = rooms_seen.get_or_add(String(tpl), [0, 0])
				if suffix == "radiator":
					stat[0] += 1
				var line: String = "%-24s %-14s %.2f x %.2f" % [unit.name, key, r.size.x, r.size.y]
				if suffix != "radiator":
					line += "  second"
				var bad: bool = false
				if mine == null:
					none.append("%s/%s %.2fx%.2f" % [unit.name, key, r.size.x, r.size.y])
					line += "  no radiator"
				else:
					flats[fk] = int(flats[fk]) + 1
					if suffix == "radiator":
						stat[1] += 1
					else:
						seconds += 1
					placed.append(mine)
					var fit: String = String(mine.get_meta("fit", &"?"))
					fits[fit] = fits.get(fit, 0) + 1
					var ln: String = _length_of(mine)
					lengths[ln] = lengths.get(ln, 0) + 1
					line += "  %s %s" % [ln, fit]
					if fit != "window":
						var fr0: Array = plan.frame
						var f0 := WalkupKit.Frame.new(fr0[0], fr0[1], fr0[2])
						var rel: Vector3 = mine.global_position - (unit as Node3D).global_transform * f0.origin
						var pu: Vector2 = Vector2(rel.dot(f0.u_dir), rel.dot(f0.d_dir))
						var clear0: Array[Rect2] = []
						for c0: Rect2 in plan.clear:
							clear0.append(c0)
						var near: float = INF
						for dp: Vector2 in DiningSet.doors_of(r, clear0):
							near = minf(near, dp.distance_to(pu))
						line += " %.2f m from a door" % near
						if near < 1.0:
							near_door += 1
					var hit: Array[String] = _clips(space, mine)
					if not hit.is_empty():
						clips += 1
						bad = true
						var frc: Array = plan.frame
						var fc := WalkupKit.Frame.new(frc[0], frc[1], frc[2])
						var relc: Vector3 = mine.global_position - (unit as Node3D).global_transform * fc.origin
						line += "  CLIP -> %s at plan (%.2f, %.2f) room %s facing %s" % [", ".join(hit), relc.dot(fc.u_dir), relc.dot(fc.d_dir), r, mine.global_transform.basis.z]
					if not _walk(space, unit, plan, r):
						if not _walk(space, unit, plan, r, _rids(mine)):
							before += 1
							line += "  WALK BLOCKED WITHOUT IT TOO"
						else:
							blocked += 1
							bad = true
							line += "  WALK BLOCKED BY IT"
					# kitchens: the tight ones whose radiator went on a plain wall, the rest under windows
					# living rooms: a second radiator, under the room's other window
					var want: bool = (fit != "window") if tpl == &"kitchen" else (suffix == "radiator_2" if tpl == &"living_room" else fit == "window")
					if want and shots.size() < 6 and shots.filter(func(s: Array) -> bool: return s[2] == tpl).size() < 2:
						var fr: Array = plan.frame
						var ff := WalkupKit.Frame.new(fr[0], fr[1], fr[2])
						shots.append([mine, (unit as Node3D).global_transform * ff.p(r.get_center().x, plan.y, r.get_center().y), tpl, r.size])
				print(line + ("  BAD" if bad else ""))
	var halls: Array[Node] = world.find_children("hall_radiator", "Node3D", true, false)
	var hall_clips: int = 0
	for h: Node in halls:
		var hit: Array[String] = _clips(space, h)
		if not hit.is_empty():
			hall_clips += 1
			print("HALL RADIATOR CLIP %s -> %s" % [h.get_path(), ", ".join(hit)])
	# every door leaf swung open: no radiator may stand in its sweep
	for d: Node in world.find_children("*", "Door", true, false):
		var hinge: Node3D = d.get_parent()
		hinge.rotation.y = deg_to_rad((d as Door).open_angle_deg)
	await physics_frame
	await physics_frame
	var in_swing: int = 0
	for n: Node3D in placed + halls.map(func(h: Node) -> Node3D: return h as Node3D):
		var hit: Array[String] = _clips(space, n).filter(func(h: String) -> bool: return h.contains("door_"))
		if not hit.is_empty():
			in_swing += 1
			print("IN A DOOR'S SWING: %s -> %s" % [n.name, ", ".join(hit)])
	print("radiators checked against open doors %d, in a swing %d" % [placed.size() + halls.size(), in_swing])
	for k: String in rooms_seen:
		print("%-12s rooms %d, with a radiator %d" % [k, rooms_seen[k][0], rooms_seen[k][1]])
	print("where they went: %s; lengths: %s" % [fits, lengths])
	print("rooms without one: %s" % [none])
	print("hall radiators %d, clipping %d" % [halls.size(), hall_clips])
	print("plain-wall radiators centred within 1 m of a doorway: %d" % near_door)
	var cold: Array = flats.keys().filter(func(k: String) -> bool: return int(flats[k]) == 0)
	var by_count: Dictionary = {}
	for fkey: String in flats:
		by_count[flats[fkey]] = int(by_count.get(flats[fkey], 0)) + 1
	print("flats %d, radiators per flat %s, second radiators %d, flats with none %s" % [flats.size(), by_count, seconds, cold])
	var same: int = 0
	for hk: String in tints_by_house:
		var picks: Array = tints_by_house[hk]
		print("paint by floor %s: %s" % [hk, picks])
		for i in range(1, picks.size()):
			if picks[i] == picks[i - 1]:
				same += 1
	print("neighbouring floors with the same paint: %d" % same)
	print("rooms with no walk line before the radiator went in: %d (not counted against it)" % before)
	var fails: int = clips + blocked + in_swing + hall_clips + cold.size()
	print("clipping %d, blocking a walk line %d, in a door swing %d, hall clips %d -> %s" % [clips, blocked, in_swing, hall_clips,
		"PASS" if fails == 0 else "FAIL"])
	var k: int = 0
	for s: Array in shots:   # from the room's far side, at 1.6 m, looking at the radiator under its window
		var rad: Node3D = s[0]
		var rc: Vector3 = s[1]
		var fwd: Vector3 = rad.global_transform.basis.z
		var reach: float = minf(2.2, minf((s[3] as Vector2).x, (s[3] as Vector2).y) - 0.6)
		cam.fov = 75.0
		cam.global_position = rad.global_position + fwd * reach + Vector3.UP * 1.6 + rad.global_transform.basis.x * 0.4
		cam.look_at(rad.global_position + Vector3.UP * 0.6, Vector3.UP)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "room_%02d_%s_eye.png" % [k, s[2]])
		k += 1
	if not halls.is_empty():
		var h: Node3D = halls[0]
		var fwd2: Vector3 = h.global_transform.basis.z
		cam.global_position = h.global_position + fwd2 * 0.9 + h.global_transform.basis.x * 1.4 + Vector3.UP * 1.6
		cam.look_at(h.global_position + Vector3.UP * 0.45, Vector3.UP)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(_out + "hall_eye.png")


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


## A wall along x at z = 0 (room side +z) from x0 to x1 with window openings [x centre, width] at sill
## 0.85 m and head 2.2 m: the wall as boxes round the holes, a stone sill, dark glass set back.
func _wall(parent: Node3D, x0: float, x1: float, holes: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var c := Color(0.8, 0.76, 0.66)
	var t: float = 0.12
	var at: float = x0
	for h: Array in holes:
		var a: float = float(h[0]) - float(h[1]) * 0.5
		var b: float = float(h[0]) + float(h[1]) * 0.5
		out.append(_box(parent, Vector3(a - at, 2.7, t), Vector3((at + a) * 0.5, 1.35, -t * 0.5), c))
		out.append(_box(parent, Vector3(b - a, 0.85, t), Vector3((a + b) * 0.5, 0.425, -t * 0.5), c))
		out.append(_box(parent, Vector3(b - a, 0.5, t), Vector3((a + b) * 0.5, 2.45, -t * 0.5), c))
		out.append(_box(parent, Vector3(b - a + 0.06, 0.03, t + 0.04), Vector3((a + b) * 0.5, 0.865, -t * 0.5 + 0.02), Color(0.62, 0.6, 0.56)))
		out.append(_box(parent, Vector3(b - a, 1.35, 0.02), Vector3((a + b) * 0.5, 1.525, -t + 0.01), Color(0.2, 0.24, 0.28)))
		at = b
	out.append(_box(parent, Vector3(x1 - at, 2.7, t), Vector3((at + x1) * 0.5, 1.35, -t * 0.5), c))
	return out


func _pieces() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	var gap: float = 0.05
	var zc: float = gap + 0.1   # pivot: the wall gap plus half the depth
	_box(world, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.55, 0.42, 0.3))       # floorboards
	# three windows, a radiator under each: 14, 11, 8 sections (wide parlor, middle, narrow bedroom)
	var xs: Array[float] = [-1.6, 0.0, 1.45]
	var wins: Array = [[xs[0], 1.1], [xs[1], 0.95], [xs[2], 0.75]]
	var walls: Array[Node3D] = _wall(world, -2.6, 2.4, wins)
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(2.15, 0.9, 0.5), Color(1.0, 0.45, 0.1))
	var tune := HouseInteriorTuning.new()
	var rads: Array[FurniturePiece] = []
	for i in 3:
		var n: FurniturePiece = _inst(i, Vector3(xs[i], 0, zc), world)
		n.set_tint(tune.radiator_colors[[0, 2, 4][i]])
		rads.append(n)
		_check(n)
	var t0: FurniturePiece = (load(SCENES[0]) as PackedScene).instantiate()
	print("tint_surface ", t0.tint_surface)
	t0.free()
	var cam := Camera3D.new()
	cam.far = 200.0
	cam.near = 0.02
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	var both: Array = ["day", "night"]
	# a lamp in the room for the night shot, as a flat's ceiling bulb
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.4, 1.8)
	lamp.light_color = tune.lamp_color
	lamp.light_energy = tune.lamp_energy
	lamp.omni_range = tune.lamp_range_m
	world.add_child(lamp)
	await _shot(rig, cam, "row_three_quarter", Vector3(1.6, 1.7, 3.2), Vector3(-0.1, 0.4, 0.2), 60.0, both)
	await _shot(rig, cam, "doorway_3m5", Vector3(0.4, 1.65, 3.6), Vector3(0.0, 0.45, 0.2), 75.0, ["day"])
	stand.visible = false
	var r14: Node3D = rads[0]
	var valve_x: float = r14.position.x - LENGTHS[0] * 0.5
	var vent_x: float = r14.position.x + LENGTHS[0] * 0.5
	await _shot(rig, cam, "valve_closeup_1m", Vector3(valve_x - 0.55, 0.95, zc + 0.75), Vector3(valve_x + 0.15, 0.2, zc), 75.0, ["day"])
	await _shot(rig, cam, "vent_closeup_1m", Vector3(vent_x + 0.45, 1.25, zc + 0.75), Vector3(vent_x - 0.1, 0.45, zc), 75.0, ["day"])
	# joints at arm's length: valve stack, a foot, the columns into the top header
	await _shot(rig, cam, "joint_valve", Vector3(valve_x - 0.3, 0.32, zc + 0.35), Vector3(valve_x + 0.06, 0.1, zc), 40.0, ["day"])
	await _shot(rig, cam, "joint_foot", Vector3(r14.position.x - 0.15, 0.18, zc + 0.55), Vector3(r14.position.x - 0.48, 0.05, zc), 40.0, ["day"])
	await _shot(rig, cam, "joint_top_header", Vector3(r14.position.x + 0.1, 0.95, zc + 0.45), Vector3(r14.position.x + 0.1, 0.58, zc), 45.0, ["day"])
	await _shot(rig, cam, "top", Vector3(r14.position.x, 1.6, zc + 0.35), Vector3(r14.position.x, 0.6, zc), 60.0, ["day"])
	for w: Node3D in walls:
		w.visible = false
	var x8: float = rads[2].position.x + LENGTHS[2] * 0.5   # the 8-section's vent end, nothing beyond it
	await _shot(rig, cam, "end_on", Vector3(x8 + 1.3, 0.75, zc + 0.35), Vector3(x8, 0.35, zc), 45.0, ["day"])
	await _shot(rig, cam, "back", Vector3(-0.1, 1.0, -2.2), Vector3(-0.1, 0.35, zc), 60.0, ["day"])
	for w: Node3D in walls:
		w.visible = true
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(0.5, 1.6, 10.2), Vector3(0.0, 0.4, 0.2), 75.0, ["day"])
	await _shot(rig, cam, "dist_20m", Vector3(0.5, 1.6, 20.2), Vector3(0.0, 0.4, 0.2), 75.0, ["day"])
	# LOD sheet: each length three times, LOD0, LOD1, LOD2 left to right, forced on
	for n: FurniturePiece in rads:
		n.visible = false
	stand.visible = false
	for w: Node3D in walls:
		w.visible = false
	var row: int = 0
	for i in 3:
		for j in 3:
			var l: FurniturePiece = _inst(i, Vector3(-1.4 + j * 1.3, 0, 0.2 + row * 0.7), world)
			l.set_tint(tune.radiator_colors[0])
			var m: int = 0
			for mi: MeshInstance3D in _meshes(l, []):
				mi.visible = m == j
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				m += 1
		row += 1
	await _shot(rig, cam, "lods", Vector3(-0.1, 2.6, 3.9), Vector3(-0.1, 0.2, 0.9), 55.0, ["day"])
	for n: Node in world.get_children():
		if n is FurniturePiece:
			n.queue_free()
	await process_frame
	# the flats' paints: an 8-section radiator in each
	var k: int = 0
	for c: Color in tune.radiator_colors:
		var t: FurniturePiece = _inst(2, Vector3(-2.0 + k * 0.78, 0, zc), world)
		t.set_tint(c)
		k += 1
	var hall := _inst(1, Vector3(-0.1, 0, zc + 1.1), world)
	hall.set_tint(tune.radiator_color)
	await _shot(rig, cam, "tints", Vector3(-0.05, 1.7, 3.4), Vector3(-0.05, 0.35, 0.6), 60.0, ["day"])
