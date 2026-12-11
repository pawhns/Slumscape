class_name LightSwitch
extends Interactable
## Flips the lights it lists. A click anyone in the room can hear.

@export var lights: Array[Light3D] = []
@export var is_on: bool = true
@export var noise_m: float = 1.0


func _ready() -> void:
	super()
	for c: Node in get_parent().find_children("*", "CollisionObject3D", true, false):
		claim(c as CollisionObject3D)
	if get_parent() is CollisionObject3D:
		claim(get_parent() as CollisionObject3D)
	_apply()


func get_label(_player: Player) -> String:
	return "Lights off" if is_on else "Lights on"


func interact(_player: Player, _careful: bool) -> void:
	is_on = not is_on
	_apply()
	NoiseEvent.emit(&"impact", global_position, noise_m, self, &"switch")


func _apply() -> void:
	for l: Light3D in lights:
		l.visible = is_on
