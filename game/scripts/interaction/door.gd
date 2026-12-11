class_name Door
extends Interactable
## 03_player_and_controls.md, Doors, windows and locks. Child of the hinge node; swings it.
## States: closed, ajar, open, locked, jammed, broken. Kicks to break: hollow 1, solid 3, steel never.

const KICKS: Dictionary = {&"hollow": 1, &"solid": 3, &"steel": 0}

@export var state: StringName = &"closed"
@export var material: StringName = &"hollow"
@export var key_id: StringName ## item that unlocks it; empty means no key opens it
@export var open_angle_deg: float = 95.0
@export var ajar_angle_deg: float = 18.0
@export var closed_angle_deg: float = 0.0 ## the hinge's resting yaw, for doors in rotated walls
@export var tap_time_s: float = 0.45
@export var careful_time_s: float = 1.5 ## 03: eases a door open over 1.5 s with no creak
@export var noise_tap_m: float = 6.0
@export var noise_careful_m: float = 1.0
@export var noise_push_m: float = 8.0
@export var noise_kick_m: float = 20.0
@export var noise_rattle_m: float = 3.0

var kicks_taken: int = 0
var _tween: Tween


func _ready() -> void:
	super()
	for c: Node in get_parent().find_children("*", "CollisionObject3D", true, false):
		claim(c as CollisionObject3D)
		# We swing the hinge, not the slab. A synced AnimatableBody only tracks its own local
		# transform, so its collision would stay shut while the mesh swings open.
		if c is AnimatableBody3D:
			(c as AnimatableBody3D).sync_to_physics = false
	_set_angle(_angle_for(state), 0.0)


func get_label(player: Player) -> String:
	match state:
		&"closed", &"ajar":
			if player.carrier.two_handed():
				return "Push open (loud)" if state == &"ajar" else "Hands full"
			return "Open"
		&"open":
			return "Close"
		&"locked":
			return "Unlock" if key_id != &"" and player.inventory.count(key_id) > 0 else "Locked"
		&"jammed":
			return "Jammed"
	return ""


func interact(player: Player, careful: bool) -> void:
	match state:
		&"closed", &"ajar":
			if player.carrier.two_handed():
				if state == &"ajar":
					push(player)
				return
			_swing(&"open", careful)
		&"open":
			_swing(&"closed", careful)
		&"locked":
			if key_id != &"" and player.inventory.count(key_id) > 0:
				state = &"closed"
				NoiseEvent.emit(&"door", global_position, noise_careful_m, self, &"door_unlock")
			else:
				NoiseEvent.emit(&"door", global_position, noise_rattle_m, self, &"door_rattle")


## Shoving an ajar door with a carried object: it opens, loudly.
func push(_player: Player) -> void:
	if state == &"ajar":
		_swing(&"open", false)
		NoiseEvent.emit(&"door", global_position, noise_push_m, self, &"door_open")


func hit(_player: Player) -> bool:
	if state == &"open" or state == &"broken":
		return false
	kicks_taken += 1
	NoiseEvent.emit(&"door", global_position, noise_kick_m, self, &"door_kick")
	var needed: int = KICKS.get(material, 3)
	if needed > 0 and kicks_taken >= needed:
		state = &"broken"
		_set_angle(open_angle_deg, 0.15)
	return true


func _swing(to: StringName, careful: bool) -> void:
	state = to
	_set_angle(_angle_for(to), careful_time_s if careful else tap_time_s)
	NoiseEvent.emit(&"door", global_position, noise_careful_m if careful else noise_tap_m, self, &"door_close" if to == &"closed" else &"door_open")


func _angle_for(s: StringName) -> float:
	match s:
		&"open", &"broken":
			return open_angle_deg
		&"ajar":
			return ajar_angle_deg
	return closed_angle_deg


func _set_angle(deg: float, time: float) -> void:
	var hinge: Node3D = get_parent()
	if _tween:
		_tween.kill()
	if time <= 0.0:
		hinge.rotation_degrees.y = deg
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(hinge, "rotation_degrees:y", deg, time)
