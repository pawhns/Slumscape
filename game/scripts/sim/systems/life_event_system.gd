class_name LifeEventSystem
extends SimSystem
## 04_alife.md, Citizens, Life events: rolled once per in-game day per citizen, weighted by
## traits and the block. Also keeps the district populated: people who leave are replaced,
## shaped by rent and crime.

var funerals: Array[Dictionary] = [] ## {day, id}


func on_day() -> void:
	var t: SimTuning = w.tuning
	for c: CitizenRecord in w.active_citizens():
		_pay(c)
		if c.status == &"injured" and w.day() >= c.status_until_day:
			c.status = &"normal"
			w.schedule.wake(c, w.now + 1)
		if c.status != &"normal":
			continue
		if c.last_robbed_day == w.day() - 1:
			_aftermath(c)
		var blk: BlockRecord = w.blocks[w.block_of(c.home_building)]
		var debt_mult: float = 2.0 if c.has_trait(&"debtor") else 1.0
		if chance(t.p_die * (t.old_age_mult if c.age > 65 else 1.0) * (2.0 if c.has_trait(&"user") else 1.0)):
			die(c, "died at home" if c.age > 65 else "died suddenly")
		elif chance((t.p_move_away + blk.crime_index / 100.0 * t.p_move_away_crime) * debt_mult + (t.p_move_away_robbed if c.last_robbed_day >= w.day() - 7 else 0.0)):
			move_away(c)
		elif c.job_business != &"" and chance(t.p_lose_job * (2.0 if c.has_trait(&"drunk") else 1.0)):
			c.wealth = maxi(0, c.wealth - 15)
			lose_job(c, "lost the job")
		elif c.job_business == &"" and c.archetype == &"arch_citizen" and c.age <= 66 and chance(t.p_find_job):
			_find_job(c)
		elif c.job_business != &"" and chance(t.p_promoted):
			c.wealth = mini(100, c.wealth + 10)
			w.record(&"promoted", blk.id, c.home_building, [c.id], "%s got a raise." % w.name_of(c.id))
		elif c.possessions.car == "" and c.wealth > t.car_wealth and chance(t.p_buy_car):
			c.possessions.car = pick(Array(w.names.car_models))
			w.record(&"bought_car", blk.id, c.home_building, [c.id], "%s bought a %s. It's parked out front." % [w.name_of(c.id), c.possessions.car])
		elif c.wealth < t.debt_wealth and not c.has_trait(&"debtor") and chance(t.p_debt):
			c.traits.append(&"debtor")
			w.record(&"fell_into_debt", blk.id, c.home_building, [c.id], "%s fell behind and started borrowing." % w.name_of(c.id))
		elif not c.has_trait(&"user") and chance(t.p_start_using * debt_mult):
			c.traits.append(&"user")
			w.record(&"started_using", blk.id, c.home_building, [c.id], "%s started using." % w.name_of(c.id))
		elif chance(t.p_sick):
			injure(c, rng.randi_range(2, 6))
	_hold_funerals()
	_move_ins()


func lose_job(c: CitizenRecord, why: String) -> void:
	var biz: BusinessRecord = w.businesses.get(c.job_business)
	if biz:
		biz.staff.erase(c.id)
	c.job_business = &""
	w.record(&"job_lost", w.block_of(c.home_building), c.home_building, [c.id], "%s %s." % [w.name_of(c.id), why])
	if c.wealth < w.tuning.debt_wealth and chance(0.3) and not c.has_trait(&"debtor"):
		c.traits.append(&"debtor")
	w.generator.build_schedule(c)


func injure(c: CitizenRecord, days: int) -> void:
	c.status = &"injured"
	c.status_until_day = w.day() + days
	c.location = c.home_building
	c.activity = &"sick"


func die(c: CitizenRecord, how: String) -> void:
	c.status = &"dead"
	c.activity = &"dead"
	_vacate(c)
	w.record(&"died", w.block_of(c.home_building), c.home_building, [c.id], "%s %s, age %d." % [w.name_of(c.id), how, c.age])
	if not c.relationships.is_empty():
		funerals.append({"day": w.day() + 3, "id": String(c.id)})


