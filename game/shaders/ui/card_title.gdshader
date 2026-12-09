shader_type canvas_item;
// District card title fill: a two-tone vertical gradient on the letters only, the way PS2 title
// cards painted their type. The outline and shadow passes keep their own colours: Label draws
// every pass through this shader, so only fragments tinted with the fill ink get the gradient.
uniform vec3 ink_top : source_color = vec3(1.0);
uniform vec3 ink_bottom : source_color = vec3(0.7);
uniform vec3 fill_key : source_color = vec3(1.0); // the Label's font_color
uniform float height_px = 40.0; // the title's line height in its own pixels

varying float local_y;
varying vec4 pass_tint;

void vertex() {
	local_y = VERTEX.y;
	pass_tint = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (distance(pass_tint.rgb, fill_key) < 0.01) {
		float k = clamp(local_y / height_px, 0.0, 1.0);
		COLOR = vec4(mix(ink_top, ink_bottom, step(0.5, k) * 0.35 + k * 0.65), t.a * pass_tint.a);
	}
}
