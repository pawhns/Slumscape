extends SceneTree
## Review shots for furn_counter_a through its scene (LODs, materials, FurniturePiece tint), as
## bed_study.gd does for the bed: wood floor, the wall the counter's back stands against, the orange
## 1.8 m stand-in (lessons L-023), print post on, the game's 75 degree FOV for eye and distance shots.
## Shoots front, three-quarter, a 1 m close-up of the sink and faucet, player eye (1.6 m, 2.5 m off),
## a doorway shot (3.5 m off, eye 1.65 m), side, back (wall hidden), top, a scale shot with the stand-in at the counter's end, joints at arm's
## length (L-035: sink rim on the deck, worktop nose and end over the carcass, the gaps between the
## fronts, the toe kick, the faucet on the rim), 10 m and 20 m, a forced-LOD sheet and a household tint
## lineup through set_tint, plus a study-only preview of the paint taking the tint, by day and night.
## Prints the mesh AABB against the colliders' union (R3, 2 cm) and each LOD's material flags (L-032).
##   godot -s res://tools/counter_study.gd -- --scene=res://scenes/furniture/furn_counter_a.tscn --out=/abs/dir/
## furn_counter_b (the short run) adds --sink-x=-0.24: the bowl sits mid sink base, not near the middle.

const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.3, 0.4, 0.45), Color(0.55, 0.3, 0.22), Color(0.62, 0.52, 0.25)]
var _scene: String = "res://scenes/furniture/furn_counter_a.tscn"
var _out: String = "res://../docs/screens/furniture/furn_counter_a/"
var _sink_x: float = -0.04


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			_scene = a.substr(8)
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--sink-x="):
			_sink_x = float(a.substr(9))
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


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


func _load() -> Node3D:
	return (load(_scene) as PackedScene).instantiate() as Node3D


func _meshes(n: Node, acc: Array) -> Array:
	if n is MeshInstance3D:
		acc.append(n)
	for c in n.get_children():
		_meshes(c, acc)
	return acc


func _shapes(n: Node, acc: Array) -> Array:
	if n is CollisionShape3D:
		acc.append(n)
	for c in n.get_children():
		_shapes(c, acc)
	return acc


func _tint(piece: Node3D, c: Color, log_it: bool) -> void:
	(piece as FurniturePiece).set_tint(c)
	if not log_it:
		return
	for mi: MeshInstance3D in _meshes(piece, []):
		for s in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.get_surface_override_material(s) as BaseMaterial3D
			print(mi.name, " surface ", s, " ", mi.mesh.surface_get_name(s), ": texture ", m.albedo_texture != null,
				", filter ", m.texture_filter, ", vertex colour ", m.vertex_color_use_as_albedo, ", albedo ",
				m.albedo_color, ", range ", mi.visibility_range_begin, "-", mi.visibility_range_end)


func _lod0_aabb(piece: Node3D) -> AABB:
	for mi: MeshInstance3D in _meshes(piece, []):
		if mi.visibility_range_begin == 0.0:
			return mi.global_transform * mi.get_aabb()
	return AABB()


