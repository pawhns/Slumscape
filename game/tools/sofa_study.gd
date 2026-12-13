extends SceneTree
## Review shots for furn_sofa_a: a glb loaded straight from disk (rounds 1 and 2, --glb), or the
## finished scene with its LODs, material and FurniturePiece tint (--scene, the proof after approval).
## Floor, the wall it stands against, the orange 1.8 m stand-in (lessons L-023), print post on.
## Shoots front, three-quarter, player eye (1.6 m, 2.5 m off), side, back (wall hidden), top,
## 10 m and 20 m at the game's 75 degree FOV, and a household tint lineup, by day and night.
## Round 2 adds a close-up at 1 m (75 degree FOV) where the weave has to show.
##   godot -s res://tools/sofa_study.gd -- --glb=/abs/furn_sofa_a.glb --out=/abs/dir/
##   godot -s res://tools/sofa_study.gd -- --scene=res://scenes/furniture/furn_sofa_a.tscn --out=/abs/dir/
## With --scene the 10 m and 20 m shots show whichever LOD the scene's visibility ranges pick, and a
## "lods" sheet puts LOD0, LOD1 and LOD2 side by side at 3.5 m, each forced on.
## Tint: the 'fabric' surface gets a material copy whose albedo_color is the household colour
## (multiplies the neutral fabric); the 'wood' surface is left alone. The fabric copy is set the way the
## game's materials are: nearest filtering with mipmaps (Rendering rules) and vertex colour on (the piping).

const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.3, 0.4, 0.45), Color(0.55, 0.3, 0.22), Color(0.62, 0.55, 0.38)]
var _glb: String = ""
var _scene: String = ""
var _logged: bool = false
var _out: String = "res://../docs/screens/furniture/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--glb="):
			_glb = a.substr(6)
		elif a.begins_with("--scene="):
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


func _load_sofa() -> Node3D:
	if _scene != "":
		return (load(_scene) as PackedScene).instantiate() as Node3D
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: int = doc.append_from_file(_glb, state)
	if err != OK:
		push_error("cannot load " + _glb)
		quit(1)
	return doc.generate_scene(state) as Node3D


func _meshes(n: Node, acc: Array) -> Array:
	if n is MeshInstance3D:
		acc.append(n)
	for c in n.get_children():
		_meshes(c, acc)
	return acc


func _tint(sofa: Node3D, c: Color) -> void:
	if sofa is FurniturePiece:
		(sofa as FurniturePiece).set_tint(c)
		if not _logged:
			_logged = true
			for mi: MeshInstance3D in _meshes(sofa, []):
				var m: BaseMaterial3D = mi.get_surface_override_material(0) as BaseMaterial3D
				print(mi.name, ": ", mi.mesh.surface_get_name(0), " texture ", m.albedo_texture != null, ", filter ",
					m.texture_filter, ", vertex colour ", m.vertex_color_use_as_albedo, ", range ",
					mi.visibility_range_begin, "-", mi.visibility_range_end)
		return
	for mi in _meshes(sofa, []):
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(s)
			if m != null and m.resource_name == "fabric":
				var b: BaseMaterial3D = m as BaseMaterial3D
				if not _logged:
					_logged = true
					print("glb fabric: texture ", b.albedo_texture != null, ", filter ", b.texture_filter,
						", vertex colour ", b.vertex_color_use_as_albedo)
				var t: BaseMaterial3D = b.duplicate()
				t.albedo_color = t.albedo_color * c
				t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				t.vertex_color_use_as_albedo = true
				mi.set_surface_override_material(s, t)


func _aabb(sofa: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in _meshes(sofa, []):
		var a: AABB = mi.global_transform * mi.get_aabb()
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
	var wall := _box(world, Vector3(6, 2.7, 0.12), Vector3(0, 1.35, -0.46), Color(0.78, 0.74, 0.62))
	var stand := _box(world, Vector3(0.4, 1.8, 0.25), Vector3(-1.5, 0.9, 0.9), Color(1.0, 0.45, 0.1))  # 1.8 m stand-in

	var sofa: Node3D = _load_sofa()
	world.add_child(sofa)
	_tint(sofa, TINTS[1])
	var box: AABB = _aabb(sofa)
	print("sofa aabb: pos ", box.position, " size ", box.size, " (front is +z: max z ", box.end.z, ")")

	var cam := Camera3D.new()
	cam.far = 200.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	var c := Vector3(0, 0.42, 0)
	var both: Array = ["day", "night"]
	await _shot(rig, cam, "front", Vector3(0, 0.9, 3.2), c, 45.0, both)
	var a: float = deg_to_rad(35.0)
	await _shot(rig, cam, "three_quarter", Vector3(3.0 * sin(a), 1.1, 3.0 * cos(a)), c, 45.0, both)
	var close_at := Vector3(0.0, 0.45, -0.12)
	await _shot(rig, cam, "closeup_1m", close_at + Vector3(0.35, 0.75, 0.6).normalized() * 1.0, close_at, 75.0, both)
	await _shot(rig, cam, "player_eye", Vector3(2.5 * sin(deg_to_rad(20.0)), 1.6, 2.5 * cos(deg_to_rad(20.0))), c, 75.0, both)
	wall.visible = false
	await _shot(rig, cam, "side", Vector3(-3.4, 0.6, 0.0), c, 40.0, ["day"])
	await _shot(rig, cam, "back", Vector3(-1.4, 1.3, -2.8), c, 45.0, ["day"])
	await _shot(rig, cam, "top", Vector3(0, 4.2, 0.01), Vector3(0, 0, 0), 40.0, ["day"])
	wall.visible = true
	await _shot(rig, cam, "dist_10m", Vector3(1.5, 1.6, 10.0), c, 75.0, both)
	await _shot(rig, cam, "dist_20m", Vector3(3.0, 1.6, 20.0), c, 75.0, ["day"])

	if _scene != "":
		# LOD sheet: LOD0, LOD1, LOD2 left to right, each forced on (visibility ranges cleared)
		sofa.visible = false
		var lods: Array[Node3D] = []
		for i in 3:
			var l: Node3D = _load_sofa()
			l.position.x = -2.3 + i * 2.3
			world.add_child(l)
			_tint(l, TINTS[1])
			var k: int = 0
			for mi: MeshInstance3D in _meshes(l, []):
				mi.visible = k == i
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				k += 1
			lods.append(l)
		await _shot(rig, cam, "lods", Vector3(0, 1.6, 3.5), Vector3(0, 0.4, 0), 75.0, ["day"])
		for l in lods:
			l.queue_free()
		sofa.visible = true

	# household tints, left to right: neutral (untinted), template blue-grey, rust, mustard
	sofa.position.x = -3.3
	_tint(sofa, TINTS[0])
	for i in range(1, TINTS.size()):
		var s2: Node3D = _load_sofa()
		s2.position.x = -3.3 + i * 2.2
		world.add_child(s2)
		_tint(s2, TINTS[i])
	wall.scale.x = 2.0
	stand.position.x = 4.7
	await _shot(rig, cam, "tints", Vector3(0, 2.2, 6.2), Vector3(0, 0.4, 0), 55.0, both)
	quit()
