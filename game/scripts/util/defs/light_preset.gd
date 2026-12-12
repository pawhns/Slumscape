class_name LightPreset
extends Resource
## Day/dusk/night lighting values from docs/bible/10_art_direction.md ("Day preset", "Night preset").
## Data, not code: tune in data/tuning/light_*.tres.

@export_group("Environment")
@export var background_color: Color = Color("bcc8d2")
@export var ambient_color: Color = Color("b3aea6")
@export var ambient_energy: float = 0.75
@export var tonemap_mode: Environment.ToneMapper = Environment.TONE_MAPPER_LINEAR
@export var fog_color: Color = Color("c9b49a")
@export var fog_begin: float = 35.0
@export var fog_end: float = 160.0
@export var fog_curve: float = 1.4
## Landmarks (cranes, the mill stack, the Trust Building) hold at this much fog past fog_end, so
## they stay silhouettes on the sky from anywhere in the city (developer 2026-12-12).
@export_range(0.0, 1.0) var landmark_haze: float = 0.8
## Distance (m) where the landmark haze has thickened to nearly full fog.
@export var landmark_haze_far: float = 1400.0
@export var ssao_radius: float = 0.8
@export var ssao_intensity: float = 1.2
@export var glow_enabled: bool = false
@export var glow_threshold: float = 1.2
@export var glow_intensity: float = 0.6
@export var glow_bloom: float = 0.08
@export var practical_glow: float = 0.0  # lit windows and lamp heads: 0 by day, 1 at night
@export var volumetric_density: float = 0.0  # 0 = off; halos around practicals at dusk and night
@export var ssr_amount: float = 0.0  # screen-space reflections, for wet streets (WeatherLook); 0 = off

@export_group("Sun")
@export var sun_color: Color = Color("ffb870")
@export var sun_energy: float = 1.9  # 0 = no sun (night)
@export var sun_from: Vector3 = Vector3(30, 16, -8)  # where the sun sits, aimed at the origin
@export var sun_shadow_distance: float = 90.0
@export var sun_specular: float = 1.0  # the sun glinting on wet ground; 0 under rain clouds (WeatherLook)

@export_group("Fill")
@export var fill_color: Color = Color("98a0aa")
@export var fill_energy: float = 0.35  # 0 = no fill
@export var fill_from: Vector3 = Vector3(-20, 10, 20)

@export_group("Streetlight")
@export var streetlight_color: Color = Color("ffa04a")
@export var streetlight_energy: float = 14.0  # 0 = lamps off (day)
@export var streetlight_range: float = 14.0
@export var streetlight_cone_angle: float = 58.0
@export var streetlight_attenuation: float = 0.8
@export var streetlight_height: float = 5.6
@export var streetlight_spacing: float = 16.0
@export var streetlight_fog_energy: float = 0.25  # low, so lamps make halos in the fog, not hard cones
@export var streetlight_fade_m: float = 90.0  # lamps further than this fade out
@export var streetlight_shadow_distance: float = 40.0  # lamps closer than this to the player cast shadows

@export_group("Shop window")
@export var shop_color: Color = Color("f6eccc")
@export var shop_energy: float = 4.0
@export var shop_range: float = 10.0


## Dusk and dawn: every exported value between a and b. Numbers, colors and vectors lerp;
## switches (glow, tonemapper) flip at the midpoint.
static func blended(a: LightPreset, b: LightPreset, t: float) -> LightPreset:
	var out := LightPreset.new()
	for prop: Dictionary in a.get_property_list():
		if not (int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n: StringName = prop.name
		var va: Variant = a.get(n)
		var vb: Variant = b.get(n)
		match typeof(va):
			TYPE_FLOAT:
				out.set(n, lerpf(va, vb, t))
			TYPE_COLOR:
				out.set(n, (va as Color).lerp(vb, t))
			TYPE_VECTOR3:
				out.set(n, (va as Vector3).lerp(vb, t))
			_:
				out.set(n, va if t < 0.5 else vb)
	return out
