// Landmark haze (developer 2026-12-12: tall landmarks show through the fog as silhouettes from
// anywhere). The city's depth fog swallows everything past fog_end; a landmark's materials write
// FOG themselves with the same curve up to fog_end, then hold at landmark_fog.w (the haze ceiling)
// and thicken only slowly toward landmark_haze_far, so a crane or a stack stays a pale shape on the
// sky across the whole city. LightRig sets both globals from the light preset.
global uniform vec4 landmark_fog;        // fog begin, fog end, fog curve, haze ceiling
global uniform vec4 landmark_fog_color;  // rgb fog colour, a = distance where haze reaches 0.97

vec4 landmark_haze(vec3 view_vertex) {
	float d = length(view_vertex);
	float near_fog = pow(smoothstep(landmark_fog.x, landmark_fog.y, d), landmark_fog.z);
	float far_k = clamp((d - landmark_fog.y) / max(landmark_fog_color.a - landmark_fog.y, 1.0), 0.0, 1.0);
	float ceiling = mix(landmark_fog.w, 0.97, far_k * far_k);
	return vec4(landmark_fog_color.rgb, min(near_fog, ceiling));
}

// The city's own depth fog, the same curve the environment uses: for shaders that write FOG for
// some instances only (writing FOG at all turns the built-in fog off for that material).
vec4 city_fog(vec3 view_vertex) {
	float d = length(view_vertex);
	return vec4(landmark_fog_color.rgb, pow(smoothstep(landmark_fog.x, landmark_fog.y, d), landmark_fog.z));
}
