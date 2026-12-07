class_name FactionSystem
extends SimSystem
## 04_alife.md, Factions. Treasury and turf, a strategic turn every Sunday 03:00 chosen by
## utility scoring, daily corner upkeep, and power vacuums filled by new crews.
## Buy and Negotiate need the player or the port and arrive with those phases.

var street_crimes: Dictionary = {} ## faction id -> Array of crime kinds
var starting_members: Dictionary = {} ## faction id -> int
var posts: Dictionary = {} ## corner id -> dealer citizen id
var unclaimed_since: Dictionary = {} ## corner id -> day it went unclaimed
var vacuum_wait: Dictionary = {} ## corner id -> days until a new crew forms there
var full_control_days: Dictionary = {} ## faction id -> consecutive days holding every corner


func post_of(dealer: StringName) -> StringName:
	for corner: StringName in posts:
		if posts[corner] == dealer:
			return corner
	return &""


func dealer_at(corner: StringName) -> StringName:
	return posts.get(corner, &"")


func hangout_of(faction: StringName) -> StringName:
	var f: FactionRecord = w.factions.get(faction)
	if f and not f.turf.is_empty():
		return f.turf.keys()[0]
	return w.corner_ids[0]


func nearest_open_corner(from: Vector2) -> StringName:
	var best: StringName = &""
	var best_d: float = INF
	for corner: StringName in posts:
		var dealer: CitizenRecord = w.citizens[posts[corner]]
		if dealer.status != &"normal" or dealer.activity != &"deal":
			continue
		var d: float = from.distance_to(w.pos_of(corner))
		if d < best_d:
			best_d = d
			best = corner
	return best


## Every held corner gets a dealer from the faction's free soldiers.
func staff_corners() -> void:
	for f: FactionRecord in w.factions.values():
		for corner: StringName in f.turf:
			var current: CitizenRecord = w.citizens.get(posts.get(corner, &""))
			if current and current.is_active() and current.faction == f.id:
				continue
			posts.erase(corner)
			var free: CitizenRecord = _free_soldier(f)
			if free == null:
				break
			posts[corner] = free.id
			free.archetype = &"arch_dealer"
			w.generator.build_schedule(free)
			if w.schedule:
				w.schedule.wake(free, w.now + 1)


func on_day() -> void:
	var t: SimTuning = w.tuning
	_check_members()
	for f: FactionRecord in w.factions.values():
		for corner: StringName in f.turf.keys():
			var dealer: CitizenRecord = w.citizens.get(posts.get(corner, &""))
			var worked: bool = dealer != null and dealer.status == &"normal"
			f.turf[corner] = clampf(float(f.turf[corner]) + (t.turf_grow if worked else -t.turf_decay), 0.0, 100.0)
			if float(f.turf[corner]) <= 0.0:
				_lose_corner(f, corner, "%s let %s go: nobody was working it." % [f.display_name, w.corner_name(corner)])
	staff_corners()
	_track_unclaimed()
	_track_full_control()


func on_week() -> void:
	var t: SimTuning = w.tuning
	for f: FactionRecord in w.factions.values():
		f.treasury -= f.members.size() * t.member_upkeep
		if f.treasury < 0 and not f.members.is_empty():
			_desert(f)
		if f.members.is_empty():
			continue
		var options: Dictionary = {
			&"expand": _score_expand(f),
			&"attack": _score_attack(f),
			&"recruit": _score_recruit(f),
			&"bribe": _score_bribe(f),
			&"lie_low": float(f.goals.get("lie_low", 0.1)),
		}
		var best: StringName = &"lie_low"
		var best_score: float = -INF
		for action: StringName in options:
			var s: float = float(options[action]) * rng.randf_range(1.0 - t.utility_noise, 1.0 + t.utility_noise)
			if s > best_score:
				best_score = s
				best = action
		f.last_action = best
		match best:
			&"expand": _expand(f)
			&"attack": _attack(f)
			&"recruit": _recruit(f)
			&"bribe": _bribe(f)
	staff_corners()


func _score_expand(f: FactionRecord) -> float:
	var open: int = _unclaimed().size()
	if open == 0 or f.treasury < w.tuning.expand_cost or _free_soldier(f) == null:
		return 0.0
	return float(f.goals.get("expand", 0.3)) * (0.5 + float(open) / w.corner_ids.size())


func _score_attack(f: FactionRecord) -> float:
	if f.treasury < w.tuning.attack_cost or _attack_target(f) == &"":
		return 0.0
	var grudge: float = 0.0
	for g: float in f.grudges.values():
		grudge = maxf(grudge, g)
	return (float(f.goals.get("expand", 0.0)) * 0.5 + float(f.goals.get("retaliate", 0.2))) * (0.4 + grudge / 100.0)


func _score_recruit(f: FactionRecord) -> float:
	var wanted: int = f.turf.size() * 2 + 2
	if f.members.size() >= wanted or _recruits().is_empty():
		return 0.0
	return float(f.goals.get("defend", 0.3)) * (1.0 - float(f.members.size()) / wanted) + 0.2


