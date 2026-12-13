extends SceneTree
## Landmarks (developer 2026-12-12: tall monuments to steer by): each built alone on a plain yard
## with the orange 1.8 m stand-in, shot at the foot, from 120 m and from 300 m (past the fog's end:
## what the player sees from Mercer Flats today), day and night.
##   godot -s res://tools/landmark_study.gd -- --out=<dir> --what=crane

var _out: String = "/tmp/landmarks/"
var _what: String = "crane"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--what="):
			_what = a.substr(7)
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


func _shot(rig: LightRig, name: String, presets: Array) -> void:
	for preset: String in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		RenderingServer.global_shader_parameter_set("practical_glow", 1.0 if preset == "night" else 0.0)
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png(_out + "%s_%s_%s.png" % [_what, name, preset])
		print("shot ", name, " ", preset)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(1400, 0.1, 1400), Vector3(0, -0.05, -500), Color(0.42, 0.41, 0.4))
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 55.0
	cam.far = 4000.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	var target := Vector3.ZERO
	var height: float = 40.0
	if _what == "crane":
		_box(world, Vector3(300, 0.1, 200), Vector3(0, -0.2, 140), Color(0.16, 0.22, 0.26))   # the harbour
		for i in 3:
			var c: Node3D = GantryCrane.build({"seed": i + 1, "boom": "up" if i == 1 else "down"})
			c.position = Vector3(-40.0 + i * 40.0, 0, 0)
			world.add_child(c)
		height = 72.0
	elif _what == "casino":
		var site: Node3D = SeaborneSite.build({"slew": 200.0, "front_m": -30.0})
		site.rotation.y = PI
		world.add_child(site)
		height = 66.0
	elif _what == "tower":
		var tw: Node3D = CarverTrust.build()
		tw.rotation.y = PI
		world.add_child(tw)
		height = 65.0
	elif _what == "mill":
		var mill: Node3D = CarverMill.build()
		mill.rotation.y = PI   # its front toward the cameras, which stand at -z
		world.add_child(mill)
		height = 56.0
	elif _what == "church":
		var ch: Node3D = StBrendans.build()
		ch.rotation.y = PI   # its front toward the cameras, which stand at -z
		world.add_child(ch)
		height = 35.0
	if _what == "church":   # the stand-in at the foot of the steps
		_box(world, Vector3(0.42, 1.8, 0.24), Vector3(-1.2, 0.9, -10.8), Color(0.95, 0.45, 0.1))
	else:
		_box(world, Vector3(0.42, 1.8, 0.24), Vector3(6.0, 0.9, -24.0), Color(0.95, 0.45, 0.1))
	if _what == "church":
		await create_timer(1.0).timeout
		await _church_close(rig, cam)
	await create_timer(1.0).timeout
	cam.position = Vector3(14.0, 1.65, -36.0)
	cam.look_at(Vector3(0.0, height * 0.6, 0.0))
	await _shot(rig, "foot", ["day"])
	cam.position = Vector3(-60.0, 1.65, -110.0)
	cam.look_at(Vector3(0.0, height * 0.35, 0.0))
	await _shot(rig, "120m", ["day", "night"])
	cam.position = Vector3(-120.0, 1.65, -280.0)
	cam.look_at(Vector3(0.0, height * 0.3, 0.0))
	await _shot(rig, "300m", ["day"])
	cam.position = Vector3(-200.0, 1.65, -560.0)   # Mercer Flats to the mill or the port: the landmark haze
	cam.look_at(Vector3(0.0, height * 0.3, 0.0))
	await _shot(rig, "600m", ["day", "night"])
	if _what == "casino":   # the countdown board over the hoarding, from across the road
		cam.position = Vector3(10.0, 1.65, -62.0)
		cam.look_at(Vector3(12.0, 7.0, 0.0))
		await _shot(rig, "board", ["day", "night"])
	if _what == "tower":   # the crown sign, from a long lens two blocks off
		cam.position = Vector3(-20.0, 1.65, -90.0)
		cam.fov = 14.0
		cam.look_at(Vector3(0.0, height - 8.0, 0.0))
		await _shot(rig, "crown", ["day", "night"])
	quit()


## St. Brendan's at the player's distances: the steps at eye height, the portal at arm's length,
## the side and back from the yard, the clock and belfry through a long lens.
func _church_close(rig: LightRig, cam: Camera3D) -> void:
	cam.position = Vector3(5.0, 1.65, -18.0)
	cam.look_at(Vector3(0.0, 5.0, -8.0))
	await _shot(rig, "steps", ["day", "night"])
	cam.position = Vector3(0.6, 1.65, -11.6)
	cam.look_at(Vector3(0.0, 3.0, -8.0))
	await _shot(rig, "portal", ["day"])
	cam.position = Vector3(-22.0, 1.65, -14.0)
	cam.look_at(Vector3(-4.0, 7.0, 0.0))
	await _shot(rig, "side", ["day"])
	cam.position = Vector3(14.0, 1.65, 26.0)
	cam.look_at(Vector3(0.0, 8.0, 7.0))
	await _shot(rig, "back", ["day"])
	cam.fov = 18.0
	cam.position = Vector3(6.0, 1.65, -40.0)
	cam.look_at(Vector3(0.0, 21.0, -6.0))
	await _shot(rig, "clock", ["day"])
	cam.fov = 55.0
