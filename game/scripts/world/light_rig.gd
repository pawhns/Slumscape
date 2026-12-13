class_name LightRig
extends Node3D
## Owns the WorldEnvironment, sun and fill light, and every streetlight/shop light spawned through it.
## apply(preset) re-tunes all of them, so day/night can switch at runtime.

const GROUP: StringName = &"light_rig" ## streamed chunks find the rig here to hand it their lamps

@export var preset: LightPreset

var _env: Environment
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _streetlights: Array[SpotLight3D] = []
var _shop_lights: Array[OmniLight3D] = []


func _ready() -> void:
	add_to_group(GROUP)
	_env = Environment.new()
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	add_child(_world_env)
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	_fill = DirectionalLight3D.new()
	add_child(_fill)
	if preset:
		apply(preset)


func apply(p: LightPreset) -> void:
	preset = p
	# Lit windows and lamp heads in every world shader read this one value.
	RenderingServer.global_shader_parameter_set(&"practical_glow", p.practical_glow)
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = p.background_color
	_env.tonemap_mode = p.tonemap_mode
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = p.ambient_color
	_env.ambient_light_energy = p.ambient_energy
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sky_affect = 1.0  # bible: sky and fog are one colour, so the horizon dissolves
	_env.fog_light_color = p.fog_color
	_env.fog_depth_begin = p.fog_begin
	_env.fog_depth_end = p.fog_end
	_env.fog_depth_curve = p.fog_curve
	RenderingServer.global_shader_parameter_set(&"landmark_fog", Vector4(p.fog_begin, p.fog_end, p.fog_curve, p.landmark_haze))
	var fc: Color = p.fog_color.srgb_to_linear()   # FOG blends in linear, like the environment's own fog
	RenderingServer.global_shader_parameter_set(&"landmark_fog_color", Vector4(fc.r, fc.g, fc.b, p.landmark_haze_far))
	_env.ssao_enabled = true
	_env.ssao_radius = p.ssao_radius
	_env.ssao_intensity = p.ssao_intensity
	_env.ssao_detail = 0.0
	_env.glow_enabled = p.glow_enabled
	_env.glow_intensity = p.glow_intensity
	_env.glow_hdr_threshold = p.glow_threshold
	_env.glow_bloom = p.glow_bloom
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE  # lights bleed saturated colour
	_env.volumetric_fog_enabled = p.volumetric_density > 0.0
	_env.volumetric_fog_density = p.volumetric_density
	_env.volumetric_fog_albedo = p.fog_color.lightened(0.5)
	_env.ssr_enabled = p.ssr_amount > 0.01 # wet streets: lamps and windows mirrored in the asphalt
	_env.ssr_max_steps = 48
	_env.ssr_fade_in = 0.15
	_env.ssr_fade_out = lerpf(4.0, 1.0, p.ssr_amount)
	_set_directional(_sun, p.sun_color, p.sun_energy, p.sun_from)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = p.sun_shadow_distance
	_set_directional(_fill, p.fill_color, p.fill_energy, p.fill_from)
	_sun.light_specular = p.sun_specular
	_fill.light_specular = 0.0 # the fill is a stand-in for bounce light: it never glints
	for l in _streetlights:
		tune_streetlight(l, p)
	for l in _shop_lights:
		tune_shop_light(l, p)


func add_streetlight(pos: Vector3) -> SpotLight3D:
	var l: SpotLight3D = make_streetlight(preset, pos)
	add_child(l)
	_streetlights.append(l)
	return l


## A lamp that lives in a streamed chunk: tuned now and on every apply() until it leaves.
func register_streetlight(l: SpotLight3D) -> void:
	tune_streetlight(l, preset)
	_streetlights.append(l)


func unregister_streetlight(l: SpotLight3D) -> void:
	_streetlights.erase(l)


func add_shop_light(pos: Vector3) -> OmniLight3D:
	var l: OmniLight3D = make_shop_light(preset, pos)
	add_child(l)
	_shop_lights.append(l)
	return l


## pos is the lamp base; the bulb sits streetlight_height above it. A hard downward pool under each lamp.
static func make_streetlight(p: LightPreset, pos: Vector3) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = Vector3(pos.x, p.streetlight_height, pos.z)
	l.rotation_degrees = Vector3(-90, 0, 0)
	tune_streetlight(l, p)
	return l


static func tune_streetlight(l: SpotLight3D, p: LightPreset) -> void:
	l.light_color = p.streetlight_color
	l.light_energy = p.streetlight_energy
	l.spot_range = p.streetlight_range
	l.spot_angle = p.streetlight_cone_angle
	l.spot_attenuation = p.streetlight_attenuation
	l.light_volumetric_fog_energy = p.streetlight_fog_energy
	l.visible = p.streetlight_energy > 0.0
	l.distance_fade_enabled = true # hundreds of lamps in the city; only the near ones light
	l.distance_fade_begin = p.streetlight_fade_m
	l.distance_fade_length = 20.0


static func make_shop_light(p: LightPreset, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	tune_shop_light(l, p)
	return l


static func tune_shop_light(l: OmniLight3D, p: LightPreset) -> void:
	l.light_color = p.shop_color
	l.light_energy = p.shop_energy
	l.omni_range = p.shop_range
	l.visible = p.shop_energy > 0.0


func _process(_dt: float) -> void:
	# Shadows only near the viewer: shadow-casting spots are the expensive part of the night look.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or preset == null:
		return
	var max_sq: float = preset.streetlight_shadow_distance * preset.streetlight_shadow_distance
	for l in _streetlights:
		l.shadow_enabled = l.global_position.distance_squared_to(cam.global_position) < max_sq


func _set_directional(l: DirectionalLight3D, color: Color, energy: float, from: Vector3) -> void:
	l.light_color = color
	l.light_energy = energy
	l.visible = energy > 0.0
	l.global_position = global_position + from  # aimed at the rig origin
	l.look_at(global_position)
