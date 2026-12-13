class_name VolumeArea
extends Area3D
## Tells the player when they enter a ladder, pipe or water volume. Water also records its surface height.

@export var kind: StringName = &"water"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	# Duck-typed, not "b is Player": a static Player type here would force tools/build_world.gd
	# (which loads this script to place route-kit ladders) to compile player.gd, and through it
	# the Settings autoload, which doesn't exist in that bare SceneTree script's run.
	body_entered.connect(func(b: Node3D) -> void: if b.has_method("set_volume"): b.call("set_volume", kind, self, true))
	body_exited.connect(func(b: Node3D) -> void: if b.has_method("set_volume"): b.call("set_volume", kind, self, false))
