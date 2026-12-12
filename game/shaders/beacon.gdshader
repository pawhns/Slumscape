// Aviation obstruction lights on landmarks (cranes, stacks, towers): a small red lamp that glows
// at night (practical_glow) and pulses slowly, so a tall thing keeps its top on the night sky.
// COLOR.r carries a phase, so lamps on one structure don't all blink together. COLOR.g > 0.5 marks a
// steady work light (LandmarkKit.lamps: crane floods, yard lamps, crown floods).
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 lamp_color : source_color = vec3(1.0, 0.16, 0.08);
uniform float glow = 5.0;
uniform float period_s = 1.6;
global uniform float practical_glow;

#include "res://shaders/landmark_fog.gdshaderinc"

void fragment() {
	float pulse = COLOR.g > 0.5 ? 1.0 : 0.35 + 0.65 * step(0.5, fract(TIME / period_s + COLOR.r));
	ALBEDO = lamp_color * 0.4;
	if (COLOR.g > 0.5) { ALBEDO = mix(vec3(0.55), lamp_color, 0.5); }
	EMISSION = lamp_color * glow * practical_glow * pulse;
	// lamps cut through haze further than the steel they hang on
	vec4 h = landmark_haze(VERTEX);
	FOG = vec4(h.rgb, h.a * 0.6);
}
