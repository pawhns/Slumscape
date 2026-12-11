extends SceneTree
## A Mercer Flats street as the world builder will place it: two facing rows of mixed-width fronts on a 112 m run, each
## front's wall recipe rolled from WorldBuildTuning.district_wall_recipes and its house picked by
## RowhousePicker, assembled by HouseAssembler. Prints how varied the rows are and saves shots, to
## judge whether a street reads as one house copied.
##   godot -s res://tools/variety_study.gd -- --out=<dir> [--seed=N] [--district="MERCER FLATS"]
## Untyped where it touches the rig: SceneTree scripts compile before the City autoloads exist.

const SIDEWALK_M: float = 4.75
const ROAD_M: float = 8.0
const MASS_DEPTH_M: float = 12.0
const W: float = 7.0
const GROUND_H: float = 3.5
const RUN_M: float = 112.0 ## each row's lot run: about 16 fronts of 7 m, split into mixed widths

var _out: String = "res://../docs/screens/buildings/variety/"
var _seed: int = 7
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


func _tex(name: String, tile_m: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic_specular = 0.0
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


## Same roll as build_world.gd _pick_recipe.
func _recipe(list: Array, roll: float) -> Dictionary:
	var total: float = 0.0
	for r: Dictionary in list:
		total += float(r.get("w", 1))
	var t: float = roll * total
	for r: Dictionary in list:
		t -= float(r.get("w", 1))
		if t < 0.0:
			return r
	return list[-1]


## One row along +x, its fronts facing the row's local +z, with the sidewalk cut over each pit.
func _row(world: Node3D, specs: Array[Dictionary], xf: Transform3D, walk: Material) -> Array[float]:
	var centres: Array[float] = []
	var row := Node3D.new()
	row.transform = xf
	world.add_child(row)
	var cur_x: float = -RUN_M * 0.5
	var pits: Array = []
	for i in specs.size():
		var spec: Dictionary = specs[i].duplicate()
		spec["ground_h"] = GROUND_H
		var mw: float = float(spec["width"])
		var fw: float = mw * float(spec["stretch"])
		var cx: float = cur_x + fw * 0.5
		cur_x += fw
		centres.append(cx)
		var h: Node3D = HouseAssembler.build(spec)
		h.position = Vector3(cx, 0, 0)
		row.add_child(h)
		var y: float = GROUND_H + float(spec["upper_h"]) * (int(spec["floors"]) - 1) + float(spec.get("attic_h", 0.0))
		_box(h, Vector3(fw, y, MASS_DEPTH_M), Vector3(0, y * 0.5, -0.32 - MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))
		if spec["areaway"]:
			# rowhouse_kit.py set_width: AREA x from the door bay + 1.1 to 0.3 short of the party wall
			var a: float = (-mw * 0.5 + 2.4) * float(spec["stretch"])
			var b: float = (mw * 0.5 - 0.3) * float(spec["stretch"])
			if spec["mirrored"]:
				var t: float = a
				a = -b
				b = -t
			pits.append(Vector2(cx + a, cx + b))
	var len_m: float = RUN_M + 30.0
	var d: float = 1.25
	_box(row, Vector3(len_m, 0.15, SIDEWALK_M - d), Vector3(0, -0.075, d + (SIDEWALK_M - d) * 0.5), walk)
	var cur: float = -len_m * 0.5
	for p in pits:
		_box(row, Vector3(p.x - cur, 0.15, d), Vector3((cur + p.x) * 0.5, -0.075, d * 0.5), walk)
		cur = p.y
	_box(row, Vector3(len_m * 0.5 - cur, 0.15, d), Vector3((cur + len_m * 0.5) * 0.5, -0.075, d * 0.5), walk)
	return centres


func _report(name: String, specs: Array[Dictionary]) -> void:
	var keys: Dictionary = {}
	var types: Dictionary = {}
	var repeats: int = 0
	for i in specs.size():
		var k: String = RowhousePicker.silhouette_key(specs[i])
		keys[k] = true
		types[specs[i]["type"]] = int(types.get(specs[i]["type"], 0)) + 1
		if i > 0 and k == RowhousePicker.silhouette_key(specs[i - 1]):
			repeats += 1
	print("%s: %d fronts, %d different silhouettes, %d next-door repeats, types %s" % [name, specs.size(), keys.size(), repeats, types])
	for s in specs:
		print("  %s  %.2f m  upper %.2f  attic %.2f  cornice x%.2f  roof %d  body %s" % [RowhousePicker.silhouette_key(s),
			float(s["width"]) * float(s["stretch"]), s["upper_h"], s.get("attic_h", 0.0), s["cornice_scale"], s["roof"], s["body"]])


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "variety_%s_%s.png" % [name, preset]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var wt: WorldBuildTuning = load("res://data/tuning/world_build.tres")
	var recipes: Array = wt.district_wall_recipes.get(_district, [])
	var fr: Vector2i = wt.default_floor_ranges.get(_district, Vector2i(2, 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var rows: Array = []
	for r in 2:
		var widths: Array[float] = RowhousePicker.split_run(RUN_M, _seed * 17 + r)
		var picked: Array = []
		for i in widths.size():
			picked.append(_recipe(recipes, rng.randf()))
		var specs: Array[Dictionary] = RowhousePicker.pick_row(picked, [], _seed * 31 + r, fr, widths)
		_report("row %d" % r, specs)
		rows.append(specs)

	var world := Node3D.new()
	root.add_child(world)
	var walk: Material = _tex("sidewalk_slab", 4.0)
	var across: float = SIDEWALK_M * 2.0 + ROAD_M
	var centres: Array[float] = _row(world, rows[0], Transform3D.IDENTITY, walk)
	_row(world, rows[1], Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, across)), walk)
	_box(world, Vector3(RUN_M + 30.0, 0.15, ROAD_M), Vector3(0, -0.225, SIDEWALK_M + ROAD_M * 0.5), _tex("asphalt_road", 4.0))

	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	for i in range(-7, 8, 2):
		rig.add_streetlight(Vector3(i * W, 0, SIDEWALK_M - 0.6))
		rig.add_streetlight(Vector3((i + 1) * W, 0, SIDEWALK_M + ROAD_M + 0.6))

	var cam := Camera3D.new()
	cam.far = 300.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	cam.fov = 70.0
	# 1-3. the north row from across the street, left, middle and right
	for k in 3:
		var x: float = (k - 1) * 5.5 * W
		cam.position = Vector3(x, 1.6, across - 1.5)
		cam.look_at(Vector3(x, 5.0, 0))
		await _shot(rig, "north_%d" % k, ["day"])
	# 4. down the middle of the street, both rows, by day and night
	cam.position = Vector3(-RUN_M * 0.5 - 4.0, 1.7, across * 0.5)
	cam.look_at(Vector3(0, 3.0, across * 0.5))
	await _shot(rig, "street", ["day", "night"])
	# 5. the first mansard and the first 10 m four-bay front on the north row, three-quarter from the curb
	for want in [["mansard", "cornice_type", "m"], ["wide", "width", 10.0]]:
		for i in rows[0].size():
			if rows[0][i].get(want[1]) == want[2]:
				cam.position = Vector3(centres[i] + 6.0, 1.7, SIDEWALK_M + 1.0)
				cam.look_at(Vector3(centres[i], 6.0, 0))
				await _shot(rig, want[0], ["day"])
				break
	# 6. the south row from the north sidewalk
	cam.position = Vector3(0, 1.6, 1.5)
	cam.look_at(Vector3(0, 5.0, across))
	await _shot(rig, "south", ["day"])
	quit()
