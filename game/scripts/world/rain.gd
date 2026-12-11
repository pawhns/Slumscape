class_name Rain
extends Node3D
## 10_art_direction.md, Weather: the rain you see. Reads the sim's weather each frame, feeds the
## wet surfaces (global shader values `wetness` and `rain_amount`), and runs the streaks and the
## low-res splash crowns around the camera (glints in the world shader add the far-off hits). F7 steps the weather for looking at it (rain, downpour, drizzle,
## smoggy clear, golden clear).

const STREAKS: int = 7000 ## at a downpour; lighter rain shows a share of them
const BOX: Vector3 = Vector3(34.0, 14.0, 34.0) ## streak volume around the camera, metres
const FALL_MPS: float = 13.0
const SPLASHES: int = 1000 ## at a downpour, in SPLASH_BOX around the camera
const SPLASH_BOX: Vector2 = Vector2(22.0, 22.0)
const SPLASH_Y: float = 0.07 ## the street's surface; sidewalks sit 8 cm higher and hide the crown's foot
## 4 frames of 8x8 px: a drop hits, a low crown spreads, droplets fly, they fade. "#" solid, "+" faint.
const SPLASH_FRAMES: Array = [
	["........", "........", "........", "........", "........", "........", "........", "...##..."],
	["........", "........", "........", "........", "........", "........", "..+..+..", ".+.##.+."],
	["........", "........", "........", "........", ".+....+.", "........", "+......+", "........"],
	["........", "........", "........", "+......+", "........", "........", "........", "........"],
]
const WIND: Vector3 = Vector3(1.6, 0.0, 0.7) ## a steady slant off the harbor
const DEBUG_STEPS: Array = [[0, 1.0], [1, 1.0], [2, 1.0], [3, 1.0], [3, 0.0]] ## [WeatherSystem state, haze]

var _streaks: GPUParticles3D
var _splashes: GPUParticles3D
var _state: StringName = &""
var _debug_i: int = -1


func _ready() -> void:
	_streaks = _make_streaks()
	add_child(_streaks)
	_splashes = _make_splashes()
	add_child(_splashes)


func _process(_delta: float) -> void:
	if World.sim == null:
		return
	var s: Dictionary = World.sim.weather.sample(GameClock.total_minutes % (24 * 60))
	var rain: float = s.rain
	RenderingServer.global_shader_parameter_set(&"wetness", float(s.wet))
	RenderingServer.global_shader_parameter_set(&"rain_amount", rain)
	_streaks.emitting = rain > 0.0
	_streaks.amount_ratio = rain
	var cam: Camera3D = get_viewport().get_camera_3d()
	_splashes.emitting = rain > 0.0
	_splashes.amount_ratio = rain
	if cam:
		_streaks.global_position = cam.global_position + Vector3(0.0, BOX.y * 0.3, 0.0) - WIND * 0.5
		_splashes.global_position = Vector3(cam.global_position.x, SPLASH_Y, cam.global_position.z)
	if s.state != _state:
		_state = s.state
		Events.weather_changed.emit(_state)


## Shot tools free this node for fixed, dry light: leave the streets dry behind it.
func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"wetness", 0.0)
	RenderingServer.global_shader_parameter_set(&"rain_amount", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F7:
		_debug_i = (_debug_i + 1) % DEBUG_STEPS.size()
		World.sim.weather.force(DEBUG_STEPS[_debug_i][0], DEBUG_STEPS[_debug_i][1])
		_state = &"" # re-announce, so the light follows at once


func _make_streaks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = STREAKS
	p.lifetime = BOX.y / FALL_MPS
	p.preprocess = p.lifetime
	p.local_coords = false
	p.visibility_aabb = AABB(-BOX, BOX * 2.0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(BOX.x * 0.5, 0.5, BOX.z * 0.5)
	m.direction = (Vector3.DOWN * FALL_MPS + WIND).normalized()
	m.spread = 2.0
	m.initial_velocity_min = FALL_MPS
	m.initial_velocity_max = FALL_MPS * 1.15
	m.gravity = Vector3.ZERO
	m.particle_flag_align_y = true # each streak points along its fall
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.55)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_color = Color(0.78, 0.82, 0.86, 0.32)
	mat.emission_enabled = true # a faint sheen of its own, so streaks read against dark night streets
	mat.emission = Color(0.12, 0.13, 0.15)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP # lamps light the streaks from any side
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Streaks right at the lens would be thick bars: they fade in from a couple of metres out.
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.2
	mat.distance_fade_max_distance = 3.5
	q.material = mat
	p.draw_pass_1 = q
	return p


## Crowns where drops land: a tiny, faint flipbook, point-sampled so it stays pixel art.
## They fade in from half a metre so none blow up against the lens.
func _make_splashes() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = SPLASHES
	p.lifetime = 0.2
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-SPLASH_BOX.x, -1.0, -SPLASH_BOX.y), Vector3(SPLASH_BOX.x * 2.0, 2.0, SPLASH_BOX.y * 2.0))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(SPLASH_BOX.x * 0.5, 0.0, SPLASH_BOX.y * 0.5)
	m.gravity = Vector3.ZERO
	m.anim_speed_min = 1.0
	m.anim_speed_max = 1.0
	m.scale_min = 0.7
	m.scale_max = 1.2
	p.process_material = m
	var img := Image.create(8 * SPLASH_FRAMES.size(), 8, false, Image.FORMAT_RGBA8)
	for f in SPLASH_FRAMES.size():
		for y in 8:
			for x in 8:
				var ch: String = String(SPLASH_FRAMES[f][y])[x]
				var a: float = 0.55 if ch == "#" else (0.3 if ch == "+" else 0.0)
				img.set_pixel(f * 8 + x, y, Color(1.0, 1.0, 1.0, a))
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	q.center_offset = Vector3(0.0, 0.05, 0.0) # stands on the ground
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # faint, so they read as water, not as marks
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.particles_anim_h_frames = SPLASH_FRAMES.size()
	mat.particles_anim_v_frames = 1
	mat.particles_anim_loop = false
	mat.albedo_color = Color(0.7, 0.74, 0.78)
	mat.emission_enabled = true # a faint sheen, as the streaks, so crowns read on dark streets
	mat.emission = Color(0.06, 0.065, 0.07)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 0.3
	mat.distance_fade_max_distance = 1.0
	q.material = mat
	p.draw_pass_1 = q
	return p
