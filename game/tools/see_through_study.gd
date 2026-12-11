extends SceneTree
## Shots of a house with its interior loaded behind the glass (HouseWindows.set_see_through): every
## household on blinds, so the real Blind objects show from the street and from inside. The rooms
## here are a stand-in box per floor (grey walls, a sofa block, a lamp), not the InteriorAssembler's,
## which does not line up with facade windows yet. Orange stand-in is the 1.8 m player.
##   godot -s res://tools/see_through_study.gd -- --out=<dir>

var _out: String = "res://../docs/screens/buildings/dressing/see_through/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _mat(c: Color, both: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s.png" % [name, preset]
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
	_box(world, Vector3(60, 0.1, 30), Vector3(0, -0.05, 0), _mat(Color(0.45, 0.45, 0.46)))
	var cat: FrontDressingCatalog = (load(FrontDresser.CATALOG_PATH) as FrontDressingCatalog).duplicate(true)
	cat.miss_chance = 0.0
	for kind in cat.household_covers:
		cat.household_covers[kind] = {HouseWindows.BLIND_KIND: 1.0}
	cat.pieces = []
	var probe: Node3D = HouseAssembler.build({"type": "a", "floors": 3})
	var plan: Dictionary = FrontDresser.plan(probe.get_meta("anchors"), {"width": 7.0,
		"top_y": float(probe.get_meta("top_y"))}, "MERCER FLATS", 11, cat)
	probe.free()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "plan": plan})
	world.add_child(h)
	# stand-in rooms: one per floor that has windows, floor at sill height minus the sill
	var floors: Dictionary = {}
	for a: Dictionary in h.get_meta("anchors"):
		if a.kind == "window":
			floors[a.floor] = float(a.o.y) - (0.75 if a.level == "ground" else 0.85)
	var walls := [Color(0.78, 0.74, 0.62), Color(0.6, 0.7, 0.62), Color(0.62, 0.66, 0.78), Color(0.82, 0.7, 0.6)]
	for f: int in floors:
		var y: float = floors[f]
		var room := Node3D.new()
		h.add_child(room)
		var wm := _mat(walls[f % walls.size()], true)
		_box(room, Vector3(6.6, 0.1, 6.0), Vector3(0, y - 0.05, -3.35), _mat(Color(0.42, 0.3, 0.2)))  # floor
		_box(room, Vector3(6.6, 0.1, 6.0), Vector3(0, y + 2.95, -3.35), _mat(Color(0.86, 0.85, 0.8), true))  # ceiling
		_box(room, Vector3(6.6, 3.0, 0.1), Vector3(0, y + 1.5, -6.3), wm)
		_box(room, Vector3(0.1, 3.0, 6.0), Vector3(-3.3, y + 1.5, -3.35), wm)
		_box(room, Vector3(0.1, 3.0, 6.0), Vector3(3.3, y + 1.5, -3.35), wm)
		_box(room, Vector3(2.0, 0.8, 0.9), Vector3(-1.2 + f * 0.6, y + 0.4, -5.6), _mat(Color(0.35, 0.25, 0.2)))  # sofa
		_box(room, Vector3(0.9, 1.9, 0.5), Vector3(2.5, y + 0.95, -4.5), _mat(Color(0.3, 0.22, 0.17)))      # wardrobe
		# the room's own front wall, with holes where the facade's windows are: the facade is a
		# one-sided shell, so the interior has to bring this (InteriorAssembler does not yet)
		var zw: float = -0.3
		var holes: Array = []
		for a: Dictionary in h.get_meta("anchors"):
			if a.kind == "window" and a.floor == f:
				holes.append(a)
		holes.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.o.x < q.o.x)
		var x0: float = -3.3
		var sill: float = float(holes[0].o.y) if holes.size() > 0 else y + 0.85
		var head: float = sill + (float(holes[0].h) if holes.size() > 0 else 1.7)
		_box(room, Vector3(6.6, sill - y, 0.1), Vector3(0, (y + sill) * 0.5, zw), wm)
		_box(room, Vector3(6.6, y + 3.0 - head, 0.1), Vector3(0, (head + y + 3.0) * 0.5, zw), wm)
		for a: Dictionary in holes:
			var l: float = float(a.o.x) - float(a.w) * 0.5
			_box(room, Vector3(l - x0, head - sill, 0.1), Vector3((x0 + l) * 0.5, (sill + head) * 0.5, zw), wm)
			x0 = float(a.o.x) + float(a.w) * 0.5
		_box(room, Vector3(3.3 - x0, head - sill, 0.1), Vector3((x0 + 3.3) * 0.5, (sill + head) * 0.5, zw), wm)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, y + 2.6, -3.0)
		lamp.light_color = Color(1.0, 0.78, 0.5)
		lamp.light_energy = 1.6
		lamp.omni_range = 7.0
		room.add_child(lamp)
	HouseWindows.set_see_through(h, true)
	# vary the blinds so open, shut and pulled-up all show
	var i: int = 0
	for bl: Blind in h.get_node("blinds").get_children():
		bl.set_tilt([1.0, 0.0, 0.6, 1.0][i % 4])
		bl.set_lift([0.0, 0.0, 0.0, 0.85][i % 4])
		i += 1
	var fig := Node3D.new()
	world.add_child(fig)
	_box(fig, Vector3(0.42, 1.8, 0.24), Vector3(2.2, 0.9, 3.0), _mat(Color(0.95, 0.45, 0.1)))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 50.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	cam.position = Vector3(0.5, 1.65, 9.0)
	cam.look_at(Vector3(0, 4.0, 0))
	await _shot(rig, "street", ["day", "night"])
	cam.position = Vector3(3.6, 1.65, 4.5)
	cam.look_at(Vector3(-1.0, 2.8, 0))
	await _shot(rig, "angle", ["day", "night"])
	# from inside the parlor, looking out through the blinds
	var a0: float = floors.get(1, floors.values()[0])
	cam.position = Vector3(-1.5, a0 + 1.65, -4.5)
	cam.look_at(Vector3(0.5, a0 + 1.6, 0))
	await _shot(rig, "inside", ["day"])
	quit()
