extends Node
## Debug console, overlays, cheat commands. Stripped from release builds.
## Noise overlay (F3): every NoiseEvent draws a ring of its radius for 2 s, colored by type.
## 13_production_plan.md, Phase 2: "the debug noise overlay shows correct radii by speed and surface".

const RING_LIFE_S: float = 2.0
const COLORS: Dictionary = {&"footstep": Color(0.3, 0.9, 1.0), &"door": Color(1.0, 0.8, 0.2), &"glass": Color(1.0, 0.2, 0.2), &"impact": Color(1.0, 0.5, 0.1)}

var noise_overlay: bool = false
var _rings: Array[Dictionary] = [] ## {pos, radius, type, t}
var _mesh: MeshInstance3D
var _imesh: ImmediateMesh
var _labels: Array[Label3D] = []


func _ready() -> void:
	Events.noise_emitted.connect(_on_noise)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_noise"):
		noise_overlay = not noise_overlay
		if not noise_overlay:
			_rings.clear()
			_draw_rings()


func _on_noise(n: NoiseEvent) -> void:
	if noise_overlay:
		_rings.append({"pos": n.position, "radius": n.radius, "type": n.type, "t": RING_LIFE_S})


func _process(delta: float) -> void:
	if not noise_overlay and _rings.is_empty():
		return
	for r: Dictionary in _rings:
		r.t = float(r.t) - delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return float(r.t) > 0.0)
	_draw_rings()


func _draw_rings() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	if _mesh == null or not is_instance_valid(_mesh):
		_imesh = ImmediateMesh.new()
		_mesh = MeshInstance3D.new()
		_mesh.mesh = _imesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mesh.material_override = mat
		scene.add_child(_mesh)
	for l: Variant in _labels:
		if is_instance_valid(l): # freed already when the scene they lived in changed
			(l as Label3D).queue_free()
	_labels.clear()
	_imesh.clear_surfaces()
	if _rings.is_empty():
		return
	_imesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for r: Dictionary in _rings:
		var col: Color = COLORS.get(r.type, Color.WHITE)
		col.a = clampf(float(r.t) / RING_LIFE_S, 0.0, 1.0)
		var c: Vector3 = r.pos + Vector3.UP * 0.05
		var rad: float = r.radius
		for i: int in 48:
			var a0: float = TAU * i / 48.0
			var a1: float = TAU * (i + 1) / 48.0
			_imesh.surface_set_color(col)
			_imesh.surface_add_vertex(c + Vector3(cos(a0), 0, sin(a0)) * rad)
			_imesh.surface_set_color(col)
			_imesh.surface_add_vertex(c + Vector3(cos(a1), 0, sin(a1)) * rad)
	_imesh.surface_end()
	var last: Dictionary = _rings[_rings.size() - 1]
	var l := Label3D.new()
	l.text = "%s %.1f m" % [last.type, last.radius]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.004
	l.position = last.pos + Vector3.UP * 0.4
	scene.add_child(l)
	_labels.append(l)
