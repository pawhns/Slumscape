extends SceneTree
## Renders style_corner day/night at 1080p and 4K and prints average frame time.
## Windowed only (headless does not render):
##   godot -s res://tools/style_shots.gd -- out=C:/slumscape/docs/screens/style_test/
## Frame times are for the machine it runs on, not target hardware.

const SETTLE_FRAMES: int = 12  # SSAO, shadows and the post pass need a few frames
const TIMED_FRAMES: int = 120
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(3840, 2160)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # else every number reads 16.67 ms
	Engine.max_fps = 0
	var out: String = "C:/slumscape/docs/screens/style_test/"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var scene: StyleCorner = (load("res://scenes/test/style_corner.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for size in SIZES:
		root.size = size
		root.get_window().size = size
		for night in [false, true]:
			scene.set_night(night)
			for i in SETTLE_FRAMES:
				await process_frame
			var t0: int = Time.get_ticks_usec()
			for i in TIMED_FRAMES:
				await process_frame
			var avg_ms: float = (Time.get_ticks_usec() - t0) / 1000.0 / TIMED_FRAMES
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var tag: String = "%s_%dp" % ["night" if night else "day", size.y]
			img.save_png("%s/style_%s.png" % [out, tag])
			print("%s %s avg frame %.2f ms (%.0f fps) [this machine, not target hardware]" % [tag, img.get_size(), avg_ms, 1000.0 / avg_ms])
	quit()
