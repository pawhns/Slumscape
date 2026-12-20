extends SceneTree
## Style fix 6c (docs/modelling/style_audit.md, plan step 3): proof shots for the pistol repaint.
## The item scene on a crate from 1 m and 2 m, a near view at arm's length (0.45 m, where the player
## sees it in hand), and a 4x copy square-on so the paint reads texel by texel, by day and by night.
##   godot -s res://tools/pistol_study.gd -- --out=/abs/dir/

var _out: String = "/tmp/pistol_study/"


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
	_box(world, Vector3(80, 0.1, 80), Vector3(0, -0.05, 0), Color(0.42, 0.41, 0.4))
	var cam := Camera3D.new()
	cam.current = true
	cam.near = 0.02
	cam.far = 500.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())

	var scene: PackedScene = load("res://scenes/items/prop_pistol_a.tscn")
	_box(world, Vector3(0.8, 0.9, 0.6), Vector3(0, 0.45, 0), Color(0.36, 0.3, 0.24))
	var gun: Node3D = scene.instantiate()
	gun.position = Vector3(0, 0.9, 0)
	gun.rotation.y = 0.5
	world.add_child(gun)
	var big: Node3D = scene.instantiate()
	big.position = Vector3(3.0, 0.0, 0.0)
	big.scale = Vector3.ONE * 4.0
	world.add_child(big)

	await create_timer(1.5).timeout
	await _shot(rig, cam, "crate_2m", Vector3(0.6, 1.65, 1.9), Vector3(0, 0.92, 0), 50.0)
	await _shot(rig, cam, "crate_1m", Vector3(0.3, 1.5, 0.8), Vector3(0, 0.95, 0), 50.0)
	await _shot(rig, cam, "arm_045m", Vector3(0.1, 1.2, 0.36), Vector3(0, 0.96, 0), 50.0)
	await _shot(rig, cam, "x4_side", Vector3(3.0, 0.3, 1.4), Vector3(3.0, 0.28, 0), 50.0)
	await _shot(rig, cam, "x4_other", Vector3(3.3, 0.55, -1.3), Vector3(3.0, 0.3, 0), 50.0)
	quit()
