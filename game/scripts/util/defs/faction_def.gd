class_name FactionDef
extends Resource
## 12_data_specs.md, Factions.

@export var id: StringName
@export var display_name: String
@export var color: Color
@export var starting_treasury: int
@export var starting_turf: Array[StringName] = [] ## corner ids
@export var starting_members: int = 6
@export var goals: Dictionary = {} ## expand, defend, retaliate, get_rich, go_legit, lie_low -> weight
@export var street_crimes: Array[StringName] = [] ## offline crimes its soldiers commit: mugging, robbery
@export var products_sold: Array[StringName] = []
@export var wholesale_rate: float = 0.4
@export var consignment_rate: float = 0.6
@export var contact_npc: StringName
