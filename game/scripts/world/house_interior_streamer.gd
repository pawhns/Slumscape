class_name HouseInteriorStreamer
extends Node
## Brings a row house's interior in while its windows are in close view, not only at its door, and
## takes it out again. 11_technical_architecture.md, World streaming, "Seeing in through windows":
## on load the interior is built behind the facade (InteriorAssembler.build_house) and the glass
## turns see-through with real blinds (HouseWindows.set_see_through); on unload the furniture and
## blind state go into the building record first. Beyond load range the glass draws its stand-in
## room, so nothing pops except the lamps.
## A house joins by itself when it enters the tree in group "rowhouse" with meta "building_id"
## (HouseAssembler sets both when the spec has "building_id"; chunk scenes carry them), and leaves
## when it exits, so chunk streaming needs no other hook. Its record is the sim's building record
## (World.sim.buildings) when the sim knows it, else one kept here. register() is for study scenes.

signal interior_loaded(house: Node3D)
signal interior_unloaded(house: Node3D)

const WORLD_TUNING: String = "res://data/tuning/world_build.tres"

@export var tuning: HouseInteriorTuning = preload("res://data/tuning/house_interiors.tres")
@export var target: Node3D ## usually the player
@export var camera: Camera3D ## when set, an opening must be in its view to bring a house in
@export var lamps_follow_clock: bool = true ## off: every floor lamp stays on (review shots)

const GROUP: StringName = &"rowhouse"

var _houses: Array[Dictionary] = [] ## {house, id, record, d}
var _local_records: Dictionary = {} ## building id -> BuildingRecord, for houses the sim doesn't know
var _timer: float = 0.0
var _lit_share: float = 0.35
var _lit_by_hour: PackedFloat32Array = []


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		_on_node_added(n)
	var wt: Resource = load(WORLD_TUNING)
	if wt:
		_lit_share = float(wt.get("lit_window_share"))
		_lit_by_hour = wt.get("lit_by_hour")


func register(house: Node3D, house_id: StringName, record: BuildingRecord) -> void:
	if is_registered(house):
		return
	_houses.append({"house": house, "id": house_id, "record": record, "d": INF})


func is_registered(house: Node3D) -> bool:
	return _houses.any(func(e: Dictionary) -> bool: return e.house == house)


## The building record for an id: the sim's when it has one, else kept here for the session.
func record_for(building_id: StringName) -> BuildingRecord:
	var world: Node = get_tree().root.get_node_or_null("World")
	if world and world.get("sim") and (world.sim.buildings as Dictionary).has(building_id):
		return world.sim.buildings[building_id]
	if not _local_records.has(building_id):
		var r := BuildingRecord.new()
		r.id = building_id
		_local_records[building_id] = r
	return _local_records[building_id]


func _on_node_added(n: Node) -> void:
	if n is Node3D and n.is_in_group(GROUP) and n.has_meta("building_id"):
		var id := StringName(n.get_meta("building_id"))
		register(n, id, record_for(id))


## Leaving the tree (its chunk streamed out): keep its state in the record and forget it. Nodes are
## not freed here, the tree is busy removing them.
func _on_node_removed(n: Node) -> void:
	if not (n is Node3D and n.is_in_group(GROUP)):
		return
	for i: int in _houses.size():
		if _houses[i].house == n:
			if is_loaded(n):
				InteriorAssembler.save_house(_houses[i].id, n, _houses[i].record)
				HouseWindows.keep_blinds(n, _houses[i].record)
			_houses.remove_at(i)
			return


## Takes the house's interior out (state kept) and stops watching it. Call before freeing a house.
func unregister(house: Node3D) -> void:
	for i: int in _houses.size():
		if _houses[i].house == house:
			if is_loaded(house):
				_unload(_houses[i])
			_houses.remove_at(i)
			return


static func is_loaded(house: Node3D) -> bool:
	return house.get_node_or_null("interior") != null


