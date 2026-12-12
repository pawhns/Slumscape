// Windows, doors' lights and their frames on the Phase 3B facade kit (bld_mercer_rowhouse_*): the
// "window" slot. Same lit-window rule as the whitebox walls (world_surface.gdshader), so a real
// house keeps the city's night: up to lit_window_share of panes lit, following lit_by_hour, warm
// bulbs, some dim, the last ones up TV blue, all scaled by practical_glow (10_art_direction.md,
// Dark nights). Each window's place in the order comes from its vertex colour (r, written per
// window by rowhouse_kit.py), its floor (b, written by HouseAssembler when it merges a house; a
// loose module gets it from its own node height) and the house's position, so every pane of one
// window lights together and the same module stacked on two floors lights differently. g marks glass.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/facade_window.gdshaderinc"
