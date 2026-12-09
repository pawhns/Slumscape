extends SceneTree
## Phase 3B pass 4 street kit: lines up every scenes/props/*.tscn on a sidewalk-coloured
## ground strip and saves day and night shots for review. Windowed only (the print post quad
## needs a live viewport):
##   godot -s res://tools/prop_study.gd
## Same rig pattern as scripts/world/style_corner.gd: a bare LightRig fed the tuning presets,
## no city needed. Untyped on purpose: SceneTree scripts compile before the City autoloads exist.

const OUT: String = "C:/slumscape/docs/screens/props/"
const PROPS_DIR: String = "res://scenes/props"
const SPACING: float = 2.2
const SIDEWALK_COLOR := Color("8d8b86") ## same sidewalk grey as style_corner.gd's ground


func _initialize() -> void:
	_run.call_deferred()


## World-space AABB of every VisualInstance3D under n, recursively. Empty AABB if none found.
func _world_aabb(n: Node) -> AABB:
	var result_aabb := AABB()
	var started := false
	for child in n.get_children():
		if child is VisualInstance3D:
			var local_aabb: AABB = child.get_aabb()
			var xf: Transform3D = child.global_transform
			for i in 8:
				var p: Vector3 = xf * local_aabb.get_endpoint(i)
				if not started:
					result_aabb = AABB(p, Vector3.ZERO)
					started = true
				else:
					result_aabb = result_aabb.expand(p)
		var sub: AABB = _world_aabb(child)
		if sub.size != Vector3.ZERO or sub.position != Vector3.ZERO:
			if not started:
				result_aabb = sub
				started = true
			else:
				result_aabb = result_aabb.merge(sub)
	return result_aabb


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)

	var names: Array[String] = []
	var dir := DirAccess.open(PROPS_DIR)
	if dir:
		for f in dir.get_files():
			if f.ends_with(".tscn"):
				names.append(f.get_basename())
	names.sort()

	var ground := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(maxf(names.size() * SPACING + 2.0, 4.0), 0.1, 3.0)
	ground.mesh = bm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = SIDEWALK_COLOR
	gmat.roughness = 1.0
	gmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	gmat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	ground.material_override = gmat
	ground.position = Vector3((names.size() - 1) * SPACING * 0.5, -0.05, 0)
	world.add_child(ground)

	for i in names.size():
		var inst: Node3D = (load("%s/%s.tscn" % [PROPS_DIR, names[i]]) as PackedScene).instantiate()
		inst.position = Vector3(i * SPACING, 0, 0)
		world.add_child(inst)

	var rig := LightRig.new()
	world.add_child(rig)

	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 200.0
	cam.current = true
	var mid: float = (names.size() - 1) * SPACING * 0.5
	cam.position = Vector3(mid, 1.7, 5.2)
	world.add_child(cam)
	cam.look_at(Vector3(mid, 0.7, 0))
	var post: Node = (load("res://scenes/render/print_post.tscn") as PackedScene).instantiate()
	cam.add_child(post)

	await create_timer(1.0).timeout
	rig.apply(load("res://data/tuning/light_day.tres"))
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png(OUT + "props_day.png")
	print("day shot: ", OUT, "props_day.png (", names.size(), " props: ", names, ")")

	rig.apply(load("res://data/tuning/light_night.tres"))
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png(OUT + "props_night.png")
	print("night shot: ", OUT, "props_night.png")

	# per-prop close study: player eye height (1.6 m), ~2.5 m away, slight three-quarter angle.
	# Isolate the one prop being shot (hide every other instance) and frame it from its front
	# (+Z, the direction the in-game placer turns to face the road/walk) so it fills ~60% of frame.
	var insts: Array[Node3D] = []
	for i in names.size():
		insts.append(world.get_child(i + 1))  # ground=0, then one instance per name (rig/cam added after)

	cam.fov = 35.0  # product-shot zoom: a 1.6 m eye height standing ~2.5 m off fills ~60% of frame
	var angle: float = deg_to_rad(35.0)  # slight three-quarter angle, not square-on
	for i in names.size():
		for j in insts.size():
			insts[j].visible = (j == i)
		var px: float = i * SPACING
		var local_aabb: AABB = _world_aabb(insts[i])
		local_aabb.position -= Vector3(px, 0, 0)  # back to prop-local space
		var size: Vector3 = local_aabb.size
		var centre_y: float = local_aabb.position.y + size.y * 0.5
		# base ~2.5 m away; only push back further for a prop taller than a standing eye height,
		# so a tall one (the fence) doesn't clip out of frame
		var dist: float = clampf(2.5 * maxf(1.0, size.y / 1.3), 2.5, 4.0)
		cam.position = Vector3(px + dist * sin(angle), 1.6, dist * cos(angle))
		cam.look_at(Vector3(px, centre_y, 0))
		rig.apply(load("res://data/tuning/light_day.tres"))
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(OUT + "%s_day.png" % names[i])
		rig.apply(load("res://data/tuning/light_night.tres"))
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(OUT + "%s_night.png" % names[i])
		print("close shot: ", OUT, names[i], "_day.png / _night.png")

	for j in insts.size():
		insts[j].visible = true
	quit()
