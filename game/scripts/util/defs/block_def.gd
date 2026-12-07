class_name BlockDef
extends Resource
## One city block on the 2D plan. Corners are where dealers stand and turf is counted.

@export var id: StringName
@export var display_name: String
@export var rect: Rect2 ## meters on the plan
@export var corners: Array[StringName] = []
@export var corner_positions: Array[Vector2] = []
@export var base_rent: int = 450 ## $ per unit per month
@export var base_property_value: int = 60000
