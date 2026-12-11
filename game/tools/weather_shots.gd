extends SceneTree
## Weather study (10_art_direction.md, Weather): one Mercer street in every weather (rows) at
## day, dusk and night (columns), through the game's own DayNight and Rain. Writes
## docs/screens/look/weather_study.png, a storm drain close-up sheet (weather_drain.png), and one
## full frame per panel. Windowed only:
##   godot -s res://tools/weather_shots.gd
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const PANEL := Vector2i(640, 360)
const WEATHERS: Array = [["rain", 0, 1.0], ["downpour", 1, 1.0], ["drizzle", 2, 1.0], ["clear_hazy", 3, 1.0], ["clear_golden", 3, 0.0]]
const TIMES: Array = [["day", 13 * 60], ["dusk", 19 * 60 + 30], ["night", 23 * 60]]
const AT := Vector3(2101.0, 1.7, 1003.0)
const LOOK := Vector3(2139.0, 1.5, 1031.0)
## The storm drain about 9 m along look_compare's street, from the curb: running water and the grate.
const STREET_A := Vector2(2092.0, 1008.0)
const STREET_B := Vector2(2139.0, 1031.0)
const DRAIN_SHOTS: Array = [["rain_day", 0, 13 * 60], ["rain_night", 0, 23 * 60], ["downpour_night", 1, 23 * 60]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var clock: Node = root.get_node("GameClock")
	var world: Node = root.get_node("World")
	var events: Node = root.get_node("Events")
	clock.set("paused", true)
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	cam.global_position = AT
	cam.look_at(LOOK)
	var day0: int = int(clock.get("total_minutes")) / 1440 * 1440
	var sheet := Image.create(PANEL.x * TIMES.size(), PANEL.y * WEATHERS.size(), false, Image.FORMAT_RGB8)
	for i in (0 if "--drain-only" in OS.get_cmdline_user_args() else WEATHERS.size()):
		world.get("sim").weather.call("force", WEATHERS[i][1], WEATHERS[i][2])
		for j in TIMES.size():
			clock.set("total_minutes", day0 + int(TIMES[j][1]))
			events.emit_signal("weather_changed", StringName(WEATHERS[i][0]))
			await create_timer(4.0 if i == 0 and j == 0 else 1.5).timeout
			var frame: Image = root.get_texture().get_image()
			frame.save_png(OUT + "weather_%s_%s.png" % [WEATHERS[i][0], TIMES[j][0]])
			frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(j * PANEL.x, i * PANEL.y))
	if not "--drain-only" in OS.get_cmdline_user_args():
		sheet.save_png(OUT + "weather_study.png")
	var d: Vector2 = (STREET_B - STREET_A).normalized()
	var at: Vector2 = STREET_A + Vector2(-d.y, d.x) * 6.6 + d * 5.5
	cam.global_position = Vector3(at.x, 0.95, at.y)
	cam.look_at(cam.global_position + Vector3(d.x, 0.0, d.y))
	cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(-32.0))
	var drains := Image.create(PANEL.x * DRAIN_SHOTS.size(), PANEL.y, false, Image.FORMAT_RGB8)
	for j in DRAIN_SHOTS.size():
		world.get("sim").weather.call("force", DRAIN_SHOTS[j][1], 1.0)
		clock.set("total_minutes", day0 + int(DRAIN_SHOTS[j][2]))
		events.emit_signal("weather_changed", &"rain")
		await create_timer(2.0).timeout
		var frame: Image = root.get_texture().get_image()
		frame.save_png(OUT + "weather_drain_%s.png" % DRAIN_SHOTS[j][0])
		frame.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_LANCZOS)
		frame.convert(Image.FORMAT_RGB8)
		drains.blit_rect(frame, Rect2i(Vector2i.ZERO, PANEL), Vector2i(j * PANEL.x, 0))
	drains.save_png(OUT + "weather_drain.png")
	quit()
