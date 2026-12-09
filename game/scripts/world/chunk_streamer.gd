class_name ChunkStreamer
extends Node3D
## Loads chunk scenes around the player in the background and frees far ones.
## Each chunk is a base scene from the world builder plus an optional dress scene (11, World streaming).

signal chunk_loaded(key: Vector2i)
signal chunk_unloaded(key: Vector2i)

const INDEX_PATH: String = "res://data/world/chunk_index.json"

@export var tuning: StreamingTuning = preload("res://data/tuning/streaming.tres")
@export var target: Node3D ## usually the player

var chunk_size: float = 60.0
var origin: Vector3 = Vector3.ZERO ## world position of chunk (0, 0)'s corner; world units are absolute map metres
var _paths: Dictionary = {} ## Vector2i -> base scene path
var _loaded: Dictionary = {} ## Vector2i -> Node3D
var _pending: Dictionary = {} ## Vector2i -> [path, ...] requested from the loader
var _ready_to_add: Array[Vector2i] = []
var _timer: float = 0.0
var _last_pos: Vector3
var _velocity: Vector3


func _ready() -> void:
	load_index(INDEX_PATH)
	if target:
		_last_pos = target.global_position


func load_index(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	chunk_size = float(data.get("chunk_size_m", chunk_size))
	var o: Dictionary = data.get("world_offset", {"x": 0.0, "z": 0.0})
	origin = Vector3(float(o.x), 0.0, float(o.z))
	for c: Dictionary in data.get("chunks", []):
		_paths[Vector2i(int(c.ix), int(c.iz))] = String(c.scene)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	# Measured, not read from the body, so it works for the player, a car or a debug camera.
	_velocity = _velocity.lerp((target.global_position - _last_pos) / maxf(delta, 0.0001), 0.2)
	_last_pos = target.global_position
	_timer -= delta
	if _timer <= 0.0:
		_timer = tuning.update_interval_s
		update_now()
	_poll()


## Requests what should be loaded and frees what should not. Public so tests and teleports can force it.
func update_now() -> void:
	var here: Vector3 = target.global_position
	var ahead: Vector3 = here + _velocity * tuning.lead_s
	for key: Vector2i in _paths:
		var d: float = minf(_dist(key, here), _dist(key, ahead))
		if d <= tuning.load_radius_m and not _loaded.has(key) and not _pending.has(key):
			_request(key)
		elif d > tuning.unload_radius_m and _loaded.has(key):
			_loaded[key].queue_free()
			_loaded.erase(key)
			chunk_unloaded.emit(key)


func is_loaded(key: Vector2i) -> bool:
	return _loaded.has(key)


func key_at(pos: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x - origin.x) / chunk_size), floori((pos.z - origin.z) / chunk_size))


func loaded_keys() -> Array:
	return _loaded.keys()


func _dist(key: Vector2i, p: Vector3) -> float:
	var c: Vector3 = origin + Vector3((key.x + 0.5) * chunk_size, 0.0, (key.y + 0.5) * chunk_size)
	return Vector2(c.x - p.x, c.z - p.z).length()


## Headless runs (tests, tools) use the dummy renderer, whose mesh storage races when imported
## meshes (the .glb props) load on a worker thread, so they load chunks on the main thread.
var _threaded: bool = DisplayServer.get_name() != "headless"


func _request(key: Vector2i) -> void:
	var paths: Array[String] = [_paths[key]]
	var dress: String = String(_paths[key]).replace("_base.tscn", "_dress.tscn")
	if ResourceLoader.exists(dress):
		paths.append(dress)
	if _threaded:
		for p: String in paths:
			ResourceLoader.load_threaded_request(p)
	_pending[key] = paths


func _poll() -> void:
	for key: Vector2i in _pending.keys():
		var done: bool = true
		for p: String in _pending[key]:
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				done = false
		if done and not _ready_to_add.has(key):
			_ready_to_add.append(key)
	var budget: int = tuning.max_instantiations_per_frame
	while budget > 0 and not _ready_to_add.is_empty():
		var key: Vector2i = _ready_to_add.pop_front()
		if _dist(key, target.global_position) > tuning.unload_radius_m:
			_pending.erase(key) # the player left before it finished loading
			continue
		var root := Node3D.new()
		root.name = "chunk_%d_%d" % [key.x, key.y]
		for p: String in _pending[key]:
			var scene: PackedScene = ResourceLoader.load_threaded_get(p) if _threaded else load(p)
			if scene:
				root.add_child(scene.instantiate())
		_pending.erase(key)
		add_child(root)
		_loaded[key] = root
		chunk_loaded.emit(key)
		budget -= 1
