class_name HouseDoor
extends RefCounted
## Hangs a rowhouse's front door: the leaf FrontDresser picked (plan "door") from the door kit
## (assets/blender/dressing/doors.py) on a hinge in the facade's door frame, as a real Door
## (scripts/interaction/door.gd) whose kick rule follows the leaf's build. The facade module keeps
## the frame, transom and lamp and exports the opening (anchor leaf_x, leaf_w, leaf_h, leaf_d).
## Hinge on the left seen from the street; the door swings into the house.

const SCENE_DIR: String = "res://scenes/doors/"
const DRAWN_W: float = 0.98 ## doors.py draws every leaf at this size
const DRAWN_H: float = 2.13
const THICK: float = 0.045
const DEFAULT_PAINT: Color = Color(0.36, 0.22, 0.16)

static var _meshes: Dictionary = {} # "leaf|colour" -> painted ArrayMesh


## Adds node "front_door" (the hinge) to the house. spec "door" (Color) is the house's door paint;
## "door_state" (default locked) and "door_key" set the lock.
static func hang(house: Node3D, spec: Dictionary) -> void:
	var plan: Dictionary = house.get_meta("dressing", {})
	if not plan.has("door"):
		return
	var pick: Dictionary = plan.door
	var a: Dictionary = {}
	for x: Dictionary in house.get_meta("anchors", []):
		if x.kind == "door" and x.key == pick.key:
			a = x
	if a.is_empty() or not a.has("leaf_w"):
		return
	var w: float = float(a.leaf_w)
	var h: float = float(a.leaf_h)
	var out: Vector3 = a.out
	var right: Vector3 = a.right
	var hinge := Node3D.new()
	hinge.name = "front_door"
	hinge.transform = Transform3D(Basis(right, Vector3.UP, out),
		(a.o as Vector3) + right * float(a.leaf_x) - out * float(a.leaf_d))
	house.add_child(hinge)
	var paint: Color = spec.get("door", DEFAULT_PAINT) if pick.get("paint", true) else Color.WHITE
	var mi := MeshInstance3D.new()
	mi.name = "leaf"
	mi.mesh = _painted(String(pick.leaf), paint)
	mi.scale = Vector3(w / DRAWN_W, h / DRAWN_H, 1.0)
	hinge.add_child(mi)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(w * 0.5, h * 0.5, -THICK * 0.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, h, THICK)
	shape.shape = box
	slab.add_child(shape)
	hinge.add_child(slab)
	var d := Door.new()
	d.name = "door"
	d.material = pick.build
	d.state = spec.get("door_state", &"locked")
	d.key_id = spec.get("door_key", &"")
	d.position = Vector3(w - 0.09, 0.95, 0.08)   # the dot sits on the knob
	hinge.add_child(d)


## The leaf's mesh with its paintable faces (vertex alpha 1) in the house's door paint, times the
## bevel shade doors.py baked into the vertex colour, cached so a
## street of the same paint shares one mesh.
static func _painted(leaf: String, paint: Color) -> ArrayMesh:
	var k: String = "%s|%s" % [leaf, paint.to_html()]
	if _meshes.has(k):
		return _meshes[k]
	var n: Node = (load(SCENE_DIR + leaf + ".tscn") as PackedScene).instantiate()
	var src: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var out := ArrayMesh.new()
	for i in src.mesh.get_surface_count():
		var arr: Array = src.mesh.surface_get_arrays(i)
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for j in cs.size():
			var sh: float = cs[j].r   # doors.py bakes bevel shading into the vertex colour
			var base: Color = paint if cs[j].a > 0.5 else Color.WHITE
			cs[j] = Color(base.r * sh, base.g * sh, base.b * sh, 1.0)
		arr[Mesh.ARRAY_COLOR] = cs
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(i, src.get_active_material(i))
	n.free()
	_meshes[k] = out
	return out
