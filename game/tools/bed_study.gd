extends SceneTree
## Review shots for furn_bed_a through its scene (LODs, materials, FurniturePiece tint), as
## sofa_study.gd does for the sofa: wood floor, the wall the headboard stands against, the orange
## 1.8 m stand-in (lessons L-023), print post on, the game's 75 degree FOV for eye and distance shots.
## Shoots foot end, three-quarter, a 1 m close-up of the turn-down and pillows (the weave has to show,
## L-030), player eye (1.6 m, 2.5 m off), side, back (wall hidden), top, a scale shot with the stand-in
## at the bedside, 10 m and 20 m, a forced-LOD sheet and a household tint lineup, by day and night.
## Prints the mesh AABB against the colliders' union (R3, 2 cm) and each LOD's material flags (L-032).
##   godot -s res://tools/bed_study.gd -- --scene=res://scenes/furniture/furn_bed_a.tscn --out=/abs/dir/

const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.3, 0.4, 0.45), Color(0.55, 0.3, 0.22), Color(0.62, 0.55, 0.38)]
var _scene: String = "res://scenes/furniture/furn_bed_a.tscn"
var _out: String = "res://../docs/screens/furniture/furn_bed_a/"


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


func _tint(bed: Node3D, c: Color, log_it: bool) -> void:
	(bed as FurniturePiece).set_tint(c)
	if not log_it:
		return
	for mi: MeshInstance3D in _meshes(bed, []):
		for s in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.get_surface_override_material(s) as BaseMaterial3D
			print(mi.name, " surface ", s, " ", mi.mesh.surface_get_name(s), ": texture ", m.albedo_texture != null,
				", filter ", m.texture_filter, ", vertex colour ", m.vertex_color_use_as_albedo, ", albedo ",
				m.albedo_color, ", range ", mi.visibility_range_begin, "-", mi.visibility_range_end)


func _lod0_aabb(bed: Node3D) -> AABB:
	for mi: MeshInstance3D in _meshes(bed, []):
		if mi.visibility_range_begin == 0.0:
			return mi.global_transform * mi.get_aabb()
	return AABB()


func _collider_aabb(bed: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for cs: CollisionShape3D in _shapes(bed, []):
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
	var wall := _box(world, Vector3(6, 2.7, 0.12), Vector3(0, 1.35, -1.06), Color(0.78, 0.74, 0.62))
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(-1.6, 0.9, 1.2), Color(1.0, 0.45, 0.1))  # 1.8 m stand-in

	var bed: Node3D = _load()
	world.add_child(bed)
	_tint(bed, TINTS[1], true)
	var mesh_box: AABB = _lod0_aabb(bed)
	var col_box: AABB = _collider_aabb(bed)
	print("bed aabb: pos ", mesh_box.position, " size ", mesh_box.size, " (foot is +z: max z ", mesh_box.end.z, ")")
	print("collider union: pos ", col_box.position, " size ", col_box.size)
	var worst: float = 0.0
	for i in 3:
		worst = maxf(worst, absf(mesh_box.position[i] - col_box.position[i]))
		worst = maxf(worst, absf(mesh_box.end[i] - col_box.end[i]))
	print("R3 collider vs mesh: worst %.4f m (limit 0.02): %s" % [worst, "ok" if worst <= 0.02 else "OVER"])

	var cam := Camera3D.new()
	cam.far = 200.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	var c := Vector3(0, 0.45, 0)
	var both: Array = ["day", "night"]
	await _shot(rig, cam, "front", Vector3(0, 1.3, 3.8), c, 45.0, both)
	var a: float = deg_to_rad(35.0)
	await _shot(rig, cam, "three_quarter", Vector3(3.9 * sin(a), 1.5, 3.9 * cos(a)), c, 45.0, both)
	var close_at := Vector3(0.1, 0.6, -0.45)
	await _shot(rig, cam, "closeup_1m", close_at + Vector3(0.45, 0.75, 0.5).normalized() * 1.0, close_at, 75.0, both)
	await _shot(rig, cam, "player_eye", Vector3(2.5 * sin(deg_to_rad(20.0)), 1.6, 2.5 * cos(deg_to_rad(20.0))), c, 75.0, both)
	await _shot(rig, cam, "scale_standin", Vector3(-3.4, 1.5, 3.4), Vector3(-0.5, 0.7, 0.2), 55.0, both)
	wall.visible = false
	await _shot(rig, cam, "side", Vector3(-3.8, 0.7, 0.0), c, 40.0, ["day"])
	await _shot(rig, cam, "back", Vector3(-1.6, 1.4, -3.4), c, 45.0, ["day"])
	await _shot(rig, cam, "top", Vector3(0, 5.0, 0.01), Vector3(0, 0, 0), 40.0, ["day"])
	# joints at arm's length: where the turned sheet meets the spread, the foot corner, the headboard on the frame
	await _shot(rig, cam, "joint_fold", Vector3(-1.4, 0.75, -0.1), Vector3(-0.7, 0.42, -0.3), 45.0, ["day"])
	await _shot(rig, cam, "joint_foot", Vector3(-1.2, 0.6, 1.6), Vector3(-0.68, 0.32, 0.97), 45.0, ["day"])
	await _shot(rig, cam, "joint_head", Vector3(-1.3, 0.45, -0.4), Vector3(-0.7, 0.3, -0.95), 45.0, ["day"])
	wall.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(1.5, 1.6, 10.0), c, 75.0, both)
	await _shot(rig, cam, "dist_20m", Vector3(3.0, 1.6, 20.0), c, 75.0, ["day"])

	# LOD sheet: LOD0, LOD1, LOD2 left to right, each forced on (visibility ranges cleared)
	bed.visible = false
	var lods: Array[Node3D] = []
	for i in 3:
		var l: Node3D = _load()
		l.position.x = -1.8 + i * 1.8
		world.add_child(l)
		_tint(l, TINTS[1], false)
		var k: int = 0
		for mi: MeshInstance3D in _meshes(l, []):
			mi.visible = k == i
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
			k += 1
		lods.append(l)
	await _shot(rig, cam, "lods", Vector3(0, 1.8, 3.6), Vector3(0, 0.4, 0), 75.0, ["day"])
	for l in lods:
		l.queue_free()
	bed.visible = true

	# household tints, left to right: neutral (untinted), template blue-grey, rust, mustard
	bed.position.x = -2.85
	_tint(bed, TINTS[0], false)
	for i in range(1, TINTS.size()):
		var b2: Node3D = _load()
		b2.position.x = -2.85 + i * 1.9
		world.add_child(b2)
		_tint(b2, TINTS[i], false)
	wall.scale.x = 2.0
	stand.position = Vector3(4.6, 0.9, 0.0)
	await _shot(rig, cam, "tints", Vector3(0, 2.6, 6.0), Vector3(0, 0.4, 0), 55.0, both)
	quit()
