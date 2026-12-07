class_name SimInvariants
extends RefCounted
## 04_alife.md, Invariants checked by soak tests, plus the Phase 1 done-when counts.
## Call check_daily() after every in-game day, then check_final().

const CRIME_TYPES: Array[String] = ["burglary", "burglary_foiled", "mugging", "robbery", "assault", "attack_failed"]
const MAX_FULL_CONTROL_DAYS: int = 60

var w: SimWorld
var failures: Array[String] = []
var days_checked: int = 0


func _init(world: SimWorld) -> void:
	w = world


func check_daily() -> void:
	days_checked += 1
	var pop: int = w.active_citizens().size()
	var cap: int = w.district.population_capacity
	if pop < cap * 0.85 or pop > cap * 1.1:
		_fail("population %d outside 85-110%% of capacity %d" % [pop, cap])
	for f: FactionRecord in w.factions.values():
		if int(w.faction_sys.full_control_days.get(f.id, 0)) > MAX_FULL_CONTROL_DAYS:
			_fail("%s has held every corner for over %d days" % [f.id, MAX_FULL_CONTROL_DAYS])
	_check_references()


func check_final() -> void:
	var crimes: int = crime_count()
	var per_day: float = float(crimes) / maxi(1, days_checked)
	if per_day < 1.0 or per_day > 25.0:
		_fail("%.2f crimes per day, want 1 to 25" % per_day)


func crime_count() -> int:
	var n: int = 0
	for t: String in CRIME_TYPES:
		n += w.event_log.count(t)
	return n


## Phase 1 done-when: returns unmet goals (empty when all are met).
func unmet_goals() -> Array[String]:
	var l: EventLog = w.event_log
	var out: Array[String] = []
	if crime_count() < 20:
		out.append("rival crimes %d < 20" % crime_count())
	if l.count("arrest") < 3:
		out.append("arrests %d < 3" % l.count("arrest"))
	if l.count("business_closed") < 1:
		out.append("no business closed")
	if l.count("turf_changed") + l.count("turf_lost") < 1:
		out.append("no turf change")
	var moves: int = l.count("job_lost") + l.count("job_found") + l.count("moved_away") + l.count("moved_in")
	if moves < 5:
		out.append("job changes and moves %d < 5" % moves)
	return out


func _check_references() -> void:
	for c: CitizenRecord in w.citizens.values():
		for id: Variant in c.relationships:
			_ref(w.citizens, id, "%s relationship" % c.id)
		if not c.is_active():
			continue
		var bld: BuildingRecord = w.buildings.get(c.home_building)
		if bld == null or not (bld.occupants.get(c.home_unit, []) as Array).has(c.id):
			_fail("%s has no valid home (and no shelter)" % c.id)
		if c.job_business != &"" and c.job_business != SimWorld.PLACE_ELSEWHERE:
			_ref(w.businesses, c.job_business, "%s job" % c.id)
		if c.faction != &"":
			_ref(w.factions, c.faction, "%s faction" % c.id)
	for b: BuildingRecord in w.buildings.values():
		for u: StringName in b.occupants:
			for id: StringName in b.occupants[u]:
				if not w.citizens.has(id) or not (w.citizens[id] as CitizenRecord).is_active():
					_fail("%s lists gone occupant %s" % [u, id])
		if b.business != &"":
			_ref(w.businesses, b.business, "%s business" % b.id)
	for biz: BusinessRecord in w.businesses.values():
		for id: StringName in biz.staff:
			_ref(w.citizens, id, "%s staff" % biz.id)
	for f: FactionRecord in w.factions.values():
		for id: StringName in f.members:
			_ref(w.citizens, id, "%s member" % f.id)
	for k: CaseRecord in w.cases.values():
		_ref(w.citizens, k.suspect, "%s suspect" % k.id)
	for corner: StringName in w.faction_sys.posts:
		_ref(w.citizens, w.faction_sys.posts[corner], "post %s" % corner)


func _ref(store: Dictionary, id: Variant, what: String) -> void:
	if not store.has(id):
		_fail("%s references missing id %s" % [what, id])


func _fail(msg: String) -> void:
	var line: String = "day %d: %s" % [w.day(), msg]
	if failures.size() < 50 and not failures.has(line):
		failures.append(line)
