class_name ItemDef
extends Resource
## 12_data_specs.md, Item definitions.

@export var id: StringName
@export var display_name: String
@export var category: StringName ## tool, loot, food, supply, product, key, cash, document, weapon, clothing
@export var weight_kg: float = 0.1
@export var volume_l: float = 0.1
@export var hands: int = 0 ## 0 pocket, 1 one-handed, 2 two-handed
@export var street_value: int = 0
@export var conspicuousness: float = 0.0
@export var illegal: bool = false
@export var stack_max: int = 1
@export var model: PackedScene
@export var icon: Texture2D
@export var tags: Array[StringName] = []
@export var graybox_size: Vector3 = Vector3(0.2, 0.2, 0.2) ## stand-in box until the model exists
@export var graybox_color: Color = Color(0.5, 0.5, 0.5)
