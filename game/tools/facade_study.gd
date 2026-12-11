extends SceneTree
## Phase 3B pass 3 facade kit study: stands a row of kit rowhouses on a sidewalk and road, mixing
## the five types, floor counts, Mercer wall recipes, door and trim paint, mirrored fronts and
## walk-down areaways (the sidewalk is left out over each pit), and saves review shots by day and
## night. Same light rig and post as prop_study.gd.
##   godot -s res://tools/facade_study.gd -- --out=<dir>
## Untyped where it touches the rig: SceneTree scripts compile before the City autoloads exist.

const KIT: String = "bld_mercer_rowhouse"
const SIDEWALK_M: float = 4.75 ## building line to street line in Mercer (10_art_direction.md, The streets)
const ROAD_M: float = 8.0
const MASS_DEPTH_M: float = 12.0
const GROUND_H: float = 3.5
const UPPER_H: float = 3.2
const W: float = 7.0
const AREA := Rect2(-1.1, 0.0, 4.3, 1.25) ## areaway pit in house space: x from -1.1, 1.25 m out (rowhouse_kit.py AREA)

## Paint the study picks from, the way a block's owners would have.
const DOORS: Array = [Color(0.45, 0.75, 0.5), Color(0.38, 0.38, 0.4), Color(1.25, 0.62, 0.52), Color(0.55, 0.7, 1.1),
	Color(1.0, 1.0, 1.0)]
const CORNICES: Array = [Color(1, 1, 1), Color(0.72, 0.62, 0.55), Color(0.55, 0.55, 0.6), Color(1.15, 1.1, 1.0)]
const TRIMS: Array = [Color(1, 1, 1), Color(0.78, 0.88, 0.76), Color(0.85, 0.74, 0.62), Color(0.62, 0.62, 0.62)]

## type, floors, body texture, stone texture ("" keeps the type's own), areaway, mirrored, door, trim
const ROW: Array = [
	["a", 3, "brick_red", "", false, false, 0, 0],
	["c", 4, "brick_buff", "", false, true, 1, 1],
	["b", 3, "", "", false, false, 2, 0],
	["d", 2, "brick_painted", "", true, false, 4, 3],
	["a", 3, "brick_sooty", "", true, true, 2, 2],
	["e", 2, "", "", false, false, 3, 0],
	["c", 3, "brick_brown", "", false, false, 0, 0],
	["b", 4, "", "", false, true, 1, 1],
]

var _out: String = "res://../docs/screens/buildings/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a == "--no-lod":   # full detail at every distance, to compare against the generated LODs
			root.mesh_lod_threshold = 0.0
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


func _house(parent: Node3D, x: float, spec: Array) -> Node3D:
	var want: Dictionary = {"kit": KIT, "type": spec[0], "floors": spec[1], "areaway": spec[4], "mirrored": spec[5],
		"upper_h": UPPER_H, "door": DOORS[spec[6]], "window": TRIMS[spec[7]],
		"cornice": CORNICES[(spec[6] + spec[7]) % CORNICES.size()]}
	if spec[2] != "":
		want["body"] = spec[2]
	if spec[3] != "":
		want["stone"] = spec[3]
	var house: Node3D = HouseAssembler.build(want)
	house.position = Vector3(x, 0, 0)
	parent.add_child(house)
	var y: float = float(house.get_meta("top_y"))   # the ground floor is 3.5 to 4.0 m by stoop
	# the building mass behind the front (the whitebox stand-in), set back behind the facade's 0.3 m
	# wall so the window and door recesses stay open
	_box(house, Vector3(W, y, MASS_DEPTH_M), Vector3(0, y * 0.5, -0.32 - MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))
	return house


## The near sidewalk in strips, leaving each areaway's pit open.
func _sidewalk(world: Node3D, x0: float, len_m: float, mat: Material) -> void:
	var pits: Array = []
	for i in ROW.size():
		if ROW[i][4]:
			var hx: float = x0 + i * W
			var a: float = AREA.position.x
			var b: float = AREA.position.x + AREA.size.x
			if ROW[i][5]:
				var t: float = a
				a = -b
				b = -t
			pits.append(Vector2(hx + a, hx + b))
	var d: float = AREA.size.y
	_box(world, Vector3(len_m, 0.15, SIDEWALK_M - d), Vector3(0, -0.075, d + (SIDEWALK_M - d) * 0.5), mat)
	var cur: float = -len_m * 0.5
	for p in pits:
		_box(world, Vector3(p.x - cur, 0.15, d), Vector3((cur + p.x) * 0.5, -0.075, d * 0.5), mat)
		cur = p.y
	_box(world, Vector3(len_m * 0.5 - cur, 0.15, d), Vector3((cur + len_m * 0.5) * 0.5, -0.075, d * 0.5), mat)


