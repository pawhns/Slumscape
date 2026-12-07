extends Node3D
# Renders the prototype street in Godot with the Slumscape look and saves PNGs, then quits.
# Args after --: shots=street_day,lineup_day,... out=/abs/path

var shots := {
	"street_day":  {"glb": "street_day",  "night": false, "pos": Vector3(-3.2, 1.7, 9), "look": Vector3(-1.0, 2.6, -30)},
	"lineup_day":  {"glb": "street_day",  "night": false, "pos": Vector3(-5.05, 1.5, -12.725), "look": Vector3(-8.5, 1.0, -13.025)},
	"close_day":   {"glb": "street_day",  "night": false, "pos": Vector3(-6.6, 1.62, -12.2), "look": Vector3(-8.5, 1.35, -12.75)},
	"street_night":{"glb": "street_night","night": true,  "pos": Vector3(-3.2, 1.7, 9), "look": Vector3(-1.0, 2.6, -30)},
	"lineup_night":{"glb": "street_night","night": true,  "pos": Vector3(-5.05, 1.5, -12.725), "look": Vector3(-8.5, 1.0, -13.025)},
	"raw_day":     {"glb": "street_day",  "night": false, "pos": Vector3(-3.2, 1.7, 9), "look": Vector3(-1.0, 2.6, -30), "raw": true},
}
var out_dir := "/tmp"
var skin_shader: Shader = preload("res://shaders/skin.gdshader")
var post_shader: Shader = preload("res://shaders/print_run_post.gdshader")

func _ready() -> void:
	var want: PackedStringArray = shots.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): want = a.substr(6).split(",")
		if a.begins_with("out="): out_dir = a.substr(4)
	for name in want:
		await _shot(name, shots[name])
	get_tree().quit()

func _shot(name: String, s: Dictionary) -> void:
	var root := Node3D.new(); add_child(root)
	var scene: Node3D = (load("res://assets/%s.glb" % s.glb) as PackedScene).instantiate()
	root.add_child(scene)
	_prepare_materials(scene)
	_lights(root, s.night)
	var cam := Camera3D.new(); cam.fov = 60.0; cam.near = 0.1; cam.far = 400.0
	root.add_child(cam); cam.global_position = s.pos; cam.look_at(s.look)
	cam.current = true
	if not s.get("raw", false):
		var quad := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); quad.mesh = qm
		var mat := ShaderMaterial.new(); mat.shader = post_shader; quad.material_override = mat
		quad.extra_cull_margin = 16384.0; cam.add_child(quad)
	for i in 8: await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/godot_%s.png" % [out_dir, name])
	print("saved ", name)
	root.queue_free(); await get_tree().process_frame

func _prepare_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var bm := m as BaseMaterial3D
				bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS   # PS2-crisp texels
				bm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				bm.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
				if mi.name.begins_with("SKIN_"):
					var sm := ShaderMaterial.new(); sm.shader = skin_shader
					sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
					sm.set_shader_parameter("alpha_cut", 0.45 if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
					mi.set_surface_override_material(i, sm)
				else:
					bm.roughness = 1.0
	for c in n.get_children(): _prepare_materials(c)

func _lights(root: Node3D, night: bool) -> void:
	var env := Environment.new()
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.ssao_enabled = true; env.ssao_radius = 0.8; env.ssao_intensity = 1.2; env.ssao_detail = 0.0
	env.fog_enabled = true
	if not night:
		env.background_mode = Environment.BG_COLOR; env.background_color = Color("b4c2d2")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("a8bcd4"); env.ambient_light_energy = 0.75
		env.fog_light_color = Color("c9b49a"); env.fog_depth_begin = 35.0; env.fog_depth_end = 160.0; env.fog_depth_curve = 1.4
		var sun := DirectionalLight3D.new(); root.add_child(sun)
		sun.light_color = Color("ffb870"); sun.light_energy = 1.9; sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 90.0
		sun.look_at_from_position(Vector3(30, 16, -8), Vector3.ZERO)
		var fill := DirectionalLight3D.new(); root.add_child(fill)
		fill.light_color = Color("6f8fc0"); fill.light_energy = 0.35
		fill.look_at_from_position(Vector3(-20, 10, 20), Vector3.ZERO)
	else:
		env.background_mode = Environment.BG_COLOR; env.background_color = Color("05050a")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("3a4468"); env.ambient_light_energy = 0.45
		env.fog_light_color = Color("05050a"); env.fog_depth_begin = 20.0; env.fog_depth_end = 110.0
		env.glow_enabled = true; env.glow_intensity = 0.6; env.glow_hdr_threshold = 1.2
		for z in range(100, -170, -16):        # sodium streetlights both sides
			for x in [-7.6, 7.6]:
				var o := SpotLight3D.new(); root.add_child(o)      # sodium cobra-head: a hard pool under each lamp
				o.position = Vector3(x, 5.6, z); o.rotation_degrees = Vector3(-90, 0, 0)
				o.light_color = Color("ffa04a"); o.light_energy = 14.0; o.spot_range = 14.0; o.spot_angle = 58.0; o.spot_attenuation = 0.8
				o.shadow_enabled = abs(z) < 40
		var shop := OmniLight3D.new(); root.add_child(shop)
		shop.position = Vector3(-9.5, 2.4, -2.0); shop.light_color = Color("f6eccc"); shop.light_energy = 4.0; shop.omni_range = 10.0
