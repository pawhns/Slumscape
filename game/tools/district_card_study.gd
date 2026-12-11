extends SceneTree
## District card study: every card in data/ui/district_cards over a Mercer street frame (day cards
## by day, night cards by night), the top of the screen cropped into one sheet:
## docs/screens/look/district_cards.png. Windowed only:
##   godot -s res://tools/district_card_study.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const DIR: String = "res://data/ui/district_cards"
const AT := Vector3(2101.0, 1.7, 1003.0)
const LOOK := Vector3(2139.0, 1.5, 1031.0)
const CROP := Rect2i(360, 0, 1200, 340) ## the top middle of a 1920x1080 frame
const COLS: int = 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	for c in city.find_children("*", "Node", true, false):
		if is_instance_valid(c) and c.get_script() and (c.get_script() as Script).resource_path.get_file() in ["day_night.gd", "rain.gd"]: # fixed light, dry streets
			c.free()
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	cam.global_position = AT
	cam.look_at(LOOK)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view = load("res://scripts/ui/district_card.gd").new()
	layer.add_child(view)
	var names: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".tres"):
			names.append(f.get_basename())
	names.sort()
	var rows: int = int(ceil(names.size() / float(COLS)))
	var sheet := Image.create(CROP.size.x * COLS, CROP.size.y * rows, false, Image.FORMAT_RGB8)
	for i in names.size():
		var night: bool = String(names[i]).ends_with("_night")
		(city.get("rig") as Node).call("apply", load("res://data/tuning/districts/mercer_flats_%s.tres" % ("night" if night else "day")))
		view.play(load(DIR + "/" + names[i] + ".tres"))
		await create_timer(3.0 if i == 0 else 2.0).timeout # every entrance is in by now, none has faded out
		var frame: Image = root.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(frame, CROP, Vector2i((i % COLS) * CROP.size.x, (i / COLS) * CROP.size.y))
	sheet.save_png(OUT + "district_cards.png")
	print("cards: ", names.size())
	quit()