func _score_bribe(f: FactionRecord) -> float:
	if f.treasury < w.tuning.bribe_cost or f.turf.is_empty():
		return 0.0
	var pressure: float = 0.0
	for corner: StringName in f.turf:
		pressure += (w.blocks[w.block_of(corner)] as BlockRecord).police_pressure
	return float(f.goals.get("defend", 0.3)) * pressure / f.turf.size() * 2.0


func _expand(f: FactionRecord) -> void:
	var open: Array[StringName] = _unclaimed()
	var corner: StringName = pick(open)
	f.treasury -= w.tuning.expand_cost
	_take_corner(f, corner, "%s put a crew on %s." % [f.display_name, w.corner_name(corner)])


func _attack(f: FactionRecord) -> void:
	var t: SimTuning = w.tuning
	var corner: StringName = _attack_target(f)
	var rival: FactionRecord = w.factions[w.corner_holder(corner)]
	var block: StringName = w.block_of(corner)
	var attacker: CitizenRecord = _free_soldier(f)
	if attacker == null:
		attacker = w.citizens[f.members[0]]
	f.treasury -= t.attack_cost
	f.relationships[rival.id] = float(f.relationships.get(rival.id, 0.0)) - t.attack_relationship_hit
	rival.relationships[f.id] = float(rival.relationships.get(f.id, 0.0)) - t.attack_relationship_hit
	rival.grudges[f.id] = float(rival.grudges.get(f.id, 0.0)) + t.attack_grudge
	f.grudges[rival.id] = maxf(0.0, float(f.grudges.get(rival.id, 0.0)) - t.attack_grudge)
	var success: float = t.attack_base_success + t.attack_pressure_weight * (1.0 - float(rival.turf[corner]) / 100.0)
	var defender: CitizenRecord = w.citizens.get(posts.get(corner, &""))
	w.police.open_case(&"assault", attacker.id, block, t.witness_evidence * 2.0)
	(w.blocks[block] as BlockRecord).crime_index = minf(100.0, (w.blocks[block] as BlockRecord).crime_index + t.crime_index_attack)
	if chance(success):
		if defender and chance(t.attack_injury_chance):
			_hurt(defender, attacker, block)
		_lose_corner(rival, corner, "")
		var e: Dictionary = _take_corner(f, corner, "%s ran %s off %s. The corner changed hands." % [f.display_name, rival.display_name, w.corner_name(corner)])
		w.rumors.seed(e, [attacker.id] + ([defender.id] if defender else []))
	else:
		var e2: Dictionary = w.record(&"attack_failed", block, corner, [attacker.id, f.id, rival.id], "%s tried to take %s from %s and got pushed back." % [f.display_name, w.corner_name(corner), rival.display_name])
		if chance(t.attack_injury_chance) and defender:
			_hurt(attacker, defender, block)
		w.rumors.seed(e2, [attacker.id])


func _hurt(victim: CitizenRecord, by: CitizenRecord, block: StringName) -> void:
	if chance(w.tuning.attack_death_chance):
		w.life.die(victim, "was shot dead by %s's people" % w.name_of(by.faction))
		return
	w.life.injure(victim, rng.randi_range(3, 10))
	w.record(&"assault", block, victim.location, [by.id, victim.id], "%s put %s in the hospital." % [w.name_of(by.id), w.name_of(victim.id)])


## Unpaid soldiers walk. The last one out takes the name with them.
func _desert(f: FactionRecord) -> void:
	var c: CitizenRecord = w.citizens[f.members[f.members.size() - 1]]
	f.members.erase(c.id)
	if posts.get(post_of(c.id), &"") == c.id:
		posts.erase(post_of(c.id))
	c.faction = &""
	c.archetype = &"arch_citizen"
	w.generator.build_schedule(c)
	w.schedule.wake(c, w.now + 1)
	w.record(&"deserted", w.block_of(c.home_building), c.home_building, [c.id, f.id], "%s stopped running with %s. The money dried up." % [w.name_of(c.id), f.display_name])


func _recruit(f: FactionRecord) -> void:
	var c: CitizenRecord = pick(_recruits())
	c.faction = f.id
	c.archetype = &"arch_soldier"
	f.members.append(c.id)
	if c.job_business != &"":
		w.life.lose_job(c, "quit the job to run with %s" % f.display_name)
	w.generator.build_schedule(c)
	w.schedule.wake(c, w.now + 1)
	w.record(&"recruited", w.block_of(c.home_building), c.home_building, [c.id, f.id], "%s started running with %s." % [w.name_of(c.id), f.display_name])


func _bribe(f: FactionRecord) -> void:
	f.treasury -= w.tuning.bribe_cost
	for corner: StringName in f.turf:
		(w.blocks[w.block_of(corner)] as BlockRecord).bribed_until_day = w.day() + w.tuning.bribe_days
	w.record(&"bribe", &"", &"", [f.id], "%s paid somebody downtown. Patrols got lazy on their blocks." % f.display_name)


