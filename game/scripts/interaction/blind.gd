class_name Blind
extends Interactable
## A venetian blind hung inside a window: real slats you see through from the street and from the
## room. 03_player_and_controls.md, Interaction model: tap opens or shuts the slats with a rattle,
## hold does it slowly and quietly. Households also set `lift` (pulled up out of the way), which
## stacks the slats under the head rail. Built from the dressing kit's blind parts
## (assets/blender/dressing/front_dressing.py) and laid out to the window here, so one set of
## meshes fits every opening. The node sits at the top centre of the glass, +Z toward the street.

const PARTS: String = "res://assets/models/dressing/"

@export var width_m: float = 1.0 ## glass width it covers
@export var height_m: float = 1.6 ## head rail to sill
@export_range(0.0, 1.0) var tilt: float = 0.0 ## 0 shut, 1 open (slats level)
@export_range(0.0, 1.0) var lift: float = 0.0 ## 0 all the way down, 1 pulled up
@export var color: Color = Color(0.9, 0.88, 0.82)
@export var pitch_m: float = 0.042 ## slat spacing hanging: 50 mm slats overlap when shut
@export var stack_m: float = 0.011 ## slat spacing pulled up
@export var shut_deg: float = 78.0 ## not 90: real slats never lie quite flat against each other
@export var tap_time_s: float = 0.35
@export var careful_time_s: float = 1.4
@export var noise_tap_m: float = 4.0 ## the rattle a neighbour hears through the wall
@export var noise_careful_m: float = 0.5

var _slats: MultiMeshInstance3D
var _bottom: MeshInstance3D
var _wand: MeshInstance3D
var _cords: Array[MeshInstance3D] = []
var _body: StaticBody3D
var _tween: Tween


func _ready() -> void:
	super()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = load("res://assets/textures/window_dress_kit.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true # the parts' baked undersides give the slats their depth
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rail := MeshInstance3D.new()
	rail.mesh = _part("dress_blind_rail")
	rail.scale = Vector3(width_m, 1.0, 1.0)
	rail.material_override = mat
	add_child(rail)
	_slats = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _part("dress_blind_slat")
	mm.instance_count = slat_count()
	_slats.multimesh = mm
	_slats.material_override = mat
	add_child(_slats)
	_bottom = MeshInstance3D.new()
	_bottom.mesh = _part("dress_blind_bottom")
	_bottom.material_override = mat
	add_child(_bottom)
	_wand = MeshInstance3D.new()
	_wand.mesh = _part("dress_blind_wand")
	_wand.material_override = mat
	_wand.position = Vector3(width_m * 0.5 - 0.06, -0.03, -0.045) # room side, where a hand reaches it
	add_child(_wand)
	var pull := MeshInstance3D.new()
	pull.mesh = _part("dress_blind_pull")
	pull.material_override = mat
	pull.position = Vector3(-width_m * 0.5 + 0.05, -0.03, -0.045)
	add_child(pull)
	# ladder cords at the slats' front and back edges, two ladders across the width
	var cord: Mesh = _part("dress_blind_cord")
	for i in 4:
		var c := MeshInstance3D.new()
		c.mesh = cord
		c.material_override = mat
		add_child(c)
		_cords.append(c)
	# one thin box over the whole blind answers the look ray from either side
	_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width_m, height_m, 0.05)
	shape.shape = box
	shape.position = Vector3(0.0, -height_m * 0.5, 0.0)
	_body.add_child(shape)
	add_child(_body)
	claim(_body)
	layout()


static func _part(id: String) -> Mesh:
	var scene: PackedScene = load(PARTS + id + ".glb")
	var n: Node = scene.instantiate()
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var m: Mesh = mi.mesh
	n.free()
	return m


func slat_count() -> int:
	return maxi(int(floor((height_m - 0.08) / pitch_m)), 1)


## Where the bottom rail hangs for the current lift (local y, negative is down).
func bottom_y() -> float:
	var n: int = slat_count()
	var down: float = -height_m + 0.01
	var up: float = -0.05 - n * stack_m - 0.02
	return lerpf(down, up, lift)


## Places every slat: hanging ones at their pitch and tilted, the rest resting in the stack on the
## bottom rail, level. Called whenever tilt or lift change.
func layout() -> void:
	var n: int = slat_count()
	var b: float = bottom_y()
	var ang: float = deg_to_rad(lerpf(shut_deg, 0.0, tilt))
	var mm: MultiMesh = _slats.multimesh
	for i in n:
		var hang: float = -0.05 - (i + 0.5) * pitch_m
		var rest: float = b + 0.02 + (n - i - 0.5) * stack_m
		var y: float = maxf(hang, rest)
		var a: float = ang if hang >= rest else 0.0
		var t := Transform3D(Basis(Vector3.RIGHT, a).scaled(Vector3(width_m, 1.0, 1.0)), Vector3(0.0, y, 0.0))
		mm.set_instance_transform(i, t)
	_bottom.position = Vector3(0.0, b, 0.0)
	_bottom.scale = Vector3(width_m, 1.0, 1.0)
	# the cords run from the rail to the bottom rail along the slats' edges, so they lean in as the
	# slats shut
	var edge: float = 0.025 * cos(ang)
	var top: float = -0.028
	for i in _cords.size():
		var x: float = width_m * (0.3 if i < 2 else -0.3)
		var z: float = edge if i % 2 == 0 else -edge
		_cords[i].position = Vector3(x, top, z)
		_cords[i].scale = Vector3(1.0, maxf(top - b, 0.01), 1.0)


## How much of the glass the blind lets you see through, 0..1: the street view and the shader's
## far fallback agree on this (FrontDresser writes it as the covering's drawn amount).
func openness() -> float:
	var covered: float = clampf((-bottom_y()) / height_m, 0.0, 1.0)
	return 1.0 - covered * (1.0 - tilt * 0.8)


func get_label(_player: Player) -> String:
	return "Shut blinds" if tilt > 0.5 else "Open blinds"


func interact(_player: Player, careful: bool) -> void:
	set_tilt(0.0 if tilt > 0.5 else 1.0, careful_time_s if careful else tap_time_s)
	NoiseEvent.emit(&"impact", global_position, noise_careful_m if careful else noise_tap_m, self, &"blind")


## Households and the save restore use these; time 0 snaps.
func set_tilt(value: float, time_s: float = 0.0) -> void:
	_animate("tilt", value, time_s)


func set_lift(value: float, time_s: float = 0.0) -> void:
	_animate("lift", value, time_s)


func _animate(prop: String, value: float, time_s: float) -> void:
	if _tween:
		_tween.kill()
	if time_s <= 0.0 or not is_inside_tree():
		set(prop, clampf(value, 0.0, 1.0))
		if _slats:
			layout()
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(v: float) -> void:
		set(prop, v)
		layout(), get(prop), clampf(value, 0.0, 1.0), time_s)
