extends SceneTree
## Style fix 6d (docs/modelling/style_audit.md, plan step 4): proof shots for the five repainted wall
## textures (plywood_boarded, corrugated_metal, brick_sooty, cast_stone, siding_weathered) on one
## street, run once before the repaint and once after. World fronts go through the city's own material
## (data/world/world_surface.tres) with WorldMeshBuilder's wall colours, the way build_world.gd lays
## them; kit houses go through HouseAssembler. The wall array is stacked here from the PNGs on disk,
## because build_world's strip is only made by a full world build.
##   godot -s res://tools/wall_paint_study.gd -- --out=/abs/dir/
## Untyped where it touches the rig: SceneTree scripts compile before the City autoloads exist.

const SIDEWALK_M: float = 4.75
const ROAD_M: float = 8.0
const DEPTH_M: float = 12.0
const W: float = 7.0
const GAP_M: float = 5.0 ## a vacant lot after the last front, so its side wall shows

## kit house: ["kit", type, floors, body ("" keeps the type's own)]
## world front: ["world", body, base, top, side, floors, boarded]
const ROW: Array = [
	["kit", "a", 3, "brick_sooty"],
	["world", "brick_sooty", "plywood_boarded", "cast_stone", "brick_sooty", 3, true],
	["world", "corrugated_metal", "concrete_block", "corrugated_metal", "corrugated_metal", 2, false],
	["kit", "e", 2, ""],
	["world", "brick_red", "cast_stone", "cast_stone", "brick_sooty", 3, false],
	["kit", "c", 3, ""],
	["world", "clapboard_painted", "clapboard_painted", "siding_weathered", "siding_weathered", 2, false],
]

