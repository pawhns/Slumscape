extends SceneTree
## Phase 3A comparison rig: frames the concept panels' shots on a Mercer Flats street and writes a
## sheet with each concept panel (docs/bible/img/final_look.jpg) beside the game's frame.
## Every Look lock task is judged on this sheet. Windowed only:
##   godot -s res://tools/look_compare.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const CONCEPT: String = "res://../docs/bible/img/final_look.jpg"
const OUT: String = "C:/slumscape/docs/screens/look/"
const PANEL := Vector2i(800, 450)
## The street: two points on its centre line (world m), and its curb offset from the centre.
const STREET_A := Vector2(2092.0, 1008.0)
const STREET_B := Vector2(2139.0, 1031.0)
const CURB_M: float = 9.0
const SIDE: float = 1.0 ## which side of the street the sidewalk shots stand on
## name, concept panel's top-left in final_look.jpg, light preset, [across m, along m, eye y, yaw deg, pitch deg]
const SHOTS: Array = [
	["day_street", Vector2i(0, 0), "day", [-3.0, 0.0, 1.7, 0.0, -2.0]],
	["night_street", Vector2i(0, 900), "night", [-3.0, 0.0, 1.7, 0.0, -2.0]],
	["day_close", Vector2i(800, 1350), "day", [11.5, 0.0, 1.75, -12.0, -4.0]],
	["night_close", Vector2i(0, 1350), "night", [11.5, 0.0, 1.75, -12.0, -4.0]],
	["first_person", Vector2i(800, 450), "day", [9.3, 0.0, 1.7, 25.0, -55.0]],
	["curb_close", Vector2i(800, 450), "day", [7.6, 0.0, 0.7, 18.0, -18.0]], # low on the road, along the curb face
	["drain_close", Vector2i(800, 450), "day", [7.4, 7.6, 1.1, 30.0, -38.0]], # a storm drain inlet, about 9 m along this street piece
	["corner_close", Vector2i(800, 450), "day", [6.5, 40.5, 1.7, 45.0, -50.0]], # the X crossing at STREET_B: corner curbs, gutters and joints
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(PANEL * 2)
	DirAccess.make_dir_recursive_absolute(OUT)
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	for c in city.find_children("*", "Node", true, false):
		if c.get_script() and (c.get_script() as Script).resource_path.ends_with("day_night.gd"):
			c.free() # the clock would re-apply its own preset between shots
	await create_timer(2.0).timeout
	var player_cam: Camera3D = (city.get("player") as Node).find_children("*", "Camera3D", true, false)[0]
	city.call("set_flying", true)
	city.set_process_input(false) # the mouse must not turn the camera mid-shot
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	cam.fov = player_cam.fov
	var d: Vector2 = (STREET_B - STREET_A).normalized()
	var n := Vector2(-d.y, d.x) * SIDE
	var concept := Image.load_from_file(ProjectSettings.globalize_path(CONCEPT))
	var sheet := Image.create(PANEL.x * 2, PANEL.y * SHOTS.size(), false, Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		var p: Array = s[3]
		(city.get("rig") as Node).call("apply", load("res://data/tuning/light_%s.tres" % s[2]))
		var at: Vector2 = STREET_A + n * float(p[0]) + d * float(p[1])
		cam.global_position = Vector3(at.x, float(p[2]), at.y)
		var ahead: Vector2 = d.rotated(deg_to_rad(float(p[3])) * SIDE)
		cam.look_at(cam.global_position + Vector3(ahead.x, 0.0, ahead.y))
		cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(p[4])))
		await create_timer(3.0 if i == 0 else 0.5).timeout # first shot waits for chunks to stream in
		var frame: Image = root.get_texture().get_image()
		frame.save_png(OUT + "%s.png" % s[0])
		frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
		frame.convert(Image.FORMAT_RGB8)
		var panel: Image = concept.get_region(Rect2i(s[1], PANEL))
		panel.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(panel, Rect2i(Vector2i.ZERO, PANEL), Vector2i(0, i * PANEL.y))
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(PANEL.x, i * PANEL.y))
	sheet.save_png(OUT + "compare.png")
	print("sheet: ", OUT, "compare.png")
	quit()
