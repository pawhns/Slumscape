extends SceneTree
## Frame-time check: boots the city in a window, flies the street route from the motel to Mercer
## Park and back at 20 m/s (a taxi, the streaming worst case) by day and by night, and prints
## average, 1% low and worst frame. Run windowed: godot -s res://tools/frame_time.gd

const ROUTE: Array[Vector3] = [Vector3(2160, 1.7, 640), Vector3(2160, 1.7, 840), Vector3(2065, 1.7, 935),
	Vector3(1990, 1.7, 1053), Vector3(2065, 1.7, 935), Vector3(2160, 1.7, 840), Vector3(2160, 1.7, 640)]
const SPEED: float = 20.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED) # else the average just reads the 60 fps cap
	Engine.max_fps = 0
	DisplayServer.window_set_size(Vector2i(3840, 2160) if OS.get_cmdline_user_args().has("--4k") else Vector2i(1920, 1080))
	# Untyped: a -s script compiles before the autoloads that City uses exist.
	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	city.call("set_flying", true)
	var cam: Node3D = city.get("fly_cam")
	for night: bool in [false, true]:
		(city.get("rig") as Node).call("apply", load("res://data/tuning/light_night.tres" if night else "res://data/tuning/light_day.tres"))
		cam.global_position = ROUTE[0]
		await create_timer(3.0).timeout # initial load, behind a boot screen in the game
		var frames := PackedFloat32Array()
		var t: int = Time.get_ticks_usec()
		for i in range(1, ROUTE.size()):
			while cam.global_position.distance_to(ROUTE[i]) > 0.5:
				await process_frame
				var now: int = Time.get_ticks_usec()
				var dt: float = (now - t) / 1e6
				t = now
				frames.append(dt)
				cam.global_position = cam.global_position.move_toward(ROUTE[i], SPEED * minf(dt, 0.1))
				cam.look_at(ROUTE[i] + Vector3(0, 0.0, 0.01))
		_report("night" if night else "day", frames)
	quit()


func _report(label: String, frames: PackedFloat32Array) -> void:
	var sorted: Array = Array(frames)
	sorted.sort()
	var avg: float = 0.0
	for f: float in frames:
		avg += f
	avg /= frames.size()
	var low: float = sorted[int(sorted.size() * 0.99)]
	print("viewport %s" % root.get_visible_rect().size)
	print("FRAME %s: %d frames, avg %.1f ms (%.0f fps), 1%% low %.1f ms, worst %.1f ms" %
		[label, frames.size(), avg * 1000.0, 1.0 / avg, low * 1000.0, sorted.back() * 1000.0])
