extends GutTest
## ScheduleSystem block lookup. 05_npc_ai.md, Schedules: blocks by day, night owls shift 4 hours.

var w: SimWorld
var c: CitizenRecord


func before_each() -> void:
	w = SimWorld.create_test(1)
	c = CitizenRecord.new()
	c.home_building = &"bld_b0_0"
	c.schedule.assign([
		ScheduleBlock.make(7 * 60, &"home", &"bld_b0_0"),
		ScheduleBlock.make(8 * 60, &"work", &"bld_b0_3", CitizenGenerator.WEEKDAYS),
		ScheduleBlock.make(23 * 60, &"sleep", &"bld_b0_0"),
	])


func after_each() -> void:
	w.dispose()


func test_weekday_work_block() -> void:
	var tue_noon: int = 1 * 1440 + 12 * 60
	assert_eq(w.schedule.active_block(c, tue_noon).activity, &"work")


func test_weekend_skips_work() -> void:
	var sat_noon: int = 5 * 1440 + 12 * 60
	assert_eq(w.schedule.active_block(c, sat_noon).activity, &"home")


func test_before_first_block_is_last_nights_block() -> void:
	assert_eq(w.schedule.active_block(c, 2 * 1440 + 3 * 60).activity, &"sleep")


func test_next_change_rolls_to_tomorrow() -> void:
	assert_eq(w.schedule.next_change(c, 2 * 1440 + 23 * 60 + 30), 3 * 1440 + 7 * 60)


func test_night_owl_shift_wraps_to_next_day() -> void:
	var s: Array[ScheduleBlock] = [ScheduleBlock.make(22 * 60, &"haunt", &"x", 0b0000001)]
	w.generator._shift(s, 240)
	assert_eq(s[0].start, 2 * 60)
	assert_eq(s[0].days, 0b0000010, "Monday 22:00 + 4h is Tuesday 02:00")