func loaded_count() -> int:
	var n: int = 0
	for e: Dictionary in _houses:
		if is_loaded(e.house):
			n += 1
	return n


## What a save calls: copies furniture and blinds of every loaded house into its record.
func keep_all() -> void:
	for e: Dictionary in _houses:
		if is_loaded(e.house):
			InteriorAssembler.save_house(e.id, e.house, e.record)
			HouseWindows.keep_blinds(e.house, e.record)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = tuning.update_interval_s
		update_now()


## Loads what is close and in view, unloads what is far. Public so tests and teleports can force it.
func update_now() -> void:
	var here: Vector3 = target.global_position
	var wanted: Array[Dictionary] = []
	for e: Dictionary in _houses:
		e.d = _opening_distance(e.house, here)
		if is_loaded(e.house):
			if e.d > tuning.unload_radius_m:
				_unload(e)
		elif e.d <= tuning.load_radius_m and _in_view(e.house):
			wanted.append(e)
	wanted.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.d < q.d)
	var builds: int = 0
	for e: Dictionary in wanted:
		if builds >= tuning.builds_per_tick:
			break
		if loaded_count() >= tuning.max_loaded:
			var far: Dictionary = _farthest_loaded()
			if far.is_empty() or far.d <= e.d:
				break
			_unload(far)
		_load(e)
		builds += 1
	_update_lamps()


func _load(e: Dictionary) -> void:
	InteriorAssembler.build_house(e.id, e.house, e.record, tuning)
	HouseWindows.set_see_through(e.house, true, e.record)
	interior_loaded.emit(e.house)


func _unload(e: Dictionary) -> void:
	var house: Node3D = e.house
	InteriorAssembler.save_house(e.id, house, e.record)
	HouseWindows.set_see_through(house, false, e.record)
	house.get_node("interior").free()
	interior_unloaded.emit(house)


func _farthest_loaded() -> Dictionary:
	var far: Dictionary = {}
	for e: Dictionary in _houses:
		if is_loaded(e.house) and (far.is_empty() or e.d > far.d):
			far = e
	return far


## Distance from p to the house's nearest window or door, so a wide front is judged by what you see.
func _opening_distance(house: Node3D, p: Vector3) -> float:
	var best: float = INF
	var xf: Transform3D = house.global_transform
	for a: Dictionary in house.get_meta("anchors", []):
		if a.kind == "basement":
			continue
		best = minf(best, p.distance_to(xf * (a.o as Vector3)))
	return best


func _in_view(house: Node3D) -> bool:
	if camera == null:
		return true
	var xf: Transform3D = house.global_transform
	for a: Dictionary in house.get_meta("anchors", []):
		var p: Vector3 = xf * ((a.o as Vector3) + Vector3.UP * float(a.h) * 0.5)
		if camera.is_position_in_frustum(p):
			return true
	return false


## One lamp per floor, lit like the windows are (WorldBuildTuning.lit_by_hour times
## lit_window_share), each floor rolled from its unit id so it is the same household every night.
func _update_lamps() -> void:
	var on_share: float = 1.0
	if lamps_follow_clock and _lit_by_hour.size() == 24:
		# the game clock itself (DayNight feeds the shaders' clock_hour from it); reading the shader
		# global back is editor-only and stalls the renderer
		var clock: Node = get_node_or_null("/root/GameClock")
		var hour: float = float(int(clock.get("total_minutes")) % 1440) / 60.0 if clock else 21.0
		var h0: int = int(floor(hour)) % 24
		on_share = _lit_share * lerpf(_lit_by_hour[h0], _lit_by_hour[(h0 + 1) % 24], fmod(hour, 1.0))
	for e: Dictionary in _houses:
		var interior: Node = e.house.get_node_or_null("interior")
		if interior == null:
			continue
		for unit: Node in interior.get_children():
			var lamp: OmniLight3D = unit.get_node_or_null("lamp")
			if lamp:
				lamp.visible = float(hash(unit.name) % 1000) / 1000.0 < on_share
