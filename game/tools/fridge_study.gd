extends SceneTree
## Review shots for furn_fridge_a through its scene (LODs, materials), as stove_study.gd does for the
## stove: wood floor, the wall the fridge's back stands against, the orange 1.8 m stand-in (lessons
## L-023), print post on, the game's 75 degree FOV for eye and distance shots.
## Shoots front, three-quarter, a 1 m close-up of the doors and handles, player eye (1.6 m, 2.5 m off),
## a doorway shot (3.5 m off, eye 1.65 m: it must read as a fridge from there, L-036), side, back (wall
## hidden), top, a scale shot with the stand-in beside it, joints at arm's length (L-035: the
## door-to-cabinet gasket on the hinge side, the cap over the freezer door, the handle end caps, the door
## split with the centre hinge, the kick grille's louvres, the menu card's curl seen low across the door,
## the magnets and the nameplate), the fridge, furn_counter_a and furn_stove_a in a row
## (all backs on the wall: one kitchen, and the front line from above), 10 m and 20 m, and a forced-LOD
## sheet. The fridge is a landlord appliance: no household tint, so no tint sheet.
## Prints the mesh AABB against the colliders' union (R3, 2 cm) and each LOD's material flags (L-032).
##   godot -s res://tools/fridge_study.gd -- --scene=res://scenes/furniture/furn_fridge_a.tscn --out=/abs/dir/

const COUNTER_SCENE: String = "res://scenes/furniture/furn_counter_a.tscn"
const STOVE_SCENE: String = "res://scenes/furniture/furn_stove_a.tscn"
const WALL_Z: float = -0.36   # the fridge's back (Godot -z); counter back 0.31 m, stove back 0.33 m behind centre
var _scene: String = "res://scenes/furniture/furn_fridge_a.tscn"
var _out: String = "res://../docs/screens/furniture/furn_fridge_a/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			_scene = a.substr(8)
		elif a.begins_with("--out="):
			_out = a.substr(6)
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


