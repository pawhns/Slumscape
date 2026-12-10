extends GutTest
## 10_art_direction.md, Weather: a rain city with rare clear spells; haze after rain burns off to golden.

const TARGETS: Array[float] = [0.45, 0.10, 0.15, 0.30] ## rain, downpour, drizzle, clear (docs/plans/weather.md)


func _weather(world_seed: int) -> WeatherSystem:
	var w := SimWorld.new()
	w.world_seed = world_seed
	return WeatherSystem.new(w, 9)


func test_shares_over_ten_years_match_targets() -> void:
	var ws: WeatherSystem = _weather(1234)
	var counts: Array[int] = [0, 0, 0, 0]
	var days: int = 3650
	for d: int in days:
		ws.on_day()
		counts[ws.state] += 1
	for i: int in 4:
		assert_almost_eq(float(counts[i]) / days, TARGETS[i], 0.05, "share of %s" % WeatherSystem.NAMES[i])


func test_rain_comes_in_spells() -> void:
	var ws: WeatherSystem = _weather(7)
	var spells: int = 0
	var wet_days: int = 0
	var was_wet: bool = false
	for d: int in 3650:
		ws.on_day()
		var wet: bool = ws.state != WeatherSystem.CLEAR
		if wet:
			wet_days += 1
			if not was_wet:
				spells += 1
		was_wet = wet
	assert_gt(float(wet_days) / spells, 3.0, "wet spells should last days, not flip daily")


func test_haze_is_smoggy_after_rain_then_golden() -> void:
	var ws: WeatherSystem = _weather(1)
	ws.force(WeatherSystem.RAIN, 1.0)
	ws.t = ws.t.duplicate()
	ws.t.from_rain = PackedFloat32Array([0, 0, 0, 1])
	ws.t.from_clear = PackedFloat32Array([0, 0, 0, 1])
	ws.on_day()
	var s: Dictionary = ws.sample(23 * 60)
	assert_eq(s.state, &"clear")
	assert_gt(float(s.haze), 0.9, "the first clear day after rain is hazy")
	assert_lt(float(s.golden), 0.1)
	ws.on_day()
	ws.on_day()
	s = ws.sample(12 * 60)
	assert_lt(float(s.haze), ws.t.golden_below, "third clear day in a row is golden")
	assert_gt(float(s.golden), 0.9)


func test_streets_dry_after_the_rain_stops() -> void:
	var ws: WeatherSystem = _weather(1)
	ws.force(WeatherSystem.RAIN, 1.0)
	ws.state = WeatherSystem.CLEAR
	ws.change_minute = 12 * 60
	assert_eq(float(ws.sample(11 * 60).wet), 1.0, "raining before the change")
	assert_gt(float(ws.sample(12 * 60 + 5).rain), 0.0, "rain fades out, not off")
	var later: float = ws.sample(12 * 60 + ws.t.dry_minutes / 2).wet
	assert_between(later, 0.3, 0.7, "half dry halfway")
	assert_eq(float(ws.sample(12 * 60 + ws.t.dry_minutes + 1).wet), 0.0)


func test_same_seed_same_weather() -> void:
	var a: WeatherSystem = _weather(42)
	var b: WeatherSystem = _weather(42)
	for d: int in 200:
		a.on_day()
		b.on_day()
		assert_eq(a.state, b.state)
		assert_eq(a.change_minute, b.change_minute)