func _collider_aabb(piece: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for cs: CollisionShape3D in _shapes(piece, []):
		var box: BoxShape3D = cs.shape as BoxShape3D
		var a := AABB(-box.size * 0.5, box.size)
		a = cs.global_transform * a
		out = a if first else out.merge(a)
		first = false
	return out


## Study only: what the cabinet paint would look like if it took the household colour (the scene ships
## its paint slot as "paint", which set_tint leaves alone).
func _preview_paint(piece: Node3D, c: Color) -> void:
	for mi: MeshInstance3D in _meshes(piece, []):
		for s in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.get_surface_override_material(s) as BaseMaterial3D
			if m != null and m.resource_name == "paint":
				var t: BaseMaterial3D = m.duplicate() as BaseMaterial3D
				t.albedo_color = m.albedo_color * c
				mi.set_surface_override_material(s, t)


func _shot(rig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float, presets: Array) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at, Vector3.UP if absf(pos.x - at.x) + absf(pos.z - at.z) > 0.01 else Vector3.FORWARD)
	for p in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % p))
		await create_timer(0.5).timeout
		var path: String = _out + "%s_%s.png" % [name, p]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), Color(0.42, 0.3, 0.2))   # wood floor
	var wall := _box(world, Vector3(6, 2.7, 0.12), Vector3(0, 1.35, -0.37), Color(0.78, 0.74, 0.62))
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(-1.5, 0.9, 0.0), Color(1.0, 0.45, 0.1))  # 1.8 m stand-in

	var counter: Node3D = _load()
	world.add_child(counter)
	_tint(counter, TINTS[1], true)
	var mesh_box: AABB = _lod0_aabb(counter)
	var col_box: AABB = _collider_aabb(counter)
	print("counter aabb: pos ", mesh_box.position, " size ", mesh_box.size, " (front is +z: max z ", mesh_box.end.z, ")")
	print("collider union: pos ", col_box.position, " size ", col_box.size)
	var worst: float = 0.0
	for i in 3:
		worst = maxf(worst, absf(mesh_box.position[i] - col_box.position[i]))
		worst = maxf(worst, absf(mesh_box.end[i] - col_box.end[i]))
	print("R3 collider vs mesh: worst %.4f m (limit 0.02): %s" % [worst, "ok" if worst <= 0.02 else "OVER"])

	var cam := Camera3D.new()
	cam.far = 200.0
	cam.near = 0.02
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	var c := Vector3(0, 0.55, 0)
	var both: Array = ["day", "night"]
	await _shot(rig, cam, "front", Vector3(0, 1.3, 3.8), c, 45.0, both)
	var a: float = deg_to_rad(35.0)
	await _shot(rig, cam, "three_quarter", Vector3(3.9 * sin(a), 1.6, 3.9 * cos(a)), c, 45.0, both)
	var close_at := Vector3(_sink_x, 0.88, 0.0)
	await _shot(rig, cam, "closeup_1m", close_at + Vector3(0.35, 0.8, 0.5).normalized() * 1.0, close_at, 75.0, both)
	await _shot(rig, cam, "player_eye", Vector3(2.5 * sin(deg_to_rad(20.0)), 1.6, 2.5 * cos(deg_to_rad(20.0))), c, 75.0, both)
	# from a doorway: 3.5 m off, eye 1.65 m, the game's FOV (it must read as a kitchen fixture from here)
	await _shot(rig, cam, "doorway_3m5", Vector3(3.5 * sin(deg_to_rad(20.0)), 1.65, 3.5 * cos(deg_to_rad(20.0))), Vector3(0, 0.7, 0), 75.0, both)
	await _shot(rig, cam, "scale_standin", Vector3(-3.0, 1.5, 3.2), Vector3(-0.6, 0.75, 0.0), 55.0, both)
	wall.visible = false
	stand.visible = false
	await _shot(rig, cam, "side", Vector3(-3.8, 0.7, 0.0), c, 40.0, ["day"])
	await _shot(rig, cam, "back", Vector3(-1.6, 1.4, -3.6), c, 50.0, ["day"])
	await _shot(rig, cam, "top", Vector3(0, 5.0, 0.01), Vector3(0, 0, 0), 40.0, ["day"])
	wall.visible = true
	# joints at arm's length (L-035): rim on the deck, nose and end of the top, gaps between fronts, kick, faucet
	await _shot(rig, cam, "joint_sink_rim", Vector3(_sink_x - 0.58, 1.2, 0.62), Vector3(_sink_x - 0.26, 0.91, 0.2), 45.0, ["day"])
	await _shot(rig, cam, "joint_worktop_edge", Vector3(mesh_box.end.x + 0.4, 0.78, 0.78), Vector3(mesh_box.end.x - 0.08, 0.88, 0.25), 45.0, ["day"])
	await _shot(rig, cam, "joint_door_gaps", Vector3(_sink_x + 0.34, 0.8, 1.05), Vector3(_sink_x, 0.62, 0.3), 45.0, ["day"])
	await _shot(rig, cam, "joint_toe_kick", Vector3(mesh_box.position.x + 0.65, 0.28, 1.0), Vector3(mesh_box.position.x + 0.25, 0.08, 0.2), 45.0, ["day"])
	await _shot(rig, cam, "joint_faucet", Vector3(_sink_x + 0.39, 1.25, 0.35), Vector3(_sink_x, 0.98, -0.15), 45.0, ["day"])
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(1.5, 1.6, 10.0), c, 75.0, both)
	await _shot(rig, cam, "dist_20m", Vector3(3.0, 1.6, 20.0), c, 75.0, ["day"])

	# LOD sheet: LOD0, LOD1, LOD2 left to right, each forced on (visibility ranges cleared)
	counter.visible = false
	stand.visible = false
	wall.scale.x = 2.0
	var lods: Array[Node3D] = []
	for i in 3:
		var l: Node3D = _load()
		l.position.x = -2.5 + i * 2.5
		world.add_child(l)
		_tint(l, TINTS[1], false)
		var k: int = 0
		for mi: MeshInstance3D in _meshes(l, []):
			mi.visible = k == i
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
			k += 1
		lods.append(l)
	await _shot(rig, cam, "lods", Vector3(0, 1.9, 4.6), Vector3(0, 0.5, 0), 75.0, ["day"])
	for l in lods:
		l.queue_free()
	counter.visible = true

	# household tints, left to right: neutral, template blue-grey, rust, mustard. "tints" goes through
	# FurniturePiece.set_tint as the game does; "tints_paint_preview" shows the paint taking them.
	counter.position.x = -3.6
	_tint(counter, TINTS[0], false)
	var row: Array[Node3D] = [counter]
	for i in range(1, TINTS.size()):
		var b2: Node3D = _load()
		b2.position.x = -3.6 + i * 2.4
		world.add_child(b2)
		_tint(b2, TINTS[i], false)
		row.append(b2)
	wall.scale.x = 2.0
	stand.visible = true
	stand.position = Vector3(5.2, 0.9, 0.2)
	await _shot(rig, cam, "tints", Vector3(0, 2.6, 7.2), Vector3(0, 0.5, 0), 55.0, both)
	for i in range(1, TINTS.size()):
		_preview_paint(row[i], TINTS[i])
	await _shot(rig, cam, "tints_paint_preview", Vector3(0, 2.6, 7.2), Vector3(0, 0.5, 0), 55.0, both)
	quit()
