class_name Interactable
extends Node3D
## Base component for everything the player can use. 03_player_and_controls.md, Interaction
## model: a white dot that becomes a short label within 2 m; tap does the normal action, hold
## does the careful one. It sits as a child of the thing it drives; its position is the dot.
## Colliders that should answer the look ray carry meta "interactable" pointing here.

const GROUP: StringName = &"interactable"

@export var enabled: bool = true


func _ready() -> void:
	add_to_group(GROUP)


## Registers a collider so the player's look ray finds this component through it.
func claim(collider: CollisionObject3D) -> void:
	collider.set_meta(&"interactable", self)


static func from_collider(collider: Object) -> Interactable:
	if collider and collider.has_meta(&"interactable"):
		var i: Variant = collider.get_meta(&"interactable")
		if is_instance_valid(i):
			return i
	return null


## Short verb shown when looked at: "Open", "Pick up (TV, 30 kg)". Empty hides the dot.
func get_label(_player: Player) -> String:
	return "Use"


## Tap (careful = false) or hold (careful = true).
func interact(_player: Player, _careful: bool) -> void:
	pass


## Primary action with empty hands while looking at it (kick a door, elbow a window).
## Returns true when it did something.
func hit(_player: Player) -> bool:
	return false
