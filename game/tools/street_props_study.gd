extends SceneTree
## Style fix 6b (docs/modelling/style_audit.md, plan step 2): proof shots for the street props repaint
## and the dumpster and bench geometry. Every prop comes in through its scene in scenes/props/, the way
## StreetKit and RouteKit place it, on a sidewalk slab against a brick wall, with the orange 1.8 m
## stand-in. Shots: the row from 3.6 m by day and night; the dumpster and the bench from the front,
## the back and at arm's length; each repainted prop at 1 m; the row from 20 m (LOD1).
##   godot -s res://tools/street_props_study.gd -- --out=/abs/dir/

const ROW: Array[String] = ["prop_hydrant_a", "prop_mailbox_a", "prop_newsbox_a", "prop_trashcan_a",
	"prop_bench_a", "prop_dumpster_a", "prop_pallet_stack_a", "prop_ac_unit_a"]
const GAP_M: float = 0.6

var _out: String = "/tmp/street_props/"
var _at: Dictionary = {}  # prop name -> where it stands


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.metallic_specular = 0.0
	mi.material_override = m
	parent.add_child(mi)


func _width(name: String) -> float:
	return {"prop_dumpster_a": 1.8, "prop_bench_a": 1.42, "prop_pallet_stack_a": 1.2,
		"prop_hydrant_a": 0.52, "prop_ac_unit_a": 0.7}.get(name, 0.6)


func _shot(rig: LightRig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float,
		presets: Array[String] = ["day"]) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at)
	for preset: String in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if preset == "night" else 0.0)
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png(_out + "%s_%s.png" % [name, preset])


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(400, 0.1, 400), Vector3(0, -0.05, 0), Color(0.30, 0.30, 0.31))      # road
	_box(world, Vector3(40, 0.15, 6), Vector3(0, 0.075, -1.0), Color(0.55, 0.54, 0.51))     # sidewalk
	_box(world, Vector3(40, 6, 0.3), Vector3(0, 3.0, -2.2), Color(0.50, 0.33, 0.28))        # brick wall
	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.03
	cam.far = 2000.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())

	var x: float = -6.0
	for name: String in ROW:
		var w: float = _width(name)
		x += w / 2.0
		var p: Node3D = (load("res://scenes/props/%s.tscn" % name) as PackedScene).instantiate()
		p.position = Vector3(x, 0.15, -1.2)
		world.add_child(p)
		_at[name] = p.position
		x += w / 2.0 + GAP_M
	_box(world, Vector3(0.42, 1.8, 0.24), Vector3(x + 0.3, 1.05, -1.2), Color(0.95, 0.45, 0.1))

	await create_timer(1.5).timeout
	var mid := Vector3(0.0, 0.8, -1.2)
	await _shot(rig, cam, "row", Vector3(0.0, 1.65, 4.6), mid + Vector3(0.0, -0.1, 0.0), 75.0, ["day", "night"])
	await _shot(rig, cam, "row_20m", Vector3(0.0, 1.65, 20.0), mid, 40.0)
	var d: Vector3 = _at["prop_dumpster_a"]
	await _shot(rig, cam, "dumpster_34", d + Vector3(2.2, 1.5, 2.9), d + Vector3(0, 0.65, 0), 60.0, ["day", "night"])
	await _shot(rig, cam, "dumpster_close", d + Vector3(1.35, 1.35, 0.55), d + Vector3(0.9, 0.85, -0.2), 60.0)
	await _shot(rig, cam, "dumpster_lid", d + Vector3(-0.3, 2.1, 0.7), d + Vector3(0.0, 1.2, -0.3), 60.0)
	var b: Vector3 = _at["prop_bench_a"]
	await _shot(rig, cam, "bench_34", b + Vector3(-1.6, 1.4, 2.6), b + Vector3(0, 0.5, 0), 60.0)
	await _shot(rig, cam, "bench_close", b + Vector3(0.25, 1.05, 0.75), b + Vector3(0.55, 0.42, 0.0), 60.0)
	for name: String in ["prop_hydrant_a", "prop_mailbox_a", "prop_newsbox_a", "prop_pallet_stack_a", "prop_ac_unit_a"]:
		var p: Vector3 = _at[name]
		await _shot(rig, cam, name.trim_prefix("prop_").trim_suffix("_a") + "_1m", p + Vector3(0.35, 1.1, 1.0),
			p + Vector3(0.0, 0.45, 0.0), 60.0)
	# the bench's ad and the dumpster's back face the wall in the row: turn each and shoot from behind
	for c in world.get_children():
		if c is Node3D and (c.name.begins_with("prop_bench") or c.name.begins_with("prop_dumpster")):
			var at: Vector3 = (c as Node3D).position
			(c as Node3D).rotation_degrees.y = 180.0
			var tag: String = "bench_back" if c.name.begins_with("prop_bench") else "dumpster_back"
			await _shot(rig, cam, tag, at + Vector3(0.8, 1.5, 2.6), at + Vector3(0, 0.65, 0), 60.0, ["day", "night"])
			(c as Node3D).rotation_degrees.y = 0.0
	quit()
