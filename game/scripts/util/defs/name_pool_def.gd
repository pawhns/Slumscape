class_name NamePoolDef
extends Resource
## Names the sim draws from when it makes people, cars, businesses and new crews.

@export var first_names: PackedStringArray
@export var last_names: PackedStringArray
@export var nicknames: PackedStringArray
@export var car_models: PackedStringArray
@export var street_names: PackedStringArray
@export var crew_suffixes: PackedStringArray
@export var business_names: Dictionary = {} ## kind -> PackedStringArray
