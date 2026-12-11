extends SceneTree
## Review shots for the front dressing (FrontDresser) and the scale check: a short Mercer Flats row,
## dressed, with 1.8 m player stand-ins (the player capsule: 03_player_and_controls.md) on the
## sidewalk, on a stoop landing at a front door and at the bottom of an areaway. Prints each ground
## module's sizes against the player, and each house's households and pieces.
##   godot -s res://tools/dressing_study.gd -- --out=<dir> [--seed=N] [--district="MERCER FLATS"]

const SIDEWALK_M: float = 4.75
const ROAD_M: float = 8.0
const MASS_DEPTH_M: float = 12.0
const RUN_M: float = 44.0
const PLAYER_H: float = 1.8
const EYE_H: float = 1.65

var _out: String = "res://../docs/screens/buildings/dressing/"
var _seed: int = 11
var _district: String = "MERCER FLATS"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
		elif a.begins_with("--district="):
			_district = a.substr(11)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


func _tex(name: String, tile_m: float) -> StandardMaterial3D:
	var m := _mat(Color.WHITE)
	m.albedo_texture = load("res://assets/textures/%s.png" % name)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


## A 1.8 m stand-in: legs, body, arms, head, in survey orange so it can't be mistaken for set dressing.
func _figure(parent: Node3D, at: Vector3, face: float) -> void:
	var f := Node3D.new()
	f.position = at
	f.rotation.y = face
	parent.add_child(f)
	var m := _mat(Color(0.95, 0.45, 0.1))
	var dark := _mat(Color(0.2, 0.22, 0.28))
	for sx in [-0.1, 0.1]:
		_box(f, Vector3(0.14, 0.86, 0.18), Vector3(sx, 0.43, 0), dark)
		_box(f, Vector3(0.1, 0.62, 0.12), Vector3(sx * 2.6, 1.14, 0), m)
	_box(f, Vector3(0.42, 0.62, 0.24), Vector3(0, 1.17, 0), m)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.24
	head.mesh = sm
	head.position = Vector3(0, PLAYER_H - 0.12, 0)
	head.material_override = m
	f.add_child(head)


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "dressing_%s_%s.png" % [name, preset]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _scale_table() -> void:
	print("scale vs a %.2f m player (eye %.2f m):" % [PLAYER_H, EYE_H])
	var db: Dictionary = HouseAssembler.anchor_db()
	for v in ["a", "b", "c", "d", "e"]:
		var m: Dictionary = db.get("bld_mercer_rowhouse_%s_ground" % v, {})
		var up: Dictionary = db.get("bld_mercer_rowhouse_%s_upper" % v, {})
		var door: Dictionary = {}
		var win: Dictionary = {}
		for a: Dictionary in m.get("anchors", []):
			if a.kind == "door":
				door = a
			elif a.kind == "window" and win.is_empty():
				win = a
		var zf: float = float(door.o[1])
		var leaf: float = float(door.h) - 0.43   # transom 0.3, its bar 0.06, frame head 0.07
		var uwin: Dictionary = up.anchors[0]
		print("  %s: parlor floor %.2f m up, %.2f m to the floor above; door leaf %.2f m (player clears by %.2f);" % [
			v, zf, float(m.height) - zf, leaf, leaf - PLAYER_H])
		print("     parlor window sill %.2f m above the floor, head %.2f m; upper sill %.2f m, head %.2f m of %.1f m" % [
			float(win.o[1]) - zf, float(win.o[1]) + float(win.h) - zf, float(uwin.o[1]),
			float(uwin.o[1]) + float(uwin.h), float(up.height)])


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_scale_table()
	var wt: WorldBuildTuning = load("res://data/tuning/world_build.tres")
	var recipes: Array = wt.district_wall_recipes.get(_district, [])
	var fr: Vector2i = wt.default_floor_ranges.get(_district, Vector2i(2, 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var widths: Array[float] = RowhousePicker.split_run(RUN_M, _seed)
	var picked: Array = []
	for i in widths.size():
		picked.append(recipes[rng.randi_range(0, recipes.size() - 1)])
	var specs: Array[Dictionary] = RowhousePicker.pick_row(picked, [], _seed * 31, fr, widths)

	var world := Node3D.new()
	root.add_child(world)
	var walk: Material = _tex("sidewalk_slab", 4.0)
	var houses: Array[Node3D] = []
	var cur_x: float = -RUN_M * 0.5
	for i in specs.size():
		var spec: Dictionary = specs[i].duplicate()
		spec["district"] = _district
		spec["dress_seed"] = _seed * 101 + i
		var fw: float = float(spec["width"]) * float(spec["stretch"])
		var h: Node3D = HouseAssembler.build(spec)
		h.position = Vector3(cur_x + fw * 0.5, 0, 0)
		world.add_child(h)
		houses.append(h)
		var top: float = float(h.get_meta("top_y"))
		_box(h, Vector3(fw, top, MASS_DEPTH_M), Vector3(0, top * 0.5, -0.32 - MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))
		cur_x += fw
		var plan: Dictionary = h.get_meta("dressing")
		var ids: Array = []
		for p: Dictionary in plan.pieces:
			ids.append(p.id)
		print("house %d %s %.1f m: households %s, %d windows covered, pieces %s" % [i, RowhousePicker.silhouette_key(spec),
			fw, plan.households, plan.covers.size(), ids])
	# sidewalk (cut back where an areaway pit is, as the world builder does) and road
	_box(world, Vector3(RUN_M + 30.0, 0.15, SIDEWALK_M - 1.25), Vector3(0, -0.075, 1.25 + (SIDEWALK_M - 1.25) * 0.5), walk)
	for i in houses.size():
		if not specs[i]["areaway"]:
			var fw: float = float(specs[i]["width"]) * float(specs[i]["stretch"])
			_box(world, Vector3(fw, 0.15, 1.25), houses[i].position + Vector3(0, -0.075, 0.625), walk)
	_box(world, Vector3(RUN_M + 30.0, 0.15, ROAD_M), Vector3(0, -0.225, SIDEWALK_M + ROAD_M * 0.5), _tex("asphalt_road", 4.0))
	_box(world, Vector3(RUN_M + 30.0, 0.15, SIDEWALK_M), Vector3(0, -0.075, SIDEWALK_M * 1.5 + ROAD_M), walk)

	# stand-ins: on the sidewalk, on the first stoop landing at its door, in the first areaway
	var door_house: int = -1
	var area_house: int = -1
	for i in houses.size():
		for a: Dictionary in houses[i].get_meta("anchors"):
			if a.kind == "door" and door_house < 0 and float(a.o.y) > 0.5:
				door_house = i
				_figure(world, houses[i].position + a.o + a.out * 0.55, 0.0)
		if specs[i]["areaway"] and area_house < 0:
			area_house = i
	_figure(world, houses[0].position + Vector3(-1.0, 0, 2.6), 0.4)
	_figure(world, Vector3(0, 0, 3.4), -0.2)
	if area_house >= 0:
		for a: Dictionary in houses[area_house].get_meta("anchors"):
			if a.kind == "basement" and float(a.o.y) < 0.0:
				_figure(world, houses[area_house].position + Vector3(a.o.x - 0.6 * signf(a.right.x), -2.0, 0.6), 0.0)

	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	for x in range(-21, 22, 14):
		rig.add_streetlight(Vector3(x, 0, SIDEWALK_M - 0.6))
	var cam := Camera3D.new()
	cam.far = 300.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	cam.fov = 62.0
	# 1. the row from across the street, at eye height
	cam.position = Vector3(0, EYE_H, SIDEWALK_M * 2.0 + ROAD_M - 1.5)
	cam.look_at(Vector3(0, 5.0, 0))
	await _shot(rig, "row", ["day", "night"])
	# 2. what the player sees on the sidewalk, 3 m out from a front
	cam.position = Vector3(-4.0, EYE_H, 3.6)
	cam.look_at(Vector3(-1.0, 3.2, 0))
	await _shot(rig, "sidewalk", ["day"])
	# 3. a stand-in at a front door on its stoop, three-quarter from the curb
	if door_house >= 0:
		var hp: Vector3 = houses[door_house].position
		cam.position = hp + Vector3(3.2, 2.0, 4.6)
		cam.look_at(hp + Vector3(-1.0, 2.2, 0))
		await _shot(rig, "stoop", ["day"])
	# 4. the upper floors close up: coverings and pieces
	cam.fov = 34.0
	cam.position = Vector3(2.0, 2.2, SIDEWALK_M * 2.0 + ROAD_M - 2.0)
	cam.look_at(Vector3(2.0, 6.5, 0))
	await _shot(rig, "uppers", ["day", "night"])
	cam.fov = 62.0
	# 5. down into an areaway with a stand-in at the bottom
	if area_house >= 0:
		var ap: Vector3 = houses[area_house].position
		cam.position = ap + Vector3(1.0, EYE_H, 3.6)
		cam.look_at(ap + Vector3(1.0, -1.0, 0.3))
		await _shot(rig, "areaway", ["day"])
	quit()
