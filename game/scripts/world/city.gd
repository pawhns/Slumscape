class_name City
extends Node3D
## The whitebox city (Phase 3): streamed chunks, the day-night rig, the player at the motel.
## F6 toggles a debug fly camera at 20 m/s (13_production_plan.md, Phase 3 done-when).

const INDEX_PATH: String = "res://data/world/chunk_index.json"
const SPAWN_PLACE: String = "Harborview Motor Inn" ## 01_world.md: where the player starts
const SPAWN_LOCAL: Vector3 = Vector3(5.15, 0.3, 11.0) ## on the apron outside room 2, in the motel's own space
const FLY_SPEED: float = 20.0 ## a taxi's top speed, the streaming budget's worst case

var rig: LightRig
var player: Player
var streamer: ChunkStreamer
var fly_cam: Camera3D
var materializer: Materializer
var interiors: HouseInteriorStreamer ## kit houses' walk-up interiors, streamed in behind their windows


func _ready() -> void:
	rig = LightRig.new()
	rig.preset = load("res://data/tuning/light_day.tres")
	add_child(rig)
	var dn := DayNight.new()
	dn.rig = rig
	add_child(dn)
	add_child(Rain.new())
	add_child(CityLandmarks.new())   # not streamed: landmarks stand on the skyline from anywhere

	player = Player.new()
	var b: Dictionary = {}
	for rec: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH)) as Dictionary).buildings.values():
		if rec.get("place", "") == SPAWN_PLACE:
			b = rec
	var o: Array = b.hero_origin
	var motel := Transform3D(Basis(Vector3.UP, float(b.hero_yaw)), Vector3(o[0], o[1], o[2]))
	player.position = motel * SPAWN_LOCAL
	player.rotation.y = float(b.hero_yaw) # facing local -Z: the row of doors
	# Frozen until the ground under it has streamed in, or it falls through the world.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(player)

	# before the chunks: it registers every kit house (group "rowhouse") as its chunk enters the tree
	interiors = HouseInteriorStreamer.new()
	interiors.target = player
	add_child(interiors)

	streamer = ChunkStreamer.new()
	streamer.target = player
	add_child(streamer)
	streamer.chunk_loaded.connect(_on_chunk_loaded)
	streamer.update_now()

	materializer = Materializer.new()
	materializer.target = player
	materializer.sim = World.sim
	materializer.can_stand = func(pos: Vector3) -> bool: return streamer.is_loaded(streamer.key_at(pos))
	add_child(materializer)


func _on_chunk_loaded(key: Vector2i) -> void:
	if player.process_mode == Node.PROCESS_MODE_DISABLED and key == streamer.key_at(player.global_position):
		player.process_mode = Node.PROCESS_MODE_INHERIT
		materializer.camera = get_viewport().get_camera_3d()


func _unhandled_input(event: InputEvent) -> void:
	if fly_cam and event is InputEventMouseMotion:
		var r: Vector2 = (event as InputEventMouseMotion).relative * 0.003
		fly_cam.rotation.y -= r.x
		fly_cam.rotation.x = clampf(fly_cam.rotation.x - r.y, -1.5, 1.5)
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F6:
		set_flying(fly_cam == null)


func set_flying(on: bool) -> void:
	if on:
		fly_cam = Camera3D.new()
		fly_cam.add_child(preload("res://scenes/render/print_post.tscn").instantiate()) # same look as on foot
		add_child(fly_cam)
		fly_cam.global_transform = player.head.global_transform
		fly_cam.rotation.z = 0.0
		fly_cam.current = true
		player.process_mode = Node.PROCESS_MODE_DISABLED
		streamer.target = fly_cam
		interiors.target = fly_cam
		materializer.target = fly_cam
		materializer.camera = fly_cam
	elif fly_cam:
		player.global_position = fly_cam.global_position
		player.process_mode = Node.PROCESS_MODE_INHERIT
		streamer.target = player
		interiors.target = player
		materializer.target = player
		materializer.camera = player.find_children("*", "Camera3D", true, false)[0]
		(player.find_children("*", "Camera3D", true, false)[0] as Camera3D).current = true
		fly_cam.queue_free()
		fly_cam = null


func _process(delta: float) -> void:
	if fly_cam == null:
		return
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	fly_cam.global_position += fly_cam.global_basis * Vector3(v.x, 0.0, v.y) * FLY_SPEED * delta
