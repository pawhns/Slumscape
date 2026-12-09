class_name DayNight
extends Node
## Drives a LightRig from the game clock and the district the camera is in. Each district has its
## own light (data/tuning/districts/<slug>.tres, a DayNightCycle; 10_art_direction.md, District
## light); crossing a border fades from one to the next. Districts without a file use `cycle`.

const DISTRICTS_JSON: String = "res://data/world/districts.json"
const CYCLE_DIR: String = "res://data/tuning/districts/%s.tres"

@export var cycle: DayNightCycle = preload("res://data/tuning/day_night.tres")
@export var rig: LightRig
@export var fade_s: float = 4.0 ## border crossfade, long enough not to pop
@export var check_s: float = 0.5 ## how often the camera's district is looked up

var _districts: Array[Dictionary] = [] # {slug, polygon: PackedVector2Array, cycle}
var _from: DayNightCycle
var _to: DayNightCycle
var _fade: float = 1.0
var _since_check: float = 0.0
var _slug: StringName = &""


func _ready() -> void:
	_from = cycle
	_to = cycle
	_load_districts()
	GameClock.minute_passed.connect(func(_m: int) -> void: _apply())
	_apply()


func _process(delta: float) -> void:
	_since_check += delta
	if _since_check >= check_s:
		_since_check = 0.0
		var d: Dictionary = _district_at_camera()
		if not d.is_empty() and d.slug != _slug:
			_slug = d.slug
			Events.district_entered.emit(_slug)
		var here: DayNightCycle = d.get("cycle", _to)
		if here != _to:
			_from = _current_or_to()
			_to = here
			_fade = 0.0
	if _fade < 1.0:
		_fade = minf(_fade + delta / fade_s, 1.0)
		_apply()


func _apply() -> void:
	if rig == null:
		return
	var m: int = GameClock.total_minutes % (24 * 60)
	if _fade >= 1.0 or _from == _to:
		rig.apply(_to.preset_at(m))
	else:
		rig.apply(LightPreset.blended(_from.preset_at(m), _to.preset_at(m), smoothstep(0.0, 1.0, _fade)))


## Mid-fade, the cycle we're leaving is whichever we were heading to; a fade restarts from there.
func _current_or_to() -> DayNightCycle:
	return _to if _fade >= 0.5 else _from


## Empty off every outline (river, sea): the light and the district stay as they were.
func _district_at_camera() -> Dictionary:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	for d: Dictionary in _districts:
		if Geometry2D.is_point_in_polygon(p, d.polygon):
			return d
	return {}


func _load_districts() -> void:
	if not FileAccess.file_exists(DISTRICTS_JSON):
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DISTRICTS_JSON))
	for d: Dictionary in data.districts:
		var poly := PackedVector2Array()
		for pt: Array in d.polygon:
			poly.append(Vector2(float(pt[0]), float(pt[1])))
		var path: String = CYCLE_DIR % String(d.slug)
		var c: DayNightCycle = load(path) if ResourceLoader.exists(path) else cycle
		_districts.append({"slug": StringName(String(d.slug)), "polygon": poly, "cycle": c})
