// Skin, faces, hands, eyes and brows: tags itself for the post (ROUGHNESS 0.13) so no ink lines are drawn inside.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float alpha_cut = 0.0;
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb;
	ROUGHNESS = 0.13;
	if (alpha_cut > 0.0 && t.a < alpha_cut) discard;
}
