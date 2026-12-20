extends SceneTree
## Style fix 6a (docs/modelling/style_audit.md, plan step 1): proof shots for the material-only fixes.
## The pistol and baggie at 1x on a crate and at 4x, St. Brendan's date stone and foundation stone,
## and a chain-link fence run square-on from 2, 5, 10 and 20 m plus one oblique view along it, each
## by day and by night. Falls back to the bare glb for the items so it can shoot the "before" too.
##   godot -s res://tools/material_fix_study.gd -- --out=/abs/dir/

const ITEMS: Array[String] = ["prop_pistol_a", "prop_baggie_a"]
const FENCE_AT := Vector3(0.0, 0.0, 40.0)
const CHURCH_AT := Vector3(200.0, 0.0, 0.0)

var _out: String = "/tmp/material_fix/"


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
	mi.material_override = m
	parent.add_child(mi)


func _item(name: String) -> PackedScene:
	var scene: String = "res://scenes/items/%s.tscn" % name
	return load(scene if ResourceLoader.exists(scene) else "res://assets/models/items/%s.glb" % name)


func _shot(rig: LightRig, cam: Camera3D, name: String, pos: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(at)
	for preset: String in ["day", "night"]:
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
	_box(world, Vector3(800, 0.1, 800), Vector3(0, -0.05, 0), Color(0.42, 0.41, 0.4))
	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.03
	cam.far = 2000.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())

	_box(world, Vector3(0.8, 0.9, 0.6), Vector3(0, 0.45, 0), Color(0.36, 0.3, 0.24))
	for i in ITEMS.size():
		var small: Node3D = _item(ITEMS[i]).instantiate()
		small.position = Vector3(-0.2 + i * 0.4, 0.9, 0.0)
		world.add_child(small)
		var big: Node3D = _item(ITEMS[i]).instantiate()
		big.position = Vector3(1.4 + i * 0.9, 0.0, 0.3)
		big.scale = Vector3.ONE * 4.0
		world.add_child(big)

	# a brick-red wall 4 m behind the fence, so the wire is judged against something, not the sky
	_box(world, Vector3(60, 5, 0.3), FENCE_AT + Vector3(0, 2.5, -4.0), Color(0.55, 0.36, 0.3))
	for k in 10:
		var f: Node3D = (load("res://scenes/props/prop_fence_chainlink_a.tscn") as PackedScene).instantiate()
		f.position = FENCE_AT + Vector3((k - 5) * 2.44, 0, 0)
		world.add_child(f)

	var church: Node3D = StBrendans.build()
	church.position = CHURCH_AT
	world.add_child(church)

	await create_timer(1.5).timeout
	await _shot(rig, cam, "items", Vector3(1.0, 1.5, 1.9), Vector3(1.0, 0.5, 0.1), 50.0)
	await _shot(rig, cam, "items_close", Vector3(0.0, 1.25, 0.45), Vector3(0.0, 0.92, 0.0), 50.0)
	var fs: Vector3 = CHURCH_AT + Vector3(4.0, 0.62, StBrendans.TZ0 + 0.03)
	await _shot(rig, cam, "plaque_foundation", fs + Vector3(0.0, 1.0, 1.6), fs, 50.0)
	var ds: Vector3 = CHURCH_AT + Vector3(0.0, 6.35, StBrendans.TZ1 + 0.03)
	await _shot(rig, cam, "plaque_date", Vector3(ds.x, 1.65, ds.z + 9.0), ds, 50.0)
	for d: float in [2.0, 5.0, 10.0, 20.0]:
		await _shot(rig, cam, "fence_%02dm" % int(d), FENCE_AT + Vector3(0, 1.65, d), FENCE_AT + Vector3(0, 1.0, 0), 75.0)
	await _shot(rig, cam, "fence_oblique", FENCE_AT + Vector3(-8.0, 1.65, 3.0), FENCE_AT + Vector3(6.0, 1.0, 0.0), 75.0)
	quit()
