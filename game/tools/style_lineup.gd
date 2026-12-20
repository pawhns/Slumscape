extends SceneTree
## Style lineup audit (developer 2026-12-20, modelling queue item 6): every current model side by side
## on one yard, in the game's own light and print post, so pieces that drift from the Clean PS2 lock
## (10_art_direction.md "Style lock") stand out against their neighbours. Five bays, each with the
## orange 1.8 m stand-in: street props and items, doors and front dressing, furniture, the row house
## kit through HouseAssembler, and the code-built landmarks. Shoots each bay by day and by night and
## prints, per model, LOD0 triangles, material settings and texture sizes.
##   godot -s res://tools/style_lineup.gd -- --out=/abs/dir/

const PROPS: Array[String] = ["prop_ac_unit_a", "prop_bench_a", "prop_dumpster_a", "prop_fence_chainlink_a",
	"prop_hydrant_a", "prop_mailbox_a", "prop_newsbox_a", "prop_pallet_stack_a", "prop_trashcan_a"]
const ITEMS: Array[String] = ["res://assets/models/items/prop_pistol_a.glb", "res://assets/models/items/prop_baggie_a.glb"]
const DOORS: Array[String] = ["door_alu", "door_boarded", "door_brownstone", "door_flush", "door_panel4", "door_steel"]
const DRESSING: Array[String] = ["dress_awning_alu", "dress_awning_canvas", "dress_board_up", "dress_box_fan",
	"dress_buzzer", "dress_flag", "dress_grille", "dress_mailbox_1", "dress_mailbox_2", "dress_mailbox_3",
	"dress_numbers_0", "dress_planter", "dress_sat_dish", "dress_sign_0", "dress_sign_1"]
const FURNITURE: Array[String] = ["furn_sofa_a", "furn_armchair_a", "furn_bed_a", "furn_nightstand_a",
	"furn_nightstand_b", "furn_table_a", "furn_chair_a", "furn_counter_a", "furn_counter_b", "furn_stove_a",
	"furn_fridge_a", "furn_sink_a", "furn_toilet_a", "furn_tub_a", "furn_radiator_a_s05", "furn_radiator_a_s08",
	"furn_radiator_a_s11", "furn_radiator_a_s14"]
const HOUSE_TYPES: Array[String] = ["a", "b", "c", "d", "e"]

var _out: String = "/tmp/lineup/"
var _stats: Array[String] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _stand_in(parent: Node3D, pos: Vector3) -> void:
	_box(parent, Vector3(0.42, 1.8, 0.24), pos + Vector3(0, 0.9, 0), Color(0.95, 0.45, 0.1))


func _place(parent: Node3D, path: String, pos: Vector3, yaw: float = 0.0, scale: float = 1.0) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	_audit(path.get_file().get_basename(), n)
	return n


func _meshes(n: Node, acc: Array) -> Array:
	if n is MeshInstance3D:
		acc.append(n)
	for c in n.get_children():
		_meshes(c, acc)
	return acc


## One line per model: LOD0 triangles (meshes drawn from 0 m), and per material the texture size,
## filter, shading and specular, so a material that breaks the lock (linear filter, specular, a big
## texture) shows next to the rest.
func _audit(name: String, n: Node3D) -> void:
	var tris: int = 0
	var mats: Dictionary = {}
	for mi: MeshInstance3D in _meshes(n, []):
		if mi.mesh == null or mi.visibility_range_begin > 0.0:
			continue
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			tris += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var m: Material = mi.material_override
			if m == null:
				m = mi.get_active_material(s)
			if m == null:
				continue
			var d: String = ""
			if m is BaseMaterial3D:
				var b := m as BaseMaterial3D
				var t: Texture2D = b.albedo_texture
				d = "std %s filt%d diff%d spec%.2f rough%.2f metal%.2f vcol%d" % [
					("%dx%d" % [t.get_width(), t.get_height()]) if t else "notex", b.texture_filter,
					b.diffuse_mode, b.metallic_specular, b.roughness, b.metallic, int(b.vertex_color_use_as_albedo)]
			elif m is ShaderMaterial:
				var sm := m as ShaderMaterial
				var t2: Variant = sm.get_shader_parameter("albedo_tex")
				if t2 == null:
					t2 = sm.get_shader_parameter("atlas")
				d = "shader %s %s" % [sm.shader.resource_path.get_file() if sm.shader else "?",
					("%dx%d" % [(t2 as Texture2D).get_width(), (t2 as Texture2D).get_height()]) if t2 is Texture2D else ""]
			mats[d] = true
	var line: String = "%-28s tris %6d  %s" % [name, tris, " | ".join(mats.keys())]
	_stats.append(line)
	print("model: ", line)


