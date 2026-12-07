class_name BusinessDef
extends Resource
## 12_data_specs.md, Jobs. Also used for the sim's own businesses (kind, costs, shift).

@export var id: StringName
@export var display_name: String
@export var kind: StringName ## bodega, diner, bar, laundromat, pawn_shop, barber, liquor_store, pizzeria
@export var building: StringName
@export var price: int
@export var legal_income_range: Vector2i ## per day at quality 70
@export var daily_costs: int
@export var shift_start_hour: int = 9
@export var staff_roles: Array[StringName] = []
@export var hands_on_minigames: Array[StringName] = []
@export var laundering_cap: int