func _load(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D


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


func _log_materials(piece: Node3D) -> void:
	for mi: MeshInstance3D in _meshes(piece, []):
		for s in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.get_surface_override_material(s) as BaseMaterial3D
			print(mi.name, " surface ", s, " ", mi.mesh.surface_get_name(s), ": material ", m.resource_name,
				", texture ", m.albedo_texture != null, ", filter ", m.texture_filter, ", vertex colour ",
				m.vertex_color_use_as_albedo, ", range ", mi.visibility_range_begin, "-", mi.visibility_range_end,
				", margins ", mi.visibility_range_begin_margin, "/", mi.visibility_range_end_margin,
				", tris ", (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3)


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
	var wall := _box(world, Vector3(9, 2.7, 0.12), Vector3(1.0, 1.35, WALL_Z - 0.06), Color(0.78, 0.74, 0.62))
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(-0.85, 0.9, 0.1), Color(1.0, 0.45, 0.1))  # 1.8 m stand-in

	var fridge: Node3D = _load(_scene)
	world.add_child(fridge)
	_log_materials(fridge)
	var mesh_box: AABB = _lod0_aabb(fridge)
	var col_box: AABB = _collider_aabb(fridge)
	print("fridge aabb: pos ", mesh_box.position, " size ", mesh_box.size, " (front is +z: max z ", mesh_box.end.z, ")")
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

	var c := Vector3(0, 0.84, 0)
	var both: Array = ["day", "night"]
	await _shot(rig, cam, "front", Vector3(0, 1.3, 3.2), c, 45.0, both)
	var a: float = deg_to_rad(35.0)
	await _shot(rig, cam, "three_quarter", Vector3(3.2 * sin(a), 1.6, 3.2 * cos(a)), c, 45.0, both)
	var close_at := Vector3(-0.1, 1.1, 0.36)
	stand.visible = false
	await _shot(rig, cam, "closeup_1m", close_at + Vector3(0.35, 0.25, 0.9).normalized() * 1.0, close_at, 75.0, both)
	stand.visible = true
	await _shot(rig, cam, "player_eye", Vector3(2.5 * sin(deg_to_rad(20.0)), 1.6, 2.5 * cos(deg_to_rad(20.0))), c, 75.0, both)
	# from a doorway: 3.5 m off, eye 1.65 m, the game's FOV (L-036)
	await _shot(rig, cam, "doorway_3m5", Vector3(3.5 * sin(deg_to_rad(20.0)), 1.65, 3.5 * cos(deg_to_rad(20.0))), Vector3(0, 0.9, 0), 75.0, both)
	await _shot(rig, cam, "scale_standin", Vector3(-1.2, 1.5, 3.2), Vector3(-0.4, 0.9, 0.0), 55.0, both)
	wall.visible = false
	stand.visible = false
	await _shot(rig, cam, "side", Vector3(-3.0, 0.9, 0.0), c, 40.0, ["day"])
	await _shot(rig, cam, "back", Vector3(-1.2, 1.6, -3.0), c, 50.0, ["day"])
	await _shot(rig, cam, "top", Vector3(0, 4.2, 0.01), Vector3(0, 0, 0), 40.0, ["day"])
	wall.visible = true
	# joints at arm's length (L-035)
	await _shot(rig, cam, "joint_gasket", Vector3(0.85, 1.35, 0.75), Vector3(0.38, 1.15, 0.33), 45.0, ["day"])
	await _shot(rig, cam, "joint_gasket_top", Vector3(0.62, 2.0, 0.75), Vector3(0.3, 1.675, 0.33), 45.0, ["day"])
	await _shot(rig, cam, "joint_handle_feet", Vector3(0.05, 1.3, 0.85), Vector3(-0.31, 1.2, 0.38), 45.0, ["day"])
	await _shot(rig, cam, "joint_door_split", Vector3(0.8, 1.3, 0.8), Vector3(0.32, 1.207, 0.34), 45.0, ["day"])
	await _shot(rig, cam, "joint_kick_grille", Vector3(0.45, 0.4, 0.95), Vector3(0.05, 0.06, 0.3), 45.0, ["day"])
	await _shot(rig, cam, "joint_menu_curl", Vector3(0.62, 0.95, 0.62), Vector3(0.0, 1.03, 0.365), 40.0, ["day"])
	await _shot(rig, cam, "joint_magnets", Vector3(-0.25, 1.2, 0.95), Vector3(0.05, 1.08, 0.36), 50.0, ["day"])
	await _shot(rig, cam, "joint_badge", Vector3(0.35, 1.75, 0.7), Vector3(0.0, 1.55, 0.36), 40.0, ["day"])
	stand.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(1.0, 1.6, 10.0), c, 75.0, both)
	await _shot(rig, cam, "dist_20m", Vector3(2.0, 1.6, 20.0), c, 75.0, ["day"])

	# one kitchen, all backs on the wall: fridge, furn_counter_a (5 mm off the fridge's side), furn_stove_a
	# (5 mm off the worktop's end, as stove_study places them)
	var counter: Node3D = _load(COUNTER_SCENE)
	counter.position = Vector3(0.38 + 0.005 + 1.1, 0.0, WALL_Z + 0.31)
	world.add_child(counter)
	var stove: Node3D = _load(STOVE_SCENE)
	stove.position = Vector3(counter.position.x + 1.1 + 0.005 + 0.385, 0.0, WALL_Z + 0.33)
	world.add_child(stove)
	stand.position = Vector3(-0.85, 0.9, 0.3)
	await _shot(rig, cam, "kitchen_row", Vector3(1.0, 1.65, 3.9), Vector3(1.25, 0.8, 0.0), 55.0, both)
	await _shot(rig, cam, "kitchen_row_eye", Vector3(-0.6, 1.6, 2.4), Vector3(1.0, 1.0, 0.0), 75.0, ["day"])
	stand.visible = false
	await _shot(rig, cam, "kitchen_row_plan", Vector3(1.4, 4.6, 0.25), Vector3(1.4, 0.0, 0.2), 50.0, ["day"])
	await _shot(rig, cam, "kitchen_row_joint", Vector3(0.75, 1.35, 0.95), Vector3(0.38, 0.95, 0.3), 45.0, ["day"])
	counter.queue_free()
	stove.queue_free()
	stand.position = Vector3(-0.85, 0.9, 0.1)

	# LOD sheet: LOD0, LOD1, LOD2 left to right, each forced on (visibility ranges cleared)
	fridge.visible = false
	stand.visible = false
	var lods: Array[Node3D] = []
	for i in 3:
		var l: Node3D = _load(_scene)
		l.position.x = -1.1 + i * 1.1
		world.add_child(l)
		var k: int = 0
		for mi: MeshInstance3D in _meshes(l, []):
			mi.visible = k == i
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
			k += 1
		lods.append(l)
	await _shot(rig, cam, "lods", Vector3(0, 1.4, 3.3), Vector3(0, 0.84, 0), 60.0, ["day"])
	quit()
