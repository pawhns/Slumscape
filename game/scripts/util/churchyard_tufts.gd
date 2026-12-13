class_name ChurchyardTufts
extends RefCounted
## Long grass in St. Brendan's churchyard: crossed alpha cards where a mower does not reach, along
## the wall feet, round each stone, thinly at the path edges and thick in the old section. One mesh,
## seen to RANGE_M. churchyard_tuft_decal.png holds two short clumps, a long one in seed and docks.

const TEX: String = "res://assets/textures/churchyard_tuft_decal.png"
const RANGE_M: float = 70.0
const SHORT: Array = [0, 1]
const ROUGH: Array = [0, 1, 2, 2, 3]


static func build(rng: RandomNumberGenerator, marks: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t: float = Churchyard.WALL_T + 0.12
	var x: float = Churchyard.X0 + t
	while x < Churchyard.XE - t:   # the back wall's foot, the front walls'
		_tuft(st, rng, x, Churchyard.Z_BACK + t, SHORT if x < Churchyard.X1 else ROUGH)
		if absf(x) > Churchyard.FORECOURT_X + 0.4:
			_tuft(st, rng, x, Churchyard.Z_FRONT - 0.32, SHORT)
		x += rng.randf_range(0.35, 0.65)
	var z: float = Churchyard.Z_BACK + t
	while z < Churchyard.Z_FRONT - t:   # the side walls', the old boundary's
		_tuft(st, rng, Churchyard.X0 + t, z, SHORT)
		_tuft(st, rng, Churchyard.X1 + 0.1, z, ROUGH)
		_tuft(st, rng, Churchyard.XE - t, z, ROUGH)
		z += rng.randf_range(0.35, 0.65)
	for m: Array in marks:
		if m[2] > 1.5:
			continue   # nothing grows under the yews
		for k in 3:
			var a: float = rng.randf() * TAU
			_tuft(st, rng, m[0] + cos(a) * 0.42, m[1] + sin(a) * 0.42, ROUGH if m[0] > Churchyard.X1 else SHORT)
	for l: Array in Churchyard.LOWS:
		if l[1] == "grass" or l[1] == "coping":
			continue
		var r: Rect2 = l[0]
		for k in int((r.size.x + r.size.y) * 0.8):
			var along: float = rng.randf()
			var side: float = 1.0 if rng.randf() > 0.5 else 0.0
			var long_z: bool = r.size.y > r.size.x
			_tuft(st, rng, lerpf(r.position.x - 0.12, r.end.x + 0.12, side if long_z else along), lerpf(r.position.y - 0.12, r.end.y + 0.12, along if long_z else side), SHORT)
	for k in 380:
		_tuft(st, rng, rng.randf_range(Churchyard.X1 + 0.2, Churchyard.XE - t), rng.randf_range(Churchyard.Z_BACK + t, Churchyard.RAIL_Z - 0.3), ROUGH)
	var mi := MeshInstance3D.new()
	mi.name = "yard_tufts"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mi.material_override = mat
	mi.visibility_range_end = RANGE_M
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Two crossed cards lit from above like the lawn, unless the spot is a path, paving, under a yew
## or inside the vault.
static func _tuft(st: SurfaceTool, rng: RandomNumberGenerator, x: float, z: float, kinds: Array) -> void:
	var kind: int = kinds[rng.randi() % kinds.size()]
	var yaw: float = rng.randf() * PI
	var w: float = rng.randf_range(0.28, 0.46)   # ankle to shin high
	var h: float = w * (1.0 if kind == 2 else 0.8)
	var v: float = rng.randf_range(0.8, 1.1)
	var c := Color(v * rng.randf_range(1.0, 1.15), v, v * 0.95)
	if Churchyard.low_dist(x, z) < 0.05 or Rect2(5.7, -28.4, 3.0, 3.6).has_point(Vector2(x, z)):
		return
	for y: Vector2 in Churchyard.YEWS:
		if y.distance_to(Vector2(x, z)) < 1.3:
			return
	var at: Vector3 = Churchyard.at(x, z) - Vector3.UP * 0.02
	var uv := Vector2(kind % 2, kind / 2) * 0.5
	for k in 2:
		var d := Vector3(cos(yaw + PI * 0.5 * k), 0, sin(yaw + PI * 0.5 * k)) * w * 0.5
		var q: Array = [[at - d, Vector2(0, 0.5)], [at - d + Vector3.UP * h, Vector2.ZERO], [at + d + Vector3.UP * h, Vector2(0.5, 0)], [at + d, Vector2(0.5, 0.5)]]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.set_uv(uv + q[i][1])
			st.add_vertex(q[i][0])
