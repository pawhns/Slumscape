// house_mass.gdshader for landmarks (LandmarkKit.material()): the same atlas and lit windows, with
// the landmark haze instead of the city's fog, so the structure reads as a silhouette from anywhere.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

#define LANDMARK_HAZE
#include "res://shaders/house_mass.gdshaderinc"
