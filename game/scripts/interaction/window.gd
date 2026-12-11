class_name SashWindow
extends Interactable
## A sash window. 03: closed, open, locked, broken; breaking is loud (25 m), a glass cutter is
## quiet but takes 8 s. Locked windows open from the inside side only (the latch is there).

@export var state: StringName = &"closed"
@export var sash: Node3D ## moves up when opened; holds the glass and its collider
@export var glass: MeshInstance3D
@export var inside_dir: Vector3 = Vector3.FORWARD ## local direction of the room side
@export var lift_m: float = 0.55
@export var tap_time_s: float = 0.5
@export var careful_time_s: float = 1.5
@export var noise_tap_m: float = 4.0
@export var noise_careful_m: float = 1.0
@export var noise_break_m: float = 25.0
@export var cutter_time_s: float = 8.0

var _closed_y: float
var _tween: Tween


func _ready() -> void:
	super()
	_closed_y = sash.position.y
	for c: Node in sash.find_children("*", "CollisionObject3D", true, false):
		claim(c as CollisionObject3D)
	if sash is CollisionObject3D:
		claim(sash as CollisionObject3D)
	if state == &"open":
		sash.position.y = _closed_y + lift_m


func get_label(player: Player) -> String:
	match state:
		&"closed":
			return "Open window"
		&"open":
			return "Close window"
		&"locked":
			return "Unlatch" if _player_inside(player) else "Locked"
	return ""


func interact(player: Player, careful: bool) -> void:
	match state:
		&"closed":
			_slide(&"open", careful)
		&"open":
			_slide(&"closed", careful)
		&"locked":
			if _player_inside(player):
				state = &"closed"
				NoiseEvent.emit(&"impact", global_position, noise_careful_m, self, &"switch")


func hit(_player: Player) -> bool:
	if state == &"broken" or state == &"open":
		return false
	smash()
	return true


func smash() -> void:
	if state == &"broken":
		return
	state = &"broken"
	glass.visible = false
	for c: Node in sash.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	NoiseEvent.emit(&"glass", global_position, noise_break_m, self, &"glass_break")


## Quiet entry. The glass cutter tool and its 8 s use arrive with burglary (Phase 8).
func cut() -> void:
	if state == &"broken":
		return
	state = &"broken"
	glass.visible = false
	for c: Node in sash.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)


func _slide(to: StringName, careful: bool) -> void:
	state = to
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(sash, "position:y", _closed_y + (lift_m if to == &"open" else 0.0), careful_time_s if careful else tap_time_s)
	NoiseEvent.emit(&"impact", global_position, noise_careful_m if careful else noise_tap_m, self, &"window_slide")


func _player_inside(player: Player) -> bool:
	var inside: Vector3 = global_basis * inside_dir
	return (player.global_position - global_position).dot(inside) > 0.0
