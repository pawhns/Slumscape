class_name CrimeSystem
extends SimSystem
## Offline crimes by rival criminals. 04_alife.md, Rival criminals: burglars pick from the
## same building pool and prefer empty homes; dealers sell to the same customers; robbers and
## faction soldiers hit stores and people on the street. Every crime marks the block.


func on_hour(_hour: int) -> void:
	for c: CitizenRecord in w.citizens.values():
		if c.status != &"normal":
			continue
		if c.activity == &"prowl" and chance(w.tuning.burglary_chance_per_hour):
			_burgle(c)
		elif c.activity == &"hang" and &"mugging" in w.faction_sys.street_crimes.get(c.faction, []) and chance(w.tuning.mugging_chance_per_hour):
			_mug(c)


func on_day() -> void:
	_street_sales()
	_replace_burglars()
	if chance(w.tuning.robbery_chance_per_day):
		var robbers: Array[CitizenRecord] = []
		for c: CitizenRecord in w.citizens.values():
			if c.status == &"normal" and (c.archetype == &"arch_burglar" or &"robbery" in w.faction_sys.street_crimes.get(c.faction, [])):
				robbers.append(c)
		if not robbers.is_empty():
			_rob_store(pick(robbers))


## 04_alife.md: 3 to 5 burglars per district. When one leaves for good, a broke local takes it up.
func _replace_burglars() -> void:
	var count: int = 0
	var candidates: Array[CitizenRecord] = []
	for c: CitizenRecord in w.citizens.values():
		if not c.is_active():
			continue
		if c.archetype == &"arch_burglar":
			count += 1
		elif c.archetype == &"arch_citizen" and c.job_business == &"" and c.age < 50 and (c.has_trait(&"debtor") or c.has_trait(&"user")):
			candidates.append(c)
	if count >= w.tuning.burglars_min or candidates.is_empty():
		return
	var c: CitizenRecord = pick(candidates)
	c.archetype = &"arch_burglar"
	w.generator.build_schedule(c)
	w.schedule.wake(c, w.now + 1)


func _burgle(thief: CitizenRecord) -> void:
	var t: SimTuning = w.tuning
	var target: Array = _pick_home(thief)
	if target.is_empty():
		return
	var bld: BuildingRecord = target[0]
	var unit: StringName = target[1]
	var victims: Array = bld.occupants[unit]
	var home_now: Array[CitizenRecord] = []
	for id: StringName in victims:
		var v: CitizenRecord = w.citizens[id]
		if v.location == bld.id and v.status == &"normal":
			home_now.append(v)
	var unit_label: String = String(unit).get_slice("_", String(unit).get_slice_count("_") - 1)
	var where: String = "unit %s at %s" % [unit_label, w.name_of(bld.id)]
	if chance(w.police.interrupt_chance(bld.block)):
		_mark_block(bld.block, t.crime_index_burglary * 0.5)
		w.police.arrest(thief, "by a patrol while breaking into %s" % where, bld.block)
		return
	for v: CitizenRecord in home_now:
		var odds: float = t.resident_catch_brave if v.has_trait(&"brave") else t.resident_catch
		if v.activity == &"sleep" and v.has_trait(&"heavy_sleeper"):
			odds = 0.0
		if chance(odds):
			var e: Dictionary = w.record(&"burglary_foiled", bld.block, bld.id, [thief.id, v.id], "%s woke up and chased %s out of %s." % [w.name_of(v.id), w.name_of(thief.id), where])
			_mark_block(bld.block, t.crime_index_burglary * 0.5)
			w.police.open_case(&"attempted_burglary", thief.id, bld.block, t.witness_evidence * 2.0)
			w.rumors.seed(e, [v.id])
			return
	var take: int = 0
	for id: StringName in victims:
		var v: CitizenRecord = w.citizens[id]
		take += int(v.possessions.cash) / 2 + int(v.possessions.valuables) * t.valuable_worth
		v.possessions.cash = int(v.possessions.cash) / 2
		v.possessions.valuables = maxi(0, int(v.possessions.valuables) - 1)
		v.last_robbed_day = w.day()
		v.remember(w.day(), &"burgled", thief.id, t.memory_cap)
	thief.possessions.cash = int(thief.possessions.cash) + take
	var witnesses: Array = _witnesses(bld, victims)
	var e: Dictionary = w.record(&"burglary", bld.block, bld.id, [thief.id] + victims, "%s burgled %s and got away with about $%d." % [w.name_of(thief.id), where, take])
	_mark_block(bld.block, t.crime_index_burglary)
	w.police.open_case(&"burglary", thief.id, bld.block, witnesses.size() * t.witness_evidence)
	w.rumors.seed(e, witnesses + victims)


