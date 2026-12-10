class_name WeatherLook
extends Resource
## 10_art_direction.md, Weather: how one kind of weather dresses whatever the time of day gives.
## Colours are tinted, not replaced, so a rainy night stays as dark as a dry one.
## data/tuning/weather/<name>.tres.

@export var fog_desaturate: float = 0.0 ## 0 keeps the preset's fog hue, 1 turns it grey first
@export var fog_tint: Color = Color(1, 1, 1) ## multiplies fog and sky after desaturating
@export var fog_begin_scale: float = 1.0
@export var fog_end_scale: float = 1.0
@export var ambient_tint: Color = Color(1, 1, 1)
@export var ambient_energy_scale: float = 1.0
@export var sun_energy_scale: float = 1.0
@export var sun_desaturate: float = 0.0 ## a hazy sun goes pale
@export var sun_tint: Color = Color(1, 1, 1)
@export var sun_specular_scale: float = 1.0 ## 0 under rain clouds: no glint on the wet ground
@export var fill_energy_scale: float = 1.0
@export var volumetric_add: float = 0.0 ## more halo around lamps in wet air
@export var streetlight_fog_scale: float = 1.0
@export var ssr: float = 0.0 ## wet streets mirror the lamps (LightPreset.ssr_amount)


## base dressed in this weather, `amount` of the way (0 leaves base as it is).
func applied(base: LightPreset, amount: float) -> LightPreset:
	var p: LightPreset = base.duplicate()
	var a: float = clampf(amount, 0.0, 1.0)
	p.fog_color = _dress(base.fog_color, fog_desaturate, fog_tint, a)
	p.background_color = _dress(base.background_color, fog_desaturate, fog_tint, a)
	p.fog_begin = base.fog_begin * lerpf(1.0, fog_begin_scale, a)
	p.fog_end = base.fog_end * lerpf(1.0, fog_end_scale, a)
	p.ambient_color = base.ambient_color.lerp(base.ambient_color * ambient_tint, a)
	p.ambient_energy = base.ambient_energy * lerpf(1.0, ambient_energy_scale, a)
	p.sun_color = _dress(base.sun_color, sun_desaturate, sun_tint, a)
	p.sun_energy = base.sun_energy * lerpf(1.0, sun_energy_scale, a)
	p.sun_specular = base.sun_specular * lerpf(1.0, sun_specular_scale, a)
	p.fill_energy = base.fill_energy * lerpf(1.0, fill_energy_scale, a)
	p.volumetric_density = base.volumetric_density + volumetric_add * a
	p.streetlight_fog_energy = base.streetlight_fog_energy * lerpf(1.0, streetlight_fog_scale, a)
	p.ssr_amount = maxf(base.ssr_amount, ssr * a)
	return p


static func _dress(c: Color, desat: float, tint: Color, a: float) -> Color:
	var l: float = c.get_luminance()
	var d: Color = c.lerp(Color(l, l, l), desat) * tint
	d.a = c.a
	return c.lerp(d, a)
