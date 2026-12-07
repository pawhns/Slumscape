class_name DistrictDef
extends Resource
## 12_data_specs.md, World definitions. Blocks, buildings and businesses are held here
## directly so a whole district loads as one resource.

@export var id: StringName
@export var display_name: String
@export var population_capacity: int = 150
@export var police_response_s: int = 120
@export var fog_colors: Dictionary = {}
@export var chunk_scenes: Array[PackedScene] = []
@export var blocks: Array[BlockDef] = []
@export var buildings: Array[BuildingDef] = []
@export var businesses: Array[BusinessDef] = []
