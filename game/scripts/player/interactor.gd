class_name Interactor
extends Node
## The look ray and the tap/hold rule. 03_player_and_controls.md, The rule and Tap versus hold:
## a press shorter than the hold threshold is a tap; crossing the threshold fires the careful
## version at once, so a careful door starts easing while the button is still down.

const DOT_RANGE_M: float = 6.0
const OCCLUSION_EVERY_S: float = 0.15

var player: Player
var target: Interactable
var visible_dots: Array[Interactable] = [] ## within range, on screen, not behind walls
var _press_t: float = -1.0
var _fired_careful: bool = false
var _occlusion_t: float = 0.0


func _init(p: Player) -> void:
	player = p


func physics_tick(delta: float) -> void:
	target = _ray_target()
	_occlusion_t -= delta
	if _occlusion_t <= 0.0:
		_occlusion_t = OCCLUSION_EVERY_S
		_refresh_dots()
	if _press_t >= 0.0:
		_press_t += delta
		if not _fired_careful and _press_t >= player.tuning.hold_threshold_s:
			_fired_careful = true
			_use(true)


func press() -> void:
	_press_t = 0.0
	_fired_careful = false


func release() -> void:
	if _press_t >= 0.0 and not _fired_careful:
		_use(false)
	_press_t = -1.0


func label_for(i: Interactable) -> String:
	return i.get_label(player) if i.enabled else ""


func _use(careful: bool) -> void:
	if target and target.enabled and target.get_label(player) != "":
		target.interact(player, careful)


func _ray_target() -> Interactable:
	var cam: Camera3D = player.camera
	var from: Vector3 = cam.global_position
	var to: Vector3 = from - cam.global_basis.z * player.tuning.interact_range_m
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	return Interactable.from_collider(hit.collider) if hit else null


## Dots show only for things you could actually see: no highlights through walls.
func _refresh_dots() -> void:
	visible_dots.clear()
	var cam: Camera3D = player.camera
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for n: Node in player.get_tree().get_nodes_in_group(Interactable.GROUP):
		var i: Interactable = n
		if not i.enabled or not i.is_visible_in_tree():
			continue
		var p: Vector3 = i.global_position
		if cam.global_position.distance_to(p) > DOT_RANGE_M or cam.is_position_behind(p):
			continue
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 1 | 4)
		q.exclude = [player.get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if hit and Interactable.from_collider(hit.collider) != i and hit.position.distance_to(p) > 0.15:
			continue
		visible_dots.append(i)
