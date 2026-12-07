extends GutTest
## Phase 0 done-when: 1 real second = 1 in-game minute at scale 1, weeks roll over
## Monday 00:00, signals fire in order.

const GameClockScript: GDScript = preload("res://scripts/autoload/game_clock.gd")

var clock: Node
var fired: Array[String] = []


func before_each() -> void:
	clock = GameClockScript.new()
	add_child_autofree(clock)
	clock.paused = true # tests drive time by hand, never by frames
	fired.clear()


func test_one_real_second_is_one_minute() -> void:
	var start: int = clock.total_minutes
	clock.tick_real(1.0)
	assert_eq(clock.total_minutes, start + 1)


func test_fractions_carry_over() -> void:
	var start: int = clock.total_minutes
	clock.tick_real(0.4)
	clock.tick_real(0.4)
	assert_eq(clock.total_minutes, start)
	clock.tick_real(0.4)
	assert_eq(clock.total_minutes, start + 1)


func test_time_scale_multiplies() -> void:
	var start: int = clock.total_minutes
	clock.time_scale = 100.0
	clock.tick_real(1.0)
	assert_eq(clock.total_minutes, start + 100)


func test_new_game_starts_monday_morning() -> void:
	assert_eq(clock.get_weekday(), 0)
	assert_eq(clock.format_time(), "Mon 08:00")


func test_week_rolls_over_monday_midnight() -> void:
	clock.total_minutes = GameClockScript.MINUTES_PER_WEEK - 1 # Sun 23:59 of week 0
	assert_eq(clock.format_time(), "Sun 23:59")
	watch_signals(clock)
	clock.advance_minutes(1)
	assert_signal_emitted_with_parameters(clock, "week_started", [1])
	assert_eq(clock.format_time(), "Mon 00:00")
	assert_eq(clock.get_week(), 1)


func test_no_week_signal_on_other_midnights() -> void:
	clock.total_minutes = GameClockScript.MINUTES_PER_DAY - 1
	watch_signals(clock)
	clock.advance_minutes(1)
	assert_signal_emitted_with_parameters(clock, "day_started", [1])
	assert_signal_not_emitted(clock, "week_started")


func test_signals_fire_in_order() -> void:
	clock.minute_passed.connect(func(_m: int) -> void: fired.append("minute"))
	clock.hour_passed.connect(func(_h: int) -> void: fired.append("hour"))
	clock.day_started.connect(func(_d: int) -> void: fired.append("day"))
	clock.week_started.connect(func(_w: int) -> void: fired.append("week"))
	clock.total_minutes = GameClockScript.MINUTES_PER_WEEK - 2
	clock.advance_minutes(2)
	assert_eq(fired, ["minute", "minute", "hour", "day", "week"] as Array[String])


func test_every_hour_fires_once_over_a_day() -> void:
	clock.total_minutes = 0
	watch_signals(clock)
	clock.advance_minutes(GameClockScript.MINUTES_PER_DAY)
	assert_signal_emit_count(clock, "minute_passed", GameClockScript.MINUTES_PER_DAY)
	assert_signal_emit_count(clock, "hour_passed", 24)
	assert_signal_emit_count(clock, "day_started", 1)


func test_save_round_trip() -> void:
	clock.total_minutes = 12345
	clock.time_scale = 4.0
	var data: Dictionary = JSON.parse_string(JSON.stringify(clock.save_state()))
	clock.load_state({})
	clock.load_state(data)
	assert_eq(clock.total_minutes, 12345)
	assert_eq(clock.time_scale, 4.0)
