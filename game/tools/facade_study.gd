extends SceneTree
## Phase 3B pass 3 facade kit study: stands a short row of kit rowhouses on a sidewalk and road,
## each one dressed in a different Mercer Flats wall recipe and floor count, and saves review shots
## by day and night: across the street, three-quarter down the row, and at the stoop from the
## player's eye height (1.6 m). Same light rig and post as prop_study.gd.
##   godot -s res://tools/facade_study.gd -- --kit=bld_mercer_rowhouse_a --out=<dir>
## Untyped where it touches the rig: SceneTree scripts compile before the City autoloads exist.

const SIDEWALK_COLOR := Color("8d8b86")
const ROAD_COLOR := Color("3b3a3a")
const SIDEWALK_M: float = 4.75 ## building line to street line in Mercer (10_art_direction.md, The streets)
const ROAD_M: float = 8.0
const MASS_DEPTH_M: float = 12.0
const GROUND_H: float = 3.5
const UPPER_H: float = 3.2
const W: float = 7.0

## floors, body texture, stone texture, side texture: from WorldBuildTuning.district_wall_recipes
## ("MERCER FLATS"), so the shots show how the kit takes the recipes.
const ROW: Array = [
	[3, "brick_red", "cast_stone", "brick_sooty"],
	[2, "brick_brown", "stucco_rough", "concrete_block"],
	[3, "brick_patched", "cast_stone", "brick_sooty"],
	[3, "brick_sooty", "cast_stone", "brick_sooty"],
]

var _kit: String = "bld_mercer_rowhouse_a"
var _out: String = "res://../docs/screens/buildings/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kit="):
			_kit = a.substr(6)
		elif a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	return m


func _tex(name: String, tile_m: float) -> StandardMaterial3D:
	var m := _flat(Color.WHITE)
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


## Swap one named surface's texture on every mesh under n (the recipe's body or stone).
func _reskin(n: Node, slot: String, tex_name: String) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			for i in mi.get_surface_override_material_count():
				var m: StandardMaterial3D = mi.get_surface_override_material(i) as StandardMaterial3D
				if m and m.resource_name == slot:
					var d: StandardMaterial3D = m.duplicate()
					d.albedo_texture = load("res://assets/textures/%s.png" % tex_name)
					mi.set_surface_override_material(i, d)
		_reskin(c, slot, tex_name)


func _house(parent: Node3D, x: float, spec: Array) -> float:
	var floors: int = spec[0]
	var house := Node3D.new()
	house.position = Vector3(x, 0, 0)
	parent.add_child(house)
	var y: float = 0.0
	var parts: Array = [["ground", GROUND_H]]
	for i in floors - 1:
		parts.append(["upper", UPPER_H])
	parts.append(["cornice", 0.0])
	for p in parts:
		var inst: Node3D = (load("res://scenes/buildings/%s_%s.tscn" % [_kit, p[0]]) as PackedScene).instantiate()
		inst.position.y = y
		house.add_child(inst)
		y += p[1]
	_reskin(house, "body", spec[1])
	_reskin(house, "stone", spec[2])
	# the building mass behind the front (the whitebox stand-in), 2 cm back so the faces don't fight
	_box(house, Vector3(W, y, MASS_DEPTH_M), Vector3(0, y * 0.5, -0.32 - MASS_DEPTH_M * 0.5), _tex(spec[3], 4.0))
	return y


func _shot(rig, name: String) -> void:
	for preset in [["day", "res://data/tuning/light_day.tres"], ["night", "res://data/tuning/light_night.tres"]]:
		rig.apply(load(preset[1]))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s_%s.png" % [_kit, name, preset[0]]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var row_w: float = ROW.size() * W
	var x0: float = -row_w * 0.5 + W * 0.5
	for i in ROW.size():
		_house(world, x0 + i * W, ROW[i])
	# sidewalk (raised 0.15 like the world builder's curbs), road, far sidewalk
	var len_m: float = row_w + 40.0
	_box(world, Vector3(len_m, 0.15, SIDEWALK_M), Vector3(0, -0.075, SIDEWALK_M * 0.5), _tex("sidewalk_slab", 4.0))
	_box(world, Vector3(len_m, 0.15, ROAD_M), Vector3(0, -0.225, SIDEWALK_M + ROAD_M * 0.5), _tex("asphalt_road", 4.0))
	_box(world, Vector3(len_m, 0.15, 4.0), Vector3(0, -0.075, SIDEWALK_M + ROAD_M + 2.0), _tex("sidewalk_slab", 4.0))
	# plain whitebox neighbours at the row ends, so the row doesn't float in the fog
	for s in [-1, 1]:
		_box(world, Vector3(14.0, 7.0, MASS_DEPTH_M), Vector3(s * (row_w * 0.5 + 7.0), 3.5, -MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))

	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	for lx in [x0 + W * 0.5, x0 + W * 2.5]:
		rig.add_streetlight(Vector3(lx, 0, SIDEWALK_M - 0.6))

	var cam := Camera3D.new()
	cam.far = 300.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	# 1. across the street, standing on the far sidewalk
	cam.fov = 60.0
	cam.position = Vector3(0, 1.6, SIDEWALK_M + ROAD_M + 2.0)
	cam.look_at(Vector3(0, 5.0, 0))
	await _shot(rig, "across")
	# 2. three-quarter down the row from the near curb
	cam.position = Vector3(x0 - W * 0.9, 1.6, SIDEWALK_M - 0.4)
	cam.look_at(Vector3(x0 + W * 1.2, 4.5, 0))
	await _shot(rig, "row")
	# 3. at the first house's stoop, player eye height, about 3.5 m off
	cam.fov = 55.0
	cam.position = Vector3(x0 + 0.8, 1.6, 3.9)
	cam.look_at(Vector3(x0 - 1.2, 2.2, 0))
	await _shot(rig, "stoop")
	# 4. looking up at the cornice from the sidewalk
	cam.position = Vector3(x0 + 2.0, 1.6, 4.2)
	cam.look_at(Vector3(x0 + 1.0, 10.0, 0))
	await _shot(rig, "cornice")
	quit()
