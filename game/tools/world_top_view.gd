extends SceneTree
## Loads every generated base chunk under an orthographic top-down camera and saves a PNG,
## plus the matching crop of the base map image, so a human (or Claude with the Read tool) can
## eyeball alignment. Windowed, not headless (needs the renderer): godot -s res://tools/world_top_view.gd

const MAP_DIR: String = "C:/slumscape/design/map/"
const OUT_DIR: String = "C:/slumscape/docs/screens/phase3/"


func _initialize() -> void:
	await self.process_frame
	await self.process_frame
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	var cs: float = index.chunk_size_m
	var nx: int = 0
	var nz: int = 0
	for c in index.chunks:
		nx = maxi(nx, int(c.ix) + 1)
		nz = maxi(nz, int(c.iz) + 1)
	var width_m: float = nx * cs
	var height_m: float = nz * cs

	var world := Node3D.new()
	self.root.add_child(world)
	for c in index.chunks:
		var scene: PackedScene = load(c.scene)
		if scene:
			world.add_child(scene.instantiate())

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -30, 0)
	sun.light_energy = 1.0
	world.add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#4a7a8c")
	env_node.environment = env
	world.add_child(env_node)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = height_m
	cam.near = 1.0
	cam.far = 2000.0
	cam.position = Vector3(width_m / 2.0, 500.0, height_m / 2.0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	world.add_child(cam)
	cam.current = true

	var win: Window = self.root
	win.size = Vector2i(roundi(1200.0 * width_m / height_m), 1200)

	await self.process_frame
	await self.process_frame
	await RenderingServer.frame_post_draw

	var img: Image = win.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	img.save_png(OUT_DIR + "whitebox_top.png")

	# matching crop of the base map, for a side-by-side check
	var base := Image.new()
	base.load(MAP_DIR + "port_carver_v2_base.webp")
	var m_per_px: float = 1.5
	var ox: float = index.world_offset.x
	var oz: float = index.world_offset.z
	var px0: int = int(ox / m_per_px)
	var py0: int = int(oz / m_per_px)
	var pw: int = int(width_m / m_per_px)
	var ph: int = int(height_m / m_per_px)
	var crop: Image = base.get_region(Rect2i(px0, py0, pw, ph))
	crop.save_png(OUT_DIR + "base_crop.png")

	# side by side: scale the base crop to the render's width, stack on top
	var render_w: int = img.get_width()
	var render_h: int = img.get_height()
	crop.resize(render_w, render_h)
	var combo := Image.create(render_w, render_h * 2, false, Image.FORMAT_RGB8)
	combo.blit_rect(crop, Rect2i(0, 0, render_w, render_h), Vector2i(0, 0))
	combo.blit_rect(img, Rect2i(0, 0, render_w, render_h), Vector2i(0, render_h))
	combo.save_png(OUT_DIR + "overlay_check.png")

	print("saved ", OUT_DIR, "whitebox_top.png, base_crop.png, overlay_check.png")
	quit()