func _take_corner(f: FactionRecord, corner: StringName, text: String) -> Dictionary:
	f.turf[corner] = w.tuning.turf_start_pressure
	unclaimed_since.erase(corner)
	vacuum_wait.erase(corner)
	posts.erase(corner)
	if text == "":
		return {}
	return w.record(&"turf_changed", w.block_of(corner), corner, [f.id], text)


func _lose_corner(f: FactionRecord, corner: StringName, text: String) -> Dictionary:
	f.turf.erase(corner)
	var dealer: CitizenRecord = w.citizens.get(posts.get(corner, &""))
	posts.erase(corner)
	if dealer and dealer.is_active():
		dealer.archetype = &"arch_soldier"
		w.generator.build_schedule(dealer)
	if text == "":
		return {}
	return w.record(&"turf_lost", w.block_of(corner), corner, [f.id], text)


func _attack_target(f: FactionRecord) -> StringName:
	var best: StringName = &""
	var weakest: float = INF
	for other: FactionRecord in w.factions.values():
		if other == f or float(f.relationships.get(other.id, 0.0)) > w.tuning.attack_relationship_max:
			continue
		for corner: StringName in other.turf:
			if float(other.turf[corner]) < weakest:
				weakest = float(other.turf[corner])
				best = corner
	return best


func _free_soldier(f: FactionRecord) -> CitizenRecord:
	for id: StringName in f.members:
		var c: CitizenRecord = w.citizens[id]
		if c.archetype == &"arch_soldier" and c.status == &"normal":
			return c
	return null


func _recruits() -> Array[CitizenRecord]:
	var out: Array[CitizenRecord] = []
	for c: CitizenRecord in w.citizens.values():
		if c.is_active() and c.status == &"normal" and c.faction == &"" and c.archetype == &"arch_citizen" and c.age < 40 and (c.has_trait(&"debtor") or c.has_trait(&"user")):
			out.append(c)
	return out


func _unclaimed() -> Array[StringName]:
	var out: Array[StringName] = []
	for corner: StringName in w.corner_ids:
		if w.corner_holder(corner) == &"":
			out.append(corner)
	return out


## Members who died or moved away leave the roster; empty factions keep their record (history).
func _check_members() -> void:
	for f: FactionRecord in w.factions.values():
		var alive: Array[StringName] = []
		for id: StringName in f.members:
			if (w.citizens[id] as CitizenRecord).is_active():
				alive.append(id)
		f.members = alive


## 04_alife.md, Power vacuums: a corner nobody holds for 7 to 21 days gets a new local crew.
func _track_unclaimed() -> void:
	var t: SimTuning = w.tuning
	for corner: StringName in _unclaimed():
		if not unclaimed_since.has(corner):
			unclaimed_since[corner] = w.day()
			vacuum_wait[corner] = rng.randi_range(t.vacuum_days.x, t.vacuum_days.y)
		elif w.day() - int(unclaimed_since[corner]) >= int(vacuum_wait[corner]) and w.factions.size() < t.max_factions:
			_form_crew(corner)


func _form_crew(corner: StringName) -> void:
	var locals: Array[CitizenRecord] = []
	for c: CitizenRecord in _recruits():
		if w.block_of(c.home_building) == w.block_of(corner):
			locals.append(c)
	if locals.size() < 2:
		locals = _recruits()
	if locals.size() < 2:
		return
	var f := FactionRecord.new()
	f.id = w.new_id("faction_crew")
	var taken: Array[String] = []
	for other: FactionRecord in w.factions.values():
		taken.append(other.display_name)
	for attempt: int in 8:
		f.display_name = "the %s %s" % [pick(Array(w.names.street_names)), pick(Array(w.names.crew_suffixes))]
		if not taken.has(f.display_name):
			break
	f.treasury = w.tuning.crew_start_treasury
	f.goals = {"expand": 0.6, "defend": 0.4, "retaliate": 0.3}
	for other: FactionRecord in w.factions.values():
		f.relationships[other.id] = 0.0
		other.relationships[f.id] = 0.0
	w.factions[f.id] = f
	w.faction_colors[f.id] = Color.from_hsv(rng.randf(), 0.6, 0.85)
	street_crimes[f.id] = [&"mugging"]
	for i: int in mini(locals.size(), rng.randi_range(2, 4)):
		var c: CitizenRecord = locals[i]
		c.faction = f.id
		c.archetype = &"arch_soldier"
		f.members.append(c.id)
		if c.job_business != &"":
			w.life.lose_job(c, "quit the job to run with %s" % f.display_name)
		w.generator.build_schedule(c)
	_take_corner(f, corner, "A new crew calling themselves %s took over %s." % [f.display_name, w.corner_name(corner)])


func _track_full_control() -> void:
	for f: FactionRecord in w.factions.values():
		full_control_days[f.id] = int(full_control_days.get(f.id, 0)) + 1 if f.turf.size() == w.corner_ids.size() else 0

