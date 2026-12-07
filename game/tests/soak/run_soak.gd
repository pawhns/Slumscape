extends SceneTree
## Headless soak run. 04_alife.md, Debug and tuning tools.
## godot --headless -s res://tests/soak/run_soak.gd -- --days=30 --seed=1234
## Exits 1 if an invariant breaks or a Phase 1 done-when count is missed.


func _initialize() -> void:
	var days: int = 30
	var world_seed: int = 1234
	var print_log: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			days = int(a.get_slice("=", 1))
		elif a.begins_with("--seed="):
			world_seed = int(a.get_slice("=", 1))
		elif a == "--print-log":
			print_log = true
	var started: int = Time.get_ticks_msec()
	var w: SimWorld = SimWorld.create_test(world_seed)
	var inv := SimInvariants.new(w)
	for d: int in days:
		w.advance_minutes(SimWorld.MINUTES_PER_DAY)
		inv.check_daily()
	inv.check_final()
	var secs: float = (Time.get_ticks_msec() - started) / 1000.0
	_report(w, inv, days, world_seed, secs)
	if print_log:
		for e: Dictionary in w.event_log.entries:
			print("D%02d %02d:%02d  %-16s %s" % [int(e.t) / 1440, int(e.t) % 1440 / 60, int(e.t) % 60, e.type, e.text])
	w.dispose()
	var unmet: Array[String] = inv.unmet_goals()
	var ok: bool = inv.failures.is_empty() and unmet.is_empty() and secs < 60.0
	for f: String in inv.failures:
		print("INVARIANT FAILED  ", f)
	for g: String in unmet:
		print("GOAL NOT MET      ", g)
	print("RESULT: %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)


func _report(w: SimWorld, inv: SimInvariants, days: int, world_seed: int, secs: float) -> void:
	var l: EventLog = w.event_log
	var open: int = 0
	for b: BusinessRecord in w.businesses.values():
		if b.open:
			open += 1
	print("== Soak: %d days, seed %d, %.2f s ==" % [days, world_seed, secs])
	print("population %d / capacity %d" % [w.active_citizens().size(), w.district.population_capacity])
	print("businesses open %d / %d records" % [open, w.businesses.size()])
	for f: FactionRecord in w.factions.values():
		print("%-26s corners %2d / %d  members %2d  treasury $%d  last %s" % [f.display_name, f.turf.size(), w.corner_ids.size(), f.members.size(), f.treasury, f.last_action])
	print("crimes %d (%.2f per day), arrests %d" % [inv.crime_count(), float(inv.crime_count()) / days, l.count("arrest")])
	var counts: Dictionary = {}
	for e: Dictionary in l.entries:
		counts[e.type] = int(counts.get(e.type, 0)) + 1
	var keys: Array = counts.keys()
	keys.sort()
	for k: String in keys:
		print("  %-18s %d" % [k, counts[k]])
	print("event log hash %d" % l.hash_all())