func _shot(rig, name: String) -> void:
	for preset in [["day", "res://data/tuning/light_day.tres"], ["night", "res://data/tuning/light_night.tres"]]:
		rig.apply(load(preset[1]))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s_%s.png" % [KIT, name, preset[0]]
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
	var len_m: float = row_w + 40.0
	_sidewalk(world, x0, len_m, _tex("sidewalk_slab", 4.0))
	_box(world, Vector3(len_m, 0.15, ROAD_M), Vector3(0, -0.225, SIDEWALK_M + ROAD_M * 0.5), _tex("asphalt_road", 4.0))
	_box(world, Vector3(len_m, 0.15, 4.0), Vector3(0, -0.075, SIDEWALK_M + ROAD_M + 2.0), _tex("sidewalk_slab", 4.0))
	for s in [-1, 1]:
		_box(world, Vector3(14.0, 7.0, MASS_DEPTH_M), Vector3(s * (row_w * 0.5 + 7.0), 3.5, -MASS_DEPTH_M * 0.5), _tex("brick_sooty", 4.0))

	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	for i in [0, 2, 4, 6]:
		rig.add_streetlight(Vector3(x0 + i * W + W * 0.5, 0, SIDEWALK_M - 0.6))

	var cam := Camera3D.new()
	cam.far = 300.0
	cam.current = true
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout

	var hx: Callable = func(i: int) -> float: return x0 + i * W
	cam.fov = 62.0
	# 1-2. across the street, standing on the far sidewalk, each half of the row
	cam.position = Vector3(hx.call(1) + W * 0.5, 1.6, SIDEWALK_M + ROAD_M + 2.5)
	cam.look_at(Vector3(hx.call(1) + W * 0.5, 5.5, 0))
	await _shot(rig, "across_left")
	cam.position = Vector3(hx.call(5) + W * 0.5, 1.6, SIDEWALK_M + ROAD_M + 2.5)
	cam.look_at(Vector3(hx.call(5) + W * 0.5, 5.5, 0))
	await _shot(rig, "across_right")
	# 3. down the row from the near curb
	cam.position = Vector3(hx.call(0) - W * 0.9, 1.6, SIDEWALK_M - 0.4)
	cam.look_at(Vector3(hx.call(2), 4.5, 0))
	await _shot(rig, "row")
	# 4. the walk-down at house 4, standing on the landing inside the gate, looking down the flight
	cam.fov = 58.0
	cam.position = Vector3(hx.call(3) + 2.8, 1.7, 0.85)
	cam.look_at(Vector3(hx.call(3) + 0.3, -2.0, 0.75))
	await _shot(rig, "areaway")
	# 5. the bay-front at house 2, three-quarter from the curb
	cam.position = Vector3(hx.call(1) + 4.5, 1.6, 4.3)
	cam.look_at(Vector3(hx.call(1) - 0.6, 4.0, 0))
	await _shot(rig, "bay")
	# 6. the brownstone entrance at house 3, from the foot of its stoop
	cam.position = Vector3(hx.call(2) + 0.2, 1.6, 4.0)
	cam.look_at(Vector3(hx.call(2) - 2.2, 2.4, 0))
	await _shot(rig, "brownstone_entry")
	# 7. the frame house and the altered front, eye height
	cam.position = Vector3(hx.call(4) + 3.0, 1.6, 4.4)
	cam.look_at(Vector3(hx.call(5) + 0.5, 2.6, 0))
	await _shot(rig, "frame_house")
	# 8. close on the brick: normal-mapped courses
	cam.fov = 40.0
	cam.position = Vector3(hx.call(0) + 1.2, 1.6, 1.6)
	cam.look_at(Vector3(hx.call(0) + 0.3, 2.0, 0))
	await _shot(rig, "brick_close")
	# 9. the same spot on a mirrored house (5): the brick must be lit the same way round
	cam.position = Vector3(hx.call(4) - 1.2, 1.6, 1.6)
	cam.look_at(Vector3(hx.call(4) - 0.3, 2.0, 0))
	await _shot(rig, "brick_close_mirrored")
	quit()