## Scores a sample of homes: empty ones first, richer ones, weaker locks, no dog.
func _pick_home(thief: CitizenRecord) -> Array:
	var best: Array = []
	var best_score: float = -INF
	var units: Array = []
	for b: BuildingRecord in w.buildings.values():
		for u: StringName in b.occupants:
			if u != thief.home_unit and not (b.occupants[u] as Array).is_empty():
				units.append([b, u])
	for i: int in mini(w.tuning.burglary_sample, units.size()):
		var cand: Array = pick(units)
		var b: BuildingRecord = cand[0]
		var score: float = rng.randf() * 0.5 - b.security_tier * 0.3
		var empty: bool = true
		for id: StringName in b.occupants[cand[1]]:
			var v: CitizenRecord = w.citizens[id]
			score += v.wealth / 100.0
			if v.possessions.dog:
				score -= 0.8
			if v.location == b.id:
				empty = false
		if empty:
			score += 1.5
		if score > best_score:
			best_score = score
			best = cand
	return best


func _mug(mugger: CitizenRecord) -> void:
	var t: SimTuning = w.tuning
	var block: StringName = w.block_of(mugger.location)
	var marks: Array[CitizenRecord] = []
	for c: CitizenRecord in w.citizens.values():
		if c.activity == &"travel" and c.status == &"normal" and c.faction == &"" and w.block_of(c.travel_to) == block:
			marks.append(c)
	if marks.is_empty():
		return
	var v: CitizenRecord = pick(marks)
	if chance(w.police.interrupt_chance(block)):
		w.police.arrest(mugger, "mid-mugging on %s" % w.corner_name(mugger.location), block)
		return
	var take: int = int(v.possessions.cash)
	v.possessions.cash = 0
	v.last_robbed_day = w.day()
	v.remember(w.day(), &"mugged", mugger.id, t.memory_cap)
	mugger.possessions.cash = int(mugger.possessions.cash) + take
	(w.factions[mugger.faction] as FactionRecord).treasury += take / 2
	var e: Dictionary = w.record(&"mugging", block, mugger.location, [mugger.id, v.id], "%s mugged %s on the walk to %s for $%d." % [w.name_of(mugger.id), w.name_of(v.id), w.name_of(v.travel_to), take])
	_mark_block(block, t.crime_index_mugging)
	w.police.open_case(&"mugging", mugger.id, block, t.witness_evidence)
	w.rumors.seed(e, [v.id])


func _rob_store(robber: CitizenRecord) -> void:
	var t: SimTuning = w.tuning
	var open: Array[BusinessRecord] = []
	for b: BusinessRecord in w.businesses.values():
		if b.open:
			open.append(b)
	if open.is_empty():
		return
	var biz: BusinessRecord = pick(open)
	var block: StringName = w.block_of(biz.building)
	if chance(w.police.interrupt_chance(block) + biz.security_tier * 0.05):
		w.police.arrest(robber, "trying to stick up %s" % biz.display_name, block)
		return
	var take: int = roundi(biz.revenue_per_day * rng.randf_range(0.2, 0.6))
	biz.robberies += 1
	biz.health = maxf(0.0, biz.health - t.robbery_health_hit)
	biz.security_tier = mini(biz.security_tier + 1, t.max_security_tier)
	robber.possessions.cash = int(robber.possessions.cash) + take
	var e: Dictionary = w.record(&"robbery", block, biz.building, [robber.id, biz.id], "%s robbed %s at gunpoint for $%d. They put in a camera the next day." % [w.name_of(robber.id), biz.display_name, take])
	_mark_block(block, t.crime_index_robbery)
	w.police.open_case(&"robbery", robber.id, block, biz.staff.size() * t.witness_evidence + t.witness_evidence)
	w.rumors.seed(e, biz.staff.duplicate())


## Users buy from whoever holds the nearest staffed corner. Same pool the player will sell to.
func _street_sales() -> void:
	var t: SimTuning = w.tuning
	for c: CitizenRecord in w.citizens.values():
		if not c.has_trait(&"user") or c.status != &"normal":
			continue
		var corner: StringName = w.faction_sys.nearest_open_corner(w.pos_of(c.home_building))
		if corner == &"":
			c.needs.product = minf(1.0, float(c.needs.product) + 0.3)
			continue
		var f: FactionRecord = w.factions[w.corner_holder(corner)]
		var spend: int = mini(int(c.possessions.cash), rng.randi_range(t.user_spend.x, t.user_spend.y))
		c.possessions.cash = int(c.possessions.cash) - spend
		c.needs.product = 0.0
		f.treasury += spend
		var dealer: CitizenRecord = w.citizens.get(w.faction_sys.dealer_at(corner))
		if dealer and not c.relationships.has(dealer.id):
			w.generator.link(c, dealer, &"dealer", 0.3)
		_mark_block(w.block_of(corner), t.crime_index_sale)


func _witnesses(bld: BuildingRecord, exclude: Array) -> Array:
	var out: Array = []
	for c: CitizenRecord in w.people_at(bld.id):
		if not exclude.has(c.id) and (c.has_trait(&"nosy") or chance(0.3)):
			out.append(c.id)
	return out


func _mark_block(block: StringName, amount: float) -> void:
	var blk: BlockRecord = w.blocks.get(block)
	if blk:
		blk.crime_index = minf(100.0, blk.crime_index + amount)
