class_name Drawer
extends Interactable
## A drawer: tap slams it, hold slides it slowly and quietly. Child of the sliding body.

@export var is_open: bool = false
@export var slide_m: float = 0.35
@export var tap_time_s: float = 0.18
@export var careful_time_s: float = 1.0
@export var noise_tap_m: float = 5.0 ## 05_npc_ai.md, Hearing: drawer slammed 5 to 12
@export var noise_careful_m: float = 1.0

var _closed_pos: Vector3
var _tween: Tween


func _ready() -> void:
	super()
	var body: Node3D = get_parent()
	_closed_pos = body.position
	for c: Node in body.find_children("*", "CollisionObject3D", true, false):
		claim(c as CollisionObject3D)
	if body is CollisionObject3D:
		claim(body as CollisionObject3D)
	if is_open:
		body.position = _open_pos()


func get_label(_player: Player) -> String:
	return "Close" if is_open else "Open"


func interact(_player: Player, careful: bool) -> void:
	is_open = not is_open
	var body: Node3D = get_parent()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(body, "position", _open_pos() if is_open else _closed_pos, careful_time_s if careful else tap_time_s)
	NoiseEvent.emit(&"impact", global_position, noise_careful_m if careful else noise_tap_m, self, &"drawer")


func _open_pos() -> Vector3:
	return _closed_pos + (get_parent() as Node3D).basis.z * slide_m
