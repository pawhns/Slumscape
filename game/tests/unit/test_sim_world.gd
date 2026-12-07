extends GutTest
## Phase 1 done-when, as tests: same seed, same log; 30 days pass every invariant and goal.


func _run(world_seed: int, days: int) -> SimWorld:
	var w: SimWorld = SimWorld.create_test(world_seed)
	w.advance_minutes(days * SimWorld.MINUTES_PER_DAY)
	return w


func test_same_seed_same_event_log() -> void:
	var a: SimWorld = _run(1234, 30)
	var b: SimWorld = _run(1234, 30)
	assert_gt(a.event_log.entries.size(), 0)
	assert_eq(a.event_log.hash_all(), b.event_log.hash_all())
	var c: SimWorld = _run(99, 30)
	assert_ne(a.event_log.hash_all(), c.event_log.hash_all(), "different seeds should differ")
	for w: SimWorld in [a, b, c]:
		w.dispose()


func test_thirty_days_seed_1234_meets_phase_1() -> void:
	var w: SimWorld = SimWorld.create_test(1234)
	var inv := SimInvariants.new(w)
	for d: int in 30:
		w.advance_minutes(SimWorld.MINUTES_PER_DAY)
		inv.check_daily()
	inv.check_final()
	assert_eq(inv.failures, [] as Array[String])
	assert_eq(inv.unmet_goals(), [] as Array[String])
	w.dispose()


func test_citizens_move_during_the_day() -> void:
	var w: SimWorld = SimWorld.create_test(7)
	var at_night: Dictionary = {}
	w.advance_minutes(20 * 60) # Mon 08:00 -> Tue 04:00
	for c: CitizenRecord in w.citizens.values():
		at_night[c.id] = c.location
	w.advance_minutes(8 * 60) # Tue 12:00
	var moved: int = 0
	for c: CitizenRecord in w.citizens.values():
		if c.location != at_night[c.id]:
			moved += 1
	assert_gt(moved, w.citizens.size() / 3, "a third of the city should be somewhere else by noon")
	w.dispose()