var _out: String = "/tmp/wall_paint/"
var _tuning: WorldBuildTuning


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _tex(name: String, tile_m: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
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


## The city material with the wall layers read fresh from disk, so a repaint shows without a world build.
func _world_material() -> ShaderMaterial:
	var m: ShaderMaterial = (load("res://data/world/world_surface.tres") as ShaderMaterial).duplicate()
	var images: Array[Image] = []
	for n: String in _tuning.wall_layers:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/%s.png" % n))
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		images.append(img)
	var arr := Texture2DArray.new()
	arr.create_from_images(images)
	m.set_shader_parameter("wall_layers", arr)
	return m


func _layer(name: String) -> int:
	var i: int = _tuning.wall_layers.find(name)
	assert(i >= 0, "not a wall layer: " + name)
	return i


func _world_front(parent: Node3D, x: float, spec: Array, mat: Material) -> void:
	var h: float = _tuning.ground_floor_h + (int(spec[5]) - 1) * _tuning.upper_floor_h + 0.9
	var front: Color = WorldMeshBuilder.wall_color(0.5, _layer(spec[1]), _layer(spec[2]), _layer(spec[3]), spec[6])
	var side: Color = WorldMeshBuilder.wall_color(0.5, _layer(spec[4]), _layer(spec[4]), _layer(spec[4]), false)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WorldMeshBuilder.add_box(st, Vector3(x, h * 0.5, -DEPTH_M * 0.5), Vector3(W, h, DEPTH_M), Basis.IDENTITY, front,
		{0: side, 1: side, WorldMeshBuilder.FACE_NEG_Z: side})
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


func _kit_house(parent: Node3D, x: float, spec: Array) -> void:
	var want: Dictionary = {"kit": "bld_mercer_rowhouse", "type": spec[1], "floors": spec[2], "areaway": false,
		"mirrored": false, "upper_h": 3.2}
	if spec[3] != "":
		want["body"] = spec[3]
	var house: Node3D = HouseAssembler.build(want)
	house.position = Vector3(x, 0, 0)
	parent.add_child(house)


func _shot(rig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float, presets: Array = ["day"]) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at)
	for preset: String in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if preset == "night" else 0.0)
		await create_timer(0.6).timeout
		root.get_texture().get_image().save_png(_out + "%s_%s.png" % [name, preset])
		print("shot: ", name, " ", preset)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_tuning = load("res://data/tuning/world_build.tres")
	var world := Node3D.new()
	root.add_child(world)
	var mat: ShaderMaterial = _world_material()
	var x0: float = -ROW.size() * W * 0.5 + W * 0.5
	var hx: Callable = func(i: int) -> float: return x0 + i * W
	for i in ROW.size():
		if ROW[i][0] == "kit":
			_kit_house(world, hx.call(i), ROW[i])
		else:
			_world_front(world, hx.call(i), ROW[i], mat)
	var len_m: float = ROW.size() * W + 40.0
	_box(world, Vector3(len_m, 0.15, SIDEWALK_M), Vector3(0, -0.075, SIDEWALK_M * 0.5), _tex("sidewalk_slab", 4.0))
	_box(world, Vector3(len_m, 0.15, ROAD_M), Vector3(0, -0.225, SIDEWALK_M + ROAD_M * 0.5), _tex("asphalt_road", 4.0))
	_box(world, Vector3(len_m, 0.15, 4.0), Vector3(0, -0.075, SIDEWALK_M + ROAD_M + 2.0), _tex("sidewalk_slab", 4.0))
	_box(world, Vector3(GAP_M + 12.0, 0.1, DEPTH_M), Vector3(hx.call(ROW.size() - 1) + W * 0.5 + (GAP_M + 12.0) * 0.5, -0.05,
		-DEPTH_M * 0.5), _tex("yard_dirt", 2.0))

	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	for i in [0, 2, 4, 6]:
		rig.add_streetlight(Vector3(hx.call(i) + W * 0.5, 0, SIDEWALK_M - 0.6))
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 400.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.5).timeout

	var far_z: float = SIDEWALK_M + ROAD_M + 2.5
	# the street from the far sidewalk, each half, day and night
	await _shot(rig, cam, "across_left", Vector3(hx.call(1) + W * 0.5, 1.6, far_z), Vector3(hx.call(1) + W * 0.5, 5.0, 0), 62.0, ["day", "night"])
	await _shot(rig, cam, "across_right", Vector3(hx.call(5) - W * 0.5, 1.6, far_z), Vector3(hx.call(5) - W * 0.5, 5.0, 0), 62.0, ["day", "night"])
	# down the row from the near curb, and the whole row from 30 m (mipmaps)
	await _shot(rig, cam, "row", Vector3(hx.call(0) - W, 1.6, SIDEWALK_M - 0.4), Vector3(hx.call(3), 4.5, 0), 62.0)
	await _shot(rig, cam, "row_30m", Vector3(0, 1.7, 30.0), Vector3(0, 5.0, 0), 62.0)
	# each repainted wall at arm's length (about 1.2 m), eye height
	await _shot(rig, cam, "plywood_close", Vector3(hx.call(1) + 0.8, 1.6, 1.3), Vector3(hx.call(1), 1.4, 0), 55.0)
	await _shot(rig, cam, "brick_sooty_close", Vector3(hx.call(1) - 0.6, 1.6, 3.0), Vector3(hx.call(1) - 1.0, 5.0, 0), 55.0)
	await _shot(rig, cam, "corrugated_close", Vector3(hx.call(2) + 0.6, 1.6, 3.0), Vector3(hx.call(2), 4.8, 0), 55.0)
	await _shot(rig, cam, "siding_close", Vector3(hx.call(3) + 2.0, 1.6, 2.8), Vector3(hx.call(3) + 2.0, 5.0, 0), 55.0)
	await _shot(rig, cam, "cast_stone_close", Vector3(hx.call(4) + 0.4, 1.6, 1.3), Vector3(hx.call(4) - 0.6, 1.5, 0), 55.0)
	var side_x: float = hx.call(ROW.size() - 1) + W * 0.5
	await _shot(rig, cam, "siding_side", Vector3(side_x + 2.6, 1.6, 0.5), Vector3(side_x, 2.6, -4.0), 62.0, ["day", "night"])
	quit()
