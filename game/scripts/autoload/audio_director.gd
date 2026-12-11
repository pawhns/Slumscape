extends Node
## 09_ui_audio.md Audio, docs/plans/sound.md: buses, the city's beds, and the sound of everything the
## player does. It only listens (Events.noise_emitted, sound_cue, district_entered), so no gameplay
## system calls it. What plays and how loud is data: data/audio/sound_bank.tres.

const BANK: SoundBank = preload("res://data/audio/sound_bank.tres")
const AUDIO_DIR: String = "res://assets/audio/"
const BUSES: Array[StringName] = [&"Ambience", &"Weather", &"World", &"Player"]
const WORLD_VOICES: int = 12
const PLAYER_VOICES: int = 4
const TICK_S: float = 0.25

var _streams: Dictionary = {} ## key -> Array[AudioStream] (empty when no file exists)
var _world: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _beds: Dictionary = {} ## key -> AudioStreamPlayer
var _bed_level: Dictionary = {} ## key -> 0..1, eased toward its target
var _world_i: int = 0
var _flat_i: int = 0
var _district: StringName = &""
var _under_roof: bool = false
var _wet: float = 0.0
var _tick: float = 0.0
var _next_distant: float = 30.0
var _lowpass: AudioEffectLowPassFilter
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2003
	for b: StringName in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, &"Master")
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Weather"), _lowpass)
	for i in WORLD_VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"World"
		p.unit_size = 6.0
		p.max_distance = 60.0
		add_child(p)
		_world.append(p)
	for i in PLAYER_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Player"
		add_child(p)
		_flat.append(p)
	for key: String in BANK.beds:
		var list: Array = _variants(key)
		if list.is_empty():
			continue
		var p := AudioStreamPlayer.new()
		p.stream = _looped(list[0])
		p.bus = &"Weather" if key.begins_with("amb_rain") or key in ["amb_downpour", "amb_drizzle", "amb_gutter"] else &"Ambience"
		p.volume_db = -80.0
		add_child(p)
		p.play()
		_beds[key] = p
		_bed_level[key] = 0.0
	Events.noise_emitted.connect(_on_noise)
	Events.sound_cue.connect(_on_cue)
	Events.district_entered.connect(func(slug: StringName) -> void: _district = slug)


func _on_noise(n: NoiseEvent) -> void:
	var key: StringName = n.sound if n.sound != &"" else n.type
	if not BANK.sounds.has(key):
		key = &"step_concrete" if String(key).begins_with("step_") else key # untextured surfaces (building tops) are concrete
	var is_player: bool = n.source is Player
	_play(key, n.position, n.radius, is_player)
	if is_player and n.type == &"footstep" and String(key).begins_with("step_") and key != &"step_puddle" \
			and _wet > BANK.wet_step_from and not _under_roof:
		_play(&"step_wet", n.position, n.radius, true, BANK.wet_step_db + linear_to_db(clampf(_wet, 0.3, 1.0)) - float(BANK.sounds[&"step_wet"].db))


func _on_cue(key: StringName, position: Vector3) -> void:
	_play(key, position, 0.0, position == Vector3.INF)


## extra_db shifts the bank's level (the wet layer sits under the step it belongs to).
func _play(key: StringName, position: Vector3, radius: float, flat: bool, extra_db: float = 0.0) -> void:
	var e: Dictionary = BANK.sounds.get(key, {})
	var list: Array = _variants(key)
	if e.is_empty() or list.is_empty():
		return
	var db: float = float(e.db) + extra_db
	if float(e.ref_m) > 0.0 and radius > 0.0:
		db += clampf(linear_to_db(radius / float(e.ref_m)), -14.0, 6.0) # the AI's radius is the player's loudness
	var pitch: float = 1.0 + _rng.randf_range(-float(e.pitch), float(e.pitch))
	var stream: AudioStream = list[_rng.randi() % list.size()]
	if flat or e.bus == "Player":
		var p: AudioStreamPlayer = _flat[_flat_i]
		_flat_i = (_flat_i + 1) % _flat.size()
		p.bus = StringName(e.bus)
		p.stream = stream
		p.volume_db = db
		p.pitch_scale = pitch
		p.play()
	else:
		var p: AudioStreamPlayer3D = _world[_world_i]
		_world_i = (_world_i + 1) % _world.size()
		p.bus = StringName(e.bus)
		p.stream = stream
		p.volume_db = db
		p.pitch_scale = pitch
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED if e.bus == "Ambience" else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.global_position = position
		p.play()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK_S
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam:
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + Vector3.UP * 40.0, 1)
		_under_roof = not cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	var hour: float = float(GameClock.total_minutes % 1440) / 60.0
	var night: float = clampf(maxf(hour - 20.0, 6.0 - hour), 0.0, 1.0) # dusk 20 to 21, dawn 5 to 6
	var target: Dictionary = {
		&"amb_city_day": 1.0 - night, &"amb_city_night": night,
		&"amb_harbor": 1.0 if _district in BANK.harbor_districts else 0.0,
	}
	if World.sim:
		var s: Dictionary = World.sim.weather.sample(GameClock.total_minutes % 1440)
		_wet = float(s.wet)
		var rain: float = float(s.rain)
		var out: float = BANK.indoor_weather_scale if _under_roof else 1.0
		target[&"amb_rain"] = rain * out if s.state == &"rain" else 0.0
		target[&"amb_downpour"] = rain * out if s.state == &"downpour" else 0.0
		target[&"amb_drizzle"] = rain * out if s.state == &"drizzle" else 0.0
		target[&"amb_rain_roof"] = rain if _under_roof else 0.0
		target[&"amb_gutter"] = 0.0 if _under_roof else _wet
	_lowpass.cutoff_hz = BANK.indoor_cutoff_hz if _under_roof else 20000.0
	for key: StringName in _beds:
		var lv: float = move_toward(_bed_level[key], float(target.get(key, 0.0)), BANK.bed_fade_per_s * TICK_S)
		_bed_level[key] = lv
		(_beds[key] as AudioStreamPlayer).volume_db = float(BANK.beds[key]) + linear_to_db(maxf(lv, 0.0001))
	_next_distant -= TICK_S
	if _next_distant <= 0.0 and cam:
		_next_distant = _rng.randf_range(BANK.distant_gap_s.x, BANK.distant_gap_s.y)
		_distant(cam.global_position, night)


## A far-off sound from a random direction, weighted by time of day.
func _distant(at: Vector3, night: float) -> void:
	var total: float = 0.0
	for d: Array in BANK.distant:
		total += lerpf(float(d[1]), float(d[2]), night)
	var roll: float = _rng.randf() * total
	for d: Array in BANK.distant:
		roll -= lerpf(float(d[1]), float(d[2]), night)
		if roll <= 0.0:
			var dir: Vector2 = Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(BANK.distant_range_m.x, BANK.distant_range_m.y)
			_play(StringName(d[0]), at + Vector3(dir.x, 10.0, dir.y), 0.0, false)
			return


func _variants(key: StringName) -> Array:
	if _streams.has(key):
		return _streams[key]
	var list: Array = []
	if ResourceLoader.exists(AUDIO_DIR + key + ".wav"):
		list.append(load(AUDIO_DIR + key + ".wav"))
	var i: int = 0
	while ResourceLoader.exists(AUDIO_DIR + "%s_%d.wav" % [key, i]):
		list.append(load(AUDIO_DIR + "%s_%d.wav" % [key, i]))
		i += 1
	_streams[key] = list
	return list


func _looped(s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV:
		var w: AudioStreamWAV = (s as AudioStreamWAV).duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		return w
	return s
