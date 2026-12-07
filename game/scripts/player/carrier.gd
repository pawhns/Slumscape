class_name Carrier
extends Node
## The player's hands. 03_player_and_controls.md, Holding and carrying: one-handed objects in
## the right hand, two-handed ones low and centered (they block the lower view and force walk),
## drop on tap, set down silently on hold, throw by charging primary 0.2 to 1.0 s.
## ponytail: held objects are kinematic and pass through walls; add a sweep if it reads wrong.

const ONE_HAND: Vector3 = Vector3(0.28, -0.28, -0.55)
const TWO_HAND: Vector3 = Vector3(0.0, -0.42, -0.6)

var player: Player
var held: RigidBody3D
var item: ItemDef
var _charge: float = -1.0
var _layers: Vector2i


func _init(p: Player) -> void:
	player = p


func is_holding() -> bool:
	return held != null and is_instance_valid(held)


func two_handed() -> bool:
	return is_holding() and item.hands == 2


func charge_fraction() -> float:
	return 0.0 if _charge < 0.0 else clampf(_charge / player.tuning.throw_charge_max_s, 0.0, 1.0)


func hold(body: RigidBody3D, def: ItemDef) -> void:
	held = body
	item = def
	_layers = Vector2i(body.collision_layer, body.collision_mask)
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0


func physics_tick(delta: float) -> void:
	if not is_holding():
		held = null
		return
	if _charge >= 0.0:
		_charge += delta
	var cam: Camera3D = player.camera
	var target := Transform3D(cam.global_basis, cam.global_transform * (TWO_HAND if item.hands == 2 else ONE_HAND))
	held.global_transform = held.global_transform.interpolate_with(target, minf(1.0, 18.0 * delta))


func start_charge() -> void:
	if is_holding():
		_charge = 0.0


func release_charge() -> void:
	if _charge < 0.0 or not is_holding():
		return
	var t: PlayerMovementTuning = player.tuning
	var c: float = clampf(_charge, t.throw_charge_min_s, t.throw_charge_max_s)
	_charge = -1.0
	var frac: float = (c - t.throw_charge_min_s) / (t.throw_charge_max_s - t.throw_charge_min_s)
	var speed: float = lerpf(t.throw_speed_min, t.throw_speed_max, frac) * (0.6 + 0.4 * player.state.stamina_fraction())
	speed /= 1.0 + item.weight_kg / 15.0
	# Tired arms shake the aim.
	var shake: float = (1.0 - player.state.stamina_fraction()) * 0.08
	var dir: Vector3 = (-player.camera.global_basis.z).rotated(Vector3.UP, randf_range(-shake, shake)).rotated(player.camera.global_basis.x, randf_range(-shake, shake))
	var body: RigidBody3D = _release()
	body.linear_velocity = dir * speed + player.velocity * 0.5
	body.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))


## Tap: let go in front. Hold: set it down on the floor without a sound.
func drop(careful: bool) -> void:
	if not is_holding():
		return
	_charge = -1.0
	if not careful:
		var b: RigidBody3D = _release()
		b.linear_velocity = player.velocity + (-player.global_basis.z) * 0.5
		return
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var front: Vector3 = player.global_position + (-player.global_basis.z) * 0.7
	var q := PhysicsRayQueryParameters3D.create(front + Vector3.UP * 1.2, front + Vector3.DOWN * 0.5, 1)
	var hit: Dictionary = space.intersect_ray(q)
	var floor_y: float = hit.position.y if hit else player.global_position.y
	var b2: RigidBody3D = _release()
	b2.global_transform = Transform3D(Basis(Vector3.UP, player.rotation.y), Vector3(front.x, floor_y + item.graybox_size.y * 0.5 + 0.01, front.z))
	b2.linear_velocity = Vector3.ZERO
	b2.sleeping = true


## Puts a one-handed item in the bag or pockets. Returns false when there is no room.
func stow() -> bool:
	if not is_holding() or item.hands != 1:
		return false
	if player.inventory.add(item) == &"":
		return false
	held.queue_free()
	held = null
	return true


func _release() -> RigidBody3D:
	var b: RigidBody3D = held
	held = null
	b.collision_layer = _layers.x
	b.collision_mask = _layers.y
	b.freeze = false
	return b
