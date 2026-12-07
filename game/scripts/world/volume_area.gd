class_name VolumeArea
extends Area3D
## Tells the player when they enter a ladder or water volume. Water also records its surface height.

@export var kind: StringName = &"water"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(func(b: Node3D) -> void: if b is Player: (b as Player).set_volume(kind, self, true))
	body_exited.connect(func(b: Node3D) -> void: if b is Player: (b as Player).set_volume(kind, self, false))
