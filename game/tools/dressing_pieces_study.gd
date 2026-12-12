extends SceneTree
## Close review of the front dressing kit: every piece at real size on a brick wall beside a 1.8 m
## stand-in, and every window covering on a real house, by day and night.
##   godot -s res://tools/dressing_pieces_study.gd -- --out=<dir>

const PIECES: Array[String] = ["dress_awning_alu", "dress_awning_canvas", "dress_planter", "dress_grille",
	"dress_board_up", "dress_box_fan", "dress_sat_dish", "dress_flag", "dress_numbers_0", "dress_mailbox_3",
	"dress_buzzer", "dress_sign_0"]

var _out: String = "res://../docs/screens/buildings/dressing/pieces/"
var _covers_only: bool = false   # --covers: skip the piece lineup when tuning the window shader


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a == "--covers":
			_covers_only = true
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _figure(parent: Node3D, at: Vector3) -> void:
	var m := _mat(Color(0.95, 0.45, 0.1))
	_box(parent, Vector3(0.42, 1.8, 0.24), at + Vector3(0, 0.9, 0), m)


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s.png" % [name, preset]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _paint(n: Node, c: Color) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for k in cs.size():
				cs[k] = c if cs[k].a > 0.5 else Color.WHITE
			a[Mesh.ARRAY_COLOR] = cs
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			am.surface_set_material(0, mi.get_active_material(i))
			mi.mesh = am
	for ch in n.get_children():
		_paint(ch, c)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var brick := StandardMaterial3D.new()
	brick.albedo_texture = load("res://assets/textures/brick_red.png")
	brick.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	brick.uv1_triplanar = true
	brick.uv1_world_triplanar = true
	brick.uv1_scale = Vector3.ONE / 4.0
	_box(world, Vector3(40, 6, 0.3), Vector3(0, 3, -0.15), brick)
	_box(world, Vector3(40, 0.1, 8), Vector3(0, -0.05, 4), _mat(Color(0.55, 0.55, 0.53)))
	var paints: Array = [Color8(70, 112, 84), Color8(154, 54, 52), Color8(232, 230, 222), Color8(42, 42, 44)]
	for i in PIECES.size():
		var p: Node3D = (load("res://scenes/dressing/%s.tscn" % PIECES[i]) as PackedScene).instantiate()
		world.add_child(p)
		var x: float = -16.5 + i * 3.0
		var y: float = 1.2
		if PIECES[i] in ["dress_grille", "dress_board_up"]:
			p.scale = Vector3(1.0, 1.6, 1.0)
		p.position = Vector3(x, y, 0)
		_paint(p, paints[i % paints.size()])
		if i % 3 == 0:
			_figure(world, Vector3(x + 1.2, 0, 0.6))
	var rig := LightRig.new()
	world.add_child(rig)
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 50.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	for g in (0 if _covers_only else 4):
		var x: float = -16.5 + g * 9.0 + 3.0
		cam.position = Vector3(x + 1.5, 1.9, 5.0)
		cam.look_at(Vector3(x, 1.6, 0))
		await _shot(rig, "pieces_%d" % g, ["day"])

	# coverings: one house per covering, every household using it
	world.queue_free()
	await process_frame
	var w2 := Node3D.new()
	root.add_child(w2)
	var rig2 := LightRig.new()
	w2.add_child(rig2)
	var cam2 := Camera3D.new()
	cam2.current = true
	cam2.fov = 40.0
	w2.add_child(cam2)
	cam2.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var base: FrontDressingCatalog = load(FrontDresser.CATALOG_PATH)
	# k == 8 is a bare house, to judge the rooms behind the glass
	for k in 9:
		var cat: FrontDressingCatalog = base.duplicate(true)
		cat.miss_chance = 0.0
		for kind in cat.household_covers:
			cat.household_covers[kind] = {(-1 if k == 8 else k): 1.0}
		cat.pieces = []
		var anchors_house: Node3D = HouseAssembler.build({"type": "a", "floors": 3})
		var plan: Dictionary = FrontDresser.plan(anchors_house.get_meta("anchors"), {"width": 7.0,
			"top_y": anchors_house.get_meta("top_y")}, "MERCER FLATS", 3 + k, cat)
		anchors_house.free()
		var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "plan": plan})
		h.position = Vector3(k * 12.0, 0, 0)
		w2.add_child(h)
	await create_timer(0.8).timeout
	for k in 9:
		cam2.position = Vector3(k * 12.0, 4.2, 7.5)
		cam2.look_at(Vector3(k * 12.0, 5.6, 0))
		await _shot(rig2, "covering_%d" % k, ["day", "night"])
	# bare house from the sidewalk at an angle, where room depth shows
	cam2.position = Vector3(8 * 12.0 + 4.5, 1.65, 4.0)
	cam2.look_at(Vector3(8 * 12.0 - 1.0, 3.0, 0))
	await _shot(rig2, "bare_angle", ["day", "night"])
	quit()
