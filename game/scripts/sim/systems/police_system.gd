class_name PoliceSystem
extends SimSystem
## Offline police. 04_alife.md, Police: pressure per block each day from crime, offline patrols
## as interruption odds, detectives working up to 3 cases each, cases closing in arrest,
## going cold, or dropped by bribery.


func on_day() -> void:
	var t: SimTuning = w.tuning
	for blk: BlockRecord in w.blocks.values():
		var p: float = t.pressure_base + blk.crime_index * t.pressure_per_crime
		if blk.bribed_until_day >= w.day():
			p *= t.bribe_pressure_mult
		blk.police_pressure = clampf(p, 0.0, 1.0)
	_release_prisoners()
	_work_cases()
	_corner_busts()


func interrupt_chance(block: StringName) -> float:
	return (w.blocks[block] as BlockRecord).police_pressure * w.tuning.interrupt_mult


func open_case(crime_type: StringName, suspect: StringName, block: StringName, evidence: float) -> CaseRecord:
	if suspect == &"":
		return null
	var k := CaseRecord.new()
	k.id = w.new_id("case")
	k.crime_type = crime_type
	k.suspect = suspect
	k.block = block
	k.opened_day = w.day()
	k.evidence = evidence
	w.cases[k.id] = k
	return k


## Tips from gossip land on any open case against that suspect.
func add_evidence(suspect: StringName, amount: float) -> void:
	for k: CaseRecord in w.cases.values():
		if k.state == &"open" and k.suspect == suspect:
			k.evidence += amount


func arrest(c: CitizenRecord, reason: String, block: StringName) -> void:
	var t: SimTuning = w.tuning
	c.status = &"arrested"
	c.status_until_day = w.day() + rng.randi_range(t.jail_days.x, t.jail_days.y)
	c.location = SimWorld.PLACE_JAIL
	c.activity = &"jail"
	w.record(&"arrest", block, SimWorld.PLACE_JAIL, [c.id], "%s was arrested %s." % [w.name_of(c.id), reason])
	if c.job_business != &"" and chance(t.arrest_job_loss_chance):
		w.life.lose_job(c, "got fired after the arrest")


func _release_prisoners() -> void:
	for c: CitizenRecord in w.citizens.values():
		if c.status == &"arrested" and w.day() >= c.status_until_day:
			c.status = &"normal"
			c.activity = &"travel"
			c.travel_to = SimWorld.PLACE_JAIL
			w.schedule.wake(c, w.now + 1)
			w.record(&"released", w.block_of(c.home_building), SimWorld.PLACE_JAIL, [c.id], "%s is back on the street after %s." % [w.name_of(c.id), "a stretch inside"])


func _work_cases() -> void:
	var t: SimTuning = w.tuning
	var capacity: int = t.detectives * 3
	for k: CaseRecord in w.cases.values():
		if k.state != &"open":
			continue
		var suspect: CitizenRecord = w.citizens[k.suspect]
		if not suspect.is_active():
			k.state = &"dropped"
			continue
		var f: FactionRecord = w.factions.get(suspect.faction)
		if f and (w.blocks[k.block] as BlockRecord).bribed_until_day >= w.day() and chance(t.bribe_drop_chance):
			k.state = &"dropped"
			w.record(&"case_dropped", k.block, &"", [k.suspect, f.id], "A %s case against %s quietly went away." % [k.crime_type, w.name_of(k.suspect)])
			continue
		if w.day() - k.opened_day > t.case_cold_days:
			k.state = &"cold"
			continue
		if capacity <= 0:
			continue # unworked: too many cases for the squad
		capacity -= 1
		k.evidence += rng.randf_range(0.0, t.daily_evidence_max)
		if k.evidence >= t.arrest_evidence and suspect.status != &"arrested":
			k.state = &"arrest"
			arrest(suspect, "for the %s" % k.crime_type.replace("_", " "), k.block)


func _corner_busts() -> void:
	for f: FactionRecord in w.factions.values():
		for corner: StringName in f.turf:
			var dealer: CitizenRecord = w.citizens.get(w.faction_sys.dealer_at(corner))
			if dealer == null or dealer.status != &"normal":
				continue
			var blk: BlockRecord = w.blocks[w.block_of(corner)]
			if chance(blk.police_pressure * w.tuning.corner_bust_mult):
				arrest(dealer, "dealing on %s" % w.corner_name(corner), blk.id)