func _shot(rig: LightRig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at)
	for preset: String in ["day", "night"]:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if preset == "night" else 0.0)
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
	_box(world, Vector3(1400, 0.1, 1400), Vector3(0, -0.05, -400), Color(0.42, 0.41, 0.4))
	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.03
	cam.far = 4000.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())

	# bay 1: street props, x 0..18, and the two items on a crate at the end, shown at 4x beside a 1x pair
	var x: float = 0.0
	for p: String in PROPS:
		_place(world, "res://scenes/props/%s.tscn" % p, Vector3(x, 0, 0))
		x += 2.1
	_box(world, Vector3(0.8, 0.9, 0.6), Vector3(x, 0.45, 0), Color(0.36, 0.3, 0.24))
	for i in ITEMS.size():
		_place(world, ITEMS[i], Vector3(x - 0.2 + i * 0.4, 0.9, 0.0))
		_place(world, ITEMS[i], Vector3(x + 1.4 + i * 0.9, 0.0, 0.3), 0.0, 4.0)
	_stand_in(world, Vector3(-1.4, 0, 0))

	# bay 2: doors on a wall and front dressing, x 40..64
	var bx: float = 40.0
	_box(world, Vector3(26, 4.4, 0.3), Vector3(bx + 11.0, 2.2, -0.15), Color(0.6, 0.38, 0.3))
	for i in DOORS.size():
		_place(world, "res://scenes/doors/%s.tscn" % DOORS[i], Vector3(bx + i * 1.6, 0, 0))
	for i in DRESSING.size():
		var row: int = i / 8
		_place(world, "res://scenes/dressing/%s.tscn" % DRESSING[i], Vector3(bx + 10.0 + (i % 8) * 1.6, 0.6 + row * 2.0, 0.0))
	_stand_in(world, Vector3(bx - 1.6, 0, 0.6))

	# bay 3: furniture, x 80..
	var fx: float = 80.0
	var tune := HouseInteriorTuning.new()
	var fx_at: Array[float] = []
	_box(world, Vector3(34, 2.7, 0.12), Vector3(fx + 16.0, 1.35, -0.06), Color(0.8, 0.76, 0.66))
	_box(world, Vector3(34, 0.02, 4.0), Vector3(fx + 16.0, 0.01, 1.9), Color(0.55, 0.42, 0.3))
	for p: String in FURNITURE:
		var n: Node3D = _place(world, "res://scenes/furniture/%s.tscn" % p, Vector3(fx, 0, 0.6))
		if n is FurniturePiece:
			var surf: StringName = (n as FurniturePiece).tint_surface
			var pal: PackedColorArray = {&"fabric": tune.fabric_colors, &"china": tune.china_colors,
				&"dinette": tune.dinette_colors, &"paint": tune.radiator_colors, &"wood": tune.nightstand_colors}.get(surf, PackedColorArray())
			if not pal.is_empty():
				(n as FurniturePiece).set_tint(pal[FURNITURE.find(p) % pal.size()])
		var w: float = 1.0
		for mi: MeshInstance3D in _meshes(n, []):
			if mi.visibility_range_begin == 0.0:
				w = maxf(w, mi.get_aabb().size.x + 0.4)
		n.position.x = fx + w * 0.5
		fx_at.append(fx + w * 0.5)
		fx += w
	_stand_in(world, Vector3(79.2, 0, 1.0))

	# bay 4: one house of each type, 3 floors, through HouseAssembler with its dressing, x 140..
	var hx: float = 140.0
	for i in HOUSE_TYPES.size():
		var spec: Dictionary = {"type": HOUSE_TYPES[i], "floors": 3, "width": 8.5, "dress_seed": 70 + i,
			"district": "MERCER FLATS", "areaway": HOUSE_TYPES[i] in ["a", "d", "e"]}
		if i == 4:
			spec["cornice_type"] = "m"
		var h: Node3D = HouseAssembler.build(spec)
		h.position = Vector3(hx + i * 8.5, 0, 0)
		world.add_child(h)
		_audit("house_" + HOUSE_TYPES[i], h)
	_box(world, Vector3(50, 0.15, 3.5), Vector3(hx + 17.0, -0.075, 3.0), Color(0.55, 0.55, 0.53))
	_stand_in(world, Vector3(hx - 5.5, 0, 2.5))

	# bay 5: code-built landmarks, each alone far to the side, shot from a distance it is seen at
	var marks: Array = [["carver_mill", CarverMill.build(), 95.0, 18.0], ["carver_trust", CarverTrust.build(), 100.0, 36.0],
		["st_brendans", StBrendans.build(), 60.0, 14.0], ["gantry_crane", GantryCrane.build({"seed": 2, "boom": "up"}), 90.0, 28.0],
		["billboard_pole", Billboard.build({"kind": "pole", "face": "seaborne", "back": "sudz_light", "height_m": 10.0, "seed": 9}), 24.0, 7.0]]
	for i in marks.size():
		var lm: Node3D = marks[i][1]
		lm.position = Vector3(-1000.0 - i * 600.0, 0, 0)
		world.add_child(lm)
		_audit(marks[i][0], lm)
		_stand_in(world, lm.position + Vector3(6, 0, 10))

	await create_timer(1.5).timeout
	await _shot(rig, cam, "1_props_a", Vector3(4.2, 1.65, 4.6), Vector3(4.2, 0.6, 0.0), 75.0)
	await _shot(rig, cam, "1_props_b", Vector3(14.7, 1.65, 4.6), Vector3(14.7, 0.6, 0.0), 75.0)
	await _shot(rig, cam, "1_items", Vector3(19.9, 1.5, 1.7), Vector3(19.9, 0.5, 0.1), 50.0)
	await _shot(rig, cam, "2_doors", Vector3(44.0, 1.65, 5.5), Vector3(44.0, 1.2, 0.0), 75.0)
	await _shot(rig, cam, "2_dressing", Vector3(55.6, 1.9, 5.5), Vector3(55.6, 1.6, 0.0), 75.0)
	for k in 3:
		var cx: float = (fx_at[k * 6] + fx_at[k * 6 + 5]) * 0.5
		await _shot(rig, cam, "3_furniture_%d" % k, Vector3(cx, 1.65, 4.2), Vector3(cx, 0.5, 0.0), 75.0)
	# arm's-length finish: the oldest street props beside the newest furniture, same light
	await _shot(rig, cam, "6_close_hydrant", Vector3(8.4 + 0.5, 1.0, 1.1), Vector3(8.4, 0.45, 0.0), 60.0)
	await _shot(rig, cam, "6_close_dumpster", Vector3(4.2 + 0.6, 1.3, 1.9), Vector3(4.2, 0.7, 0.0), 60.0)
	await _shot(rig, cam, "6_close_bench_ac", Vector3(1.0, 1.1, 2.2), Vector3(1.0, 0.45, 0.0), 60.0)
	await _shot(rig, cam, "6_close_fridge_stove", Vector3(fx_at[10] - 0.6, 1.4, 2.4), Vector3(fx_at[10] - 0.6, 0.8, 0.6), 60.0)
	await _shot(rig, cam, "6_close_nightstands", Vector3((fx_at[3] + fx_at[4]) * 0.5, 1.0, 2.0), Vector3((fx_at[3] + fx_at[4]) * 0.5, 0.4, 0.6), 60.0)
	await _shot(rig, cam, "4_houses_rear", Vector3(157.0, 1.65, -36.0), Vector3(157.0, 6.5, -10.0), 70.0)
	await _shot(rig, cam, "4_houses_close", Vector3(150.0, 1.65, 7.0), Vector3(150.0, 3.0, 0.0), 75.0)
	await _shot(rig, cam, "4_houses", Vector3(157.0, 1.65, 24.0), Vector3(157.0, 6.5, 0.0), 70.0)
	for i in marks.size():
		var o: Vector3 = (marks[i][1] as Node3D).position
		await _shot(rig, cam, "5_%s" % marks[i][0], o + Vector3(0.0, 1.65, marks[i][2]), o + Vector3(0.0, marks[i][3], 0.0), 60.0)
	var f := FileAccess.open(_out + "stats.txt", FileAccess.WRITE)
	f.store_string("\n".join(_stats) + "\n")
	quit()
