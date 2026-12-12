extends SceneTree
## Close-ups of the door kit's hardware (knobs, levers, deadbolts) and the boarded door's sign, each
## leaf alone under the day light from a three-quarter view at arm's length and square on from 3.6 m.
##   godot -s res://tools/door_hardware_study.gd -- --out=<dir>

const LEAVES: Array[String] = ["door_panel4", "door_brownstone", "door_flush", "door_alu", "door_steel", "door_boarded"]
var _out: String = "res://../docs/screens/buildings/doors/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	rig.apply(load("res://data/tuning/light_day.tres"))
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	cam.make_current()
	for leaf in LEAVES:
		var d: Node3D = (load("res://scenes/doors/%s.tscn" % leaf) as PackedScene).instantiate()
		world.add_child(d)
		# leaf origin at the hinge's bottom street corner, street face toward +Z
		var knob := Vector3(0.89, 0.95, 0.0)
		cam.position = knob + Vector3(0.35, 0.12, 0.5)
		cam.look_at(knob + Vector3(0.0, 0.0, 0.02))
		await create_timer(0.5).timeout
		_save("%s_hardware_day" % leaf)
		cam.position = Vector3(0.49, 1.6, 3.6)
		cam.look_at(Vector3(0.49, 1.1, 0.0))
		await create_timer(0.5).timeout
		_save("%s_front_3m6_day" % leaf)
		cam.position = knob + Vector3(-0.2, 0.1, -0.45)
		cam.look_at(knob + Vector3(0.0, 0.0, -0.05))
		await create_timer(0.5).timeout
		_save("%s_room_side_day" % leaf)
		d.queue_free()
		await process_frame
	quit()


func _save(name: String) -> void:
	var path: String = _out + name + ".png"
	root.get_texture().get_image().save_png(path)
	print("shot: ", path)
