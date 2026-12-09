class_name Materializer
extends Node3D
## Materialization bridge (Phase 3). 11_technical_architecture.md, Materialization bridge.
## 04_alife.md, Two levels of simulation: citizens within the online radius get a simple
## capsule body that walks the baked navmesh toward their sim destination; citizens who
## leave write their position back to the record and free their body. Never two bodies for
## one citizen. City wires target, camera and sim; see class doc on `sim` for the lines.

@export var tuning: MaterializerTuning = preload("res://data/tuning/materializer.tres")
@export var target: Node3D ## usually the player
@export var camera: Camera3D ## never spawn or despawn inside its frustum
var can_stand: Callable ## optional (pos) -> bool: false where the ground has not streamed in yet
var sim: SimWorld ## set by City to World.sim; plain var because SimWorld is RefCounted, not a Resource

const LAYER_NPC: int = 1 << 4
const MASK_GROUND: int = 1 | (1 << 3) ## World and Drivable Road

var _bodies: Dictionary = {} ## citizen id -> CharacterBody3D
var _timer: float = 0.0


func _physics_process(delta: float) -> void:
	if target == null or sim == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = tuning.update_interval_s
		update_now()
	for id: StringName in _bodies:
		_step(_bodies[id])


## Scans every active citizen and spawns/despawns as needed. Public so tests can force it.
func update_now() -> void:
	for c: CitizenRecord in sim.active_citizens():
		var pos: Vector3 = _sim_position(c)
		var dist: float = pos.distance_to(target.global_position)
		# Whitebox buildings have no interiors yet, so only citizens out on the street get a
		# body; one who has arrived walks to the door and goes back to the sim there.
		# ponytail: indoor citizens stay abstract; embody them in their unit when the player
		# enters it (Phase 4, with homes).
		var outdoors: bool = c.activity == &"travel"
		if _bodies.has(c.id):
			var body: CharacterBody3D = _bodies[c.id]
			var arrived: bool = not outdoors and (body.get_node(^"Agent") as NavigationAgent3D).is_navigation_finished()
			if arrived or body.global_position.distance_to(target.global_position) > tuning.despawn_radius_m:
				_dematerialize(c)
		elif outdoors and dist <= tuning.spawn_radius_m and _can_spawn_at(pos):
			_materialize(c, pos)


func is_materialized(id: StringName) -> bool:
	return _bodies.has(id)


## Where a citizen's abstract state puts them in world metres. Travel blends from/to over
## the schedule window, matching scripts/debug/sim_map_view.gd's 2D citizen_screen.
func _sim_position(c: CitizenRecord) -> Vector3:
	var p: Vector2
	if c.activity == &"travel" and c.next_wake > c.travel_start:
		var span: float = maxf(1.0, c.next_wake - c.travel_start)
		p = sim.pos_of(c.travel_from).lerp(sim.pos_of(c.travel_to), clampf(float(sim.now - c.travel_start) / span, 0.0, 1.0))
	else:
		p = sim.pos_of(c.location)
	return Vector3(p.x, target.global_position.y, p.y)


func _can_spawn_at(pos: Vector3) -> bool:
	if pos.distance_to(target.global_position) < tuning.no_spawn_radius_m:
		return false
	if can_stand.is_valid() and not can_stand.call(pos):
		return false # nothing to stand on yet: the body would fall through the world
	return camera == null or not camera.is_position_in_frustum(pos)


func _materialize(c: CitizenRecord, pos: Vector3) -> void:
	# Everyone at one place shares one sim point: spread them so they don't stand inside each
	# other, seeded by id so the same citizen lands in the same spot every time.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id)
	pos += Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * tuning.spawn_scatter_m
	# The sim walks a straight line between buildings; the body starts on the nearest
	# walkable ground instead of inside a block or on a roof.
	var nav_map: RID = get_world_3d().navigation_map
	var on_mesh: Vector3 = Vector3.ZERO
	if NavigationServer3D.map_get_iteration_id(nav_map) > 0:
		on_mesh = NavigationServer3D.map_get_closest_point(nav_map, Vector3(pos.x, 0.0, pos.z))
	if on_mesh != Vector3.ZERO and Vector2(on_mesh.x - pos.x, on_mesh.z - pos.z).length() <= tuning.max_snap_m:
		pos = on_mesh
	else:
		pos.y = 0.0 # bodies have no gravity: off the navmesh, stand at street level, not the player's height
	var body: CharacterBody3D = _build_body()
	add_child(body) # must be in the tree before global_position can be set
	body.global_position = pos
	_bodies[c.id] = body
	_retarget(body, c)


func _dematerialize(c: CitizenRecord) -> void:
	var body: CharacterBody3D = _bodies.get(c.id)
	if body == null:
		return
	c.last_pos = [body.global_position.x, body.global_position.y, body.global_position.z]
	_bodies.erase(c.id)
	remove_child(body) # drop the link now so a re-spawn this same tick never sees two bodies
	body.queue_free()


func _retarget(body: CharacterBody3D, c: CitizenRecord) -> void:
	var agent: NavigationAgent3D = body.get_node(^"Agent")
	var dest: Vector2 = sim.pos_of(c.travel_to) if c.activity == &"travel" else sim.pos_of(c.location)
	agent.target_position = Vector3(dest.x, body.global_position.y, dest.y)


## ponytail: velocity-toward-next-point, no slopes/avoidance/animation. Upgrade to a proper
## locomotion state machine when NPCs need more than walking a path.
func _step(body: CharacterBody3D) -> void:
	var agent: NavigationAgent3D = body.get_node(^"Agent")
	if agent.is_navigation_finished():
		body.velocity = Vector3.ZERO
	else:
		var to_next: Vector3 = agent.get_next_path_position() - body.global_position
		to_next.y = 0.0
		body.velocity = to_next.normalized() * tuning.walk_speed_mps if to_next.length() > 0.05 else Vector3.ZERO
	body.move_and_slide()


func _build_body() -> CharacterBody3D:
	var body := CharacterBody3D.new()
	# Citizens walk through each other for now: capsules that collide shove whole crowds sideways.
	body.collision_layer = LAYER_NPC
	body.collision_mask = MASK_GROUND
	var capsule := CapsuleMesh.new()
	capsule.height = 1.75
	capsule.radius = 0.3
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.position.y = capsule.height * 0.5
	body.add_child(mesh)
	var shape := CapsuleShape3D.new()
	shape.height = capsule.height
	shape.radius = capsule.radius
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = capsule.height * 0.5
	body.add_child(col)
	var agent := NavigationAgent3D.new()
	agent.name = "Agent"
	agent.path_desired_distance = 0.5
	agent.target_desired_distance = 0.5
	body.add_child(agent)
	return body
