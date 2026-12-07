extends GutTest
## 03_player_and_controls.md, Stamina and Health: drain 12/s, regen 15/s after 1 s,
## late-night cap 60, fall damage from 3.5 m, lethal by 8 m.

var t: PlayerMovementTuning = preload("res://data/tuning/player_movement.tres")
var s: PlayerState


func before_each() -> void:
	s = PlayerState.new(t)


func test_sprint_drains_twelve_per_second() -> void:
	s.tick_stamina(1.0, t.sprint_drain)
	assert_almost_eq(s.stamina, 88.0, 0.01)


func test_regen_waits_one_second() -> void:
	s.stamina = 50.0
	s.tick_stamina(0.5, 0.0)
	assert_almost_eq(s.stamina, 50.0, 0.01)
	s.tick_stamina(0.6, 0.0)
	s.tick_stamina(1.0, 0.0)
	assert_almost_eq(s.stamina, 50.0 + 15.0 * 1.6, 0.6)


func test_hunger_halves_regen_and_late_night_caps() -> void:
	s.stamina = 10.0
	s.hunger = 10.0
	s.tick_stamina(1.0, 0.0)
	s.tick_stamina(1.0, 0.0)
	assert_almost_eq(s.stamina, 10.0 + 2.0 * 7.5, 0.01)
	s.awake_late = true
	s.stamina = 90.0
	s.tick_stamina(0.1, 0.0)
	assert_eq(s.stamina, 60.0)


func test_fall_damage_curve() -> void:
	assert_eq(s.fall_damage(3.0), 0.0)
	assert_eq(s.fall_damage(3.5), 0.0)
	assert_gt(s.fall_damage(5.0), 0.0)
	assert_lt(s.fall_damage(5.0), 100.0)
	assert_eq(s.fall_damage(8.0), 100.0)
	assert_true(s.damage(s.fall_damage(9.0)), "9 m is lethal")
