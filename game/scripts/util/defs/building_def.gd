class_name BuildingDef
extends Resource
## 12_data_specs.md, World definitions. hero_interior, room_templates and entry_points
## arrive with the phases that use them (3 and 8).

@export var id: StringName
@export var display_name: String
@export var district: StringName
@export var block: StringName
@export var kind: StringName ## residential, business, mixed, industrial, civic
@export var units: Array[UnitDef] = []
@export var plan_position: Vector2 ## meters on the 2D city plan (x east, y south)
@export var base_price: int
@export var base_security_tier: int
