shader_type canvas_item;
// The district card, scaled up from its low-res viewport: colour cut to 5 bits a channel with a
// 4x4 ordered dither, like a PS2 framebuffer. Every shape is solid (alpha cut at half, so a glow or
// a soft edge never stipples into holes the world shows through); only the whole card's fade in
// and out is stippled, from `fade` (the card's own alpha, set each frame by district_card.gd).
uniform vec2 src_size = vec2(796.0, 448.0);
uniform float levels = 31.0;
uniform float fade = 1.0;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	ivec2 p = ivec2(floor(UV * src_size)) % 4;
	float d = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
	vec3 rgb = c.a > 0.0 ? c.rgb / c.a : c.rgb; // the viewport is premultiplied
	rgb = floor(rgb * levels + 0.5 + d) / levels;
	float f = max(fade, 0.001);
	float a = step(0.5, c.a / f) * step(d + 0.5, fade);
	COLOR = vec4(rgb, a);
}
