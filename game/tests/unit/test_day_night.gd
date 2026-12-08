extends GutTest

var cycle: DayNightCycle = load("res://data/tuning/day_night.tres")


func test_noon_is_day_and_midnight_is_night() -> void:
	assert_eq(cycle.night_weight(12 * 60), 0.0)
	assert_eq(cycle.night_weight(0), 1.0)
	assert_eq(cycle.night_weight(23 * 60 + 59), 1.0)


func test_dusk_and_dawn_blend_halfway() -> void:
	var mid_dusk: int = (cycle.dusk_start_min + cycle.dusk_end_min) / 2
	var mid_dawn: int = (cycle.dawn_start_min + cycle.dawn_end_min) / 2
	assert_almost_eq(cycle.night_weight(mid_dusk), 0.5, 0.01)
	assert_almost_eq(cycle.night_weight(mid_dawn), 0.5, 0.01)


func test_blend_lerps_values_and_flips_switches() -> void:
	# Dusk is a middle stop: halfway through dusk is the dusk preset, a quarter in is day-to-dusk halfway.
	var half: LightPreset = cycle.preset_at((cycle.dusk_start_min + cycle.dusk_end_min) / 2)
	assert_almost_eq(half.sun_energy, cycle.dusk.sun_energy, 0.05)
	assert_almost_eq(half.streetlight_energy, cycle.dusk.streetlight_energy, 0.3)
	var quarter: LightPreset = cycle.preset_at(cycle.dusk_start_min + (cycle.dusk_end_min - cycle.dusk_start_min) / 4)
	assert_almost_eq(quarter.sun_energy, (cycle.day.sun_energy + cycle.dusk.sun_energy) / 2.0, 0.05)
	assert_eq(cycle.preset_at(12 * 60).glow_enabled, cycle.day.glow_enabled)
	assert_eq(cycle.preset_at(0).glow_enabled, cycle.night.glow_enabled)
