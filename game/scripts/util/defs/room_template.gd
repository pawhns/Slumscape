class_name RoomTemplate
extends Resource
## 12_data_specs.md style def for InteriorAssembler. One room type (kitchen, bedroom,
## living room, bathroom) used to furnish a procedural minor-interior unit.
## graybox only: furniture is boxes until models exist, placed by the assembler's own RNG.

@export var id: StringName
@export var size_min: Vector2 = Vector2(3.0, 3.0) ## room footprint range, meters
@export var size_max: Vector2 = Vector2(4.0, 4.0)
## Each entry: {name: StringName, rel: Vector2 (0..1 of room footprint), size: Vector3,
## color: Color, movable: bool}. "movable" furniture becomes a RigidBody3D whose transform
## is saved to the building record; everything else is a StaticBody3D graybox.
@export var furniture: Array[Dictionary] = []