func move_away(c: CitizenRecord) -> void:
	c.status = &"moved_away"
	c.activity = &"gone"
	_vacate(c)
	w.record(&"moved_away", w.block_of(c.home_building), c.home_building, [c.id], "%s packed up and left the neighborhood." % w.name_of(c.id))


## Leaves the unit and the job; relationships stay as history (records are never deleted).
func _vacate(c: CitizenRecord) -> void:
	((w.buildings[c.home_building] as BuildingRecord).occupants[c.home_unit] as Array).erase(c.id)
	var biz: BusinessRecord = w.businesses.get(c.job_business)
	if biz:
		biz.staff.erase(c.id)
	c.location = SimWorld.PLACE_ELSEWHERE


func _pay(c: CitizenRecord) -> void:
	var t: SimTuning = w.tuning
	var income: int = t.wage_per_day if c.job_business != &"" else t.dole_per_day
	c.possessions.cash = int(c.possessions.cash) + income * (50 + c.wealth) / 100


func _find_job(c: CitizenRecord) -> void:
	var local: bool = w.generator.take_local_job(c)
	if not local:
		if not chance(w.tuning.elsewhere_job_share):
			return
		c.job_business = SimWorld.PLACE_ELSEWHERE
	c.wealth = mini(100, c.wealth + 8)
	var where: String = w.name_of(c.job_business) if local else "a job across town"
	w.record(&"job_found", w.block_of(c.home_building), c.home_building, [c.id], "%s started work at %s." % [w.name_of(c.id), where])
	w.generator.build_schedule(c)


## Robbed yesterday: new locks, maybe a dog, maybe paranoia.
func _aftermath(c: CitizenRecord) -> void:
	var bld: BuildingRecord = w.buildings[c.home_building]
	bld.security_tier = mini(bld.security_tier + 1, w.tuning.max_security_tier)
	if not c.has_trait(&"paranoid") and chance(w.tuning.robbed_paranoid_chance):
		c.traits.append(&"paranoid")
	if not c.possessions.dog and chance(w.tuning.robbed_dog_chance):
		c.possessions.dog = true
		w.record(&"bought_dog", bld.block, bld.id, [c.id], "%s got a dog after the break-in. It barks at everything." % w.name_of(c.id))


func _hold_funerals() -> void:
	var still: Array[Dictionary] = []
	for f: Dictionary in funerals:
		if int(f.day) > w.day():
			still.append(f)
			continue
		var c: CitizenRecord = w.citizens[StringName(f.id)]
		var mourners: Array = []
		for id: StringName in c.relationships:
			if (w.citizens[id] as CitizenRecord).is_active():
				mourners.append(id)
		w.record(&"funeral", w.block_of(c.home_building), &"", [c.id] + mourners, "Funeral for %s at St. Brendan's. %d people came." % [w.name_of(c.id), mourners.size()])
	funerals = still


## Replacements move into empty units, cheap and calm blocks first. 04_alife.md, Citizens.
func _move_ins() -> void:
	var t: SimTuning = w.tuning
	var target: int = roundi(w.district.population_capacity * t.target_fill)
	var pop: int = w.active_citizens().size()
	for i: int in t.max_move_ins_per_day:
		if pop >= target:
			return
		var best: Array = []
		var best_score: float = -INF
		for b: BuildingRecord in w.buildings.values():
			for u: StringName in b.occupants:
				if (b.occupants[u] as Array).size() >= int(b.unit_capacity[u]):
					continue
				var blk: BlockRecord = w.blocks[b.block]
				var score: float = rng.randf() - blk.crime_index / 100.0 - blk.rent_level / 2000.0
				if score > best_score:
					best_score = score
					best = [b, u]
		if best.is_empty():
			return
		var c: CitizenRecord = w.generator.make_citizen(best[0], best[1], true)
		w.schedule.place_now(c)
		pop += 1
		w.record(&"moved_in", (best[0] as BuildingRecord).block, (best[0] as BuildingRecord).id, [c.id], "%s moved into %s." % [w.name_of(c.id), w.name_of((best[0] as BuildingRecord).id)])
