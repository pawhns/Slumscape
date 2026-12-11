extends SceneTree
## Every door kit leaf hung in a real front (HouseAssembler + HouseDoor), one house per leaf, with the
## orange 1.8 m stand-in at the door; then one door swung open. Writes door_<leaf>_day.png,
## doors_row_day/night.png and door_open_day.png.
##   godot -s res://tools/door_study.gd -- --out=<dir>

const LEAVES: Array[String] = ["door_panel4", "door_brownstone", "door_flush", "door_alu", "door_steel", "door_boarded"]
const TYPES: Array[String] = ["a", "e", "b", "d", "c", "a"]
const PAINTS: Array[Color] = [Color(0.45, 0.75, 0.5), Color(0.55, 0.3, 0.22), Color(0.82, 0.8, 0.74),
	Color(1, 1, 1), Color(0.38, 0.38, 0.4), Color(0.8, 0.78, 0.7)]
var _out: String = "res://../docs/screens/buildings/doors/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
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
	_box(world, Vector3(90, 0.1, 30), Vector3(30, -0.05, 4), _mat(Color(0.45, 0.45, 0.46)))
	var doors: Array[Dictionary] = []
	for i in LEAVES.size():
		var probe: Node3D = HouseAssembler.build({"type": TYPES[i], "floors": 3, "district": "MERCER FLATS", "dress_seed": 4})
		var plan: Dictionary = probe.get_meta("dressing")
		probe.free()
		plan.door.leaf = LEAVES[i]
		plan.door.build = (load(FrontDresser.CATALOG_PATH) as FrontDressingCatalog).door_builds[LEAVES[i]]
		plan.door.paint = LEAVES[i] != "door_alu"
		var h: Node3D = HouseAssembler.build({"type": TYPES[i], "floors": 3, "plan": plan, "door": PAINTS[i]})
		h.position = Vector3(i * 8.0, 0, 0)
		world.add_child(h)
		var a: Dictionary = {}
		for x: Dictionary in h.get_meta("anchors"):
			if x.kind == "door":
				a = x
		var at: Vector3 = h.position + (a.o as Vector3) + (a.out as Vector3) * 1.2 + (a.right as Vector3) * 0.9
		_box(world, Vector3(0.42, 1.8, 0.24), at + Vector3(0, 0.9, 0), _mat(Color(0.95, 0.45, 0.1)))
		doors.append({"house": h, "a": a})
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 45.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	for i in doors.size():
		var h: Node3D = doors[i].house
		var a: Dictionary = doors[i].a
		var o: Vector3 = h.position + (a.o as Vector3)
		cam.position = o + (a.out as Vector3) * 3.6 + Vector3(0.6, 1.0, 0)
		cam.look_at(o + Vector3(0, 1.2, 0))
		await _shot(rig, LEAVES[i], ["day"])
	cam.fov = 50.0
	cam.position = Vector3(20, 1.65, 13)
	cam.look_at(Vector3(20, 2.6, 0))
	await _shot(rig, "doors_row", ["day", "night"])
	var hinge: Node3D = (doors[1].house as Node3D).get_node("front_door")
	hinge.rotate_object_local(Vector3.UP, deg_to_rad(70.0))
	var a1: Dictionary = doors[1].a
	var o1: Vector3 = (doors[1].house as Node3D).position + (a1.o as Vector3)
	cam.fov = 45.0
	cam.position = o1 + (a1.out as Vector3) * 3.0 + Vector3(1.4, 1.2, 0)
	cam.look_at(o1 + Vector3(0, 1.1, 0))
	await _shot(rig, "door_open", ["day"])
	quit()
