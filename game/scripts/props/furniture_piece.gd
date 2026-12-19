class_name FurniturePiece
extends Node3D
## Root of a modelled furniture scene (scenes/furniture/*.tscn): lets the interior code tint the
## upholstery per household without touching the wood, metal or the scene's shared material.
## Every surface named tint_surface ("fabric" unless the scene says otherwise; "china" for the
## bathroom set's enamel; the glTF material name, on every LOD) gets a copy of its material
## whose albedo_color is the scene's own albedo times the tint. Copies are cached per base material
## and colour across all pieces, so a hundred sofas in one household colour share one material.

const FABRIC: StringName = &"fabric"

## The material name set_tint colours: upholstery on seats and beds, enamel on bath fittings.
@export var tint_surface: StringName = FABRIC

static var _tinted: Dictionary = {}  # "<base material id>:<colour html>" -> Material

## Base (untinted) material per mesh and surface, so a second set_tint never tints a tinted copy.
var _bases: Dictionary = {}  # MeshInstance3D -> Dictionary[int, BaseMaterial3D]


func set_tint(c: Color) -> void:
	if _bases.is_empty():
		_collect(self)
	for mi: MeshInstance3D in _bases:
		var surfaces: Dictionary = _bases[mi]
		for s: int in surfaces:
			mi.set_surface_override_material(s, _tinted_copy(surfaces[s], c))


func _collect(n: Node) -> void:
	var mi: MeshInstance3D = n as MeshInstance3D
	if mi != null and mi.mesh != null:
		var surfaces: Dictionary = {}
		for s: int in mi.mesh.get_surface_count():
			var base: BaseMaterial3D = _base_material(mi, s)
			if base != null and _is_fabric(mi, s, base):
				surfaces[s] = base
		if not surfaces.is_empty():
			_bases[mi] = surfaces
	for child: Node in n.get_children():
		_collect(child)


func _base_material(mi: MeshInstance3D, s: int) -> BaseMaterial3D:
	var m: Material = mi.get_surface_override_material(s)
	if m == null:
		m = mi.mesh.surface_get_material(s)
	return m as BaseMaterial3D


func _is_fabric(mi: MeshInstance3D, s: int, base: BaseMaterial3D) -> bool:
	var mesh: ArrayMesh = mi.mesh as ArrayMesh
	if mesh != null and StringName(mesh.surface_get_name(s)) == tint_surface:
		return true
	return StringName(base.resource_name) == tint_surface


static func _tinted_copy(base: BaseMaterial3D, c: Color) -> BaseMaterial3D:
	var key: String = "%d:%s" % [base.get_instance_id(), c.to_html()]
	var m: BaseMaterial3D = _tinted.get(key) as BaseMaterial3D
	if m == null:
		m = base.duplicate() as BaseMaterial3D
		m.albedo_color = base.albedo_color * c
		_tinted[key] = m
	return m
