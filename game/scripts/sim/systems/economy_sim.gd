class_name EconomySim
extends SimSystem
## Business health, closings, reopenings and block values. 04_alife.md, Blocks and businesses:
## health below 20 for 14 days closes a business; vacancies reopen when the block supports it.


func open_business(d: BusinessDef, display_name: String, roll: RandomNumberGenerator) -> BusinessRecord:
	var b := BusinessRecord.new()
	b.id = w.new_id("biz")
	b.display_name = display_name
	b.kind = d.kind
	b.building = d.building
	b.staff_slots = maxi(1, d.staff_roles.size())
	b.revenue_per_day = roll.randi_range(d.legal_income_range.x, d.legal_income_range.y)
	b.costs_per_day = roundi(d.daily_costs * roll.randf_range(w.tuning.cost_spread.x, w.tuning.cost_spread.y))
	b.health = roll.randf_range(w.tuning.start_health.x, w.tuning.start_health.y)
	b.security_tier = 1
	w.businesses[b.id] = b
	var bld: BuildingRecord = w.buildings[d.building]
	bld.business = b.id
	bld.vacant_since_day = -1
	(w.blocks[bld.block] as BlockRecord).businesses.append(b.id)
	return b


func shift_start(b: BusinessRecord) -> int:
	for d: BusinessDef in w.district.businesses:
		if d.kind == b.kind:
			return d.shift_start_hour
	return 9


func on_day() -> void:
	on_day_blocks()
	for b: BusinessRecord in w.businesses.values():
		if b.open:
			_run_business(b)
	_reopen_vacancies()


func on_day_blocks() -> void:
	var t: SimTuning = w.tuning
	for blk: BlockRecord in w.blocks.values():
		blk.crime_index *= t.crime_index_decay
		var open_count: int = 0
		for id: StringName in blk.businesses:
			if (w.businesses[id] as BusinessRecord).open:
				open_count += 1
		blk.foot_traffic = clampf(t.foot_traffic_base + open_count * t.foot_traffic_per_business - blk.crime_index * 0.3, 0.0, 100.0)
		var bd: BlockDef = _block_def(blk.id)
		var target: float = bd.base_property_value * (1.0 - blk.crime_index / 200.0) * (0.8 + blk.foot_traffic / 250.0)
		blk.property_value += roundi((target - blk.property_value) * t.value_drift)
		blk.rent_level = roundi(bd.base_rent * float(blk.property_value) / bd.base_property_value)
		blk.vacancy = _vacancy(blk.id)


func _run_business(b: BusinessRecord) -> void:
	var t: SimTuning = w.tuning
	var blk: BlockRecord = w.blocks[w.block_of(b.building)]
	var conditions: float = (blk.foot_traffic / t.normal_foot_traffic) * (1.0 - (blk.crime_index - t.normal_crime) / t.crime_revenue_scale)
	var revenue: float = b.revenue_per_day * conditions * rng.randf_range(0.85, 1.15)
	b.health = clampf(b.health + (revenue / b.costs_per_day - 1.0) * t.health_gain, 0.0, 100.0)
	b.days_unhealthy = b.days_unhealthy + 1 if b.health < t.close_health else 0
	if b.days_unhealthy >= t.close_after_days:
		close_business(b)


func close_business(b: BusinessRecord) -> void:
	b.open = false
	var bld: BuildingRecord = w.buildings[b.building]
	bld.business = &""
	bld.vacant_since_day = w.day()
	w.record(&"business_closed", bld.block, b.building, [b.id], "%s closed its doors for good. A For Lease sign went up." % b.display_name)
	for id: StringName in b.staff.duplicate():
		w.life.lose_job(w.citizens[id], "lost the job when %s closed" % b.display_name)
	# Regulars find a new spot.
	for c: CitizenRecord in w.citizens.values():
		if c.haunts.has(b.building):
			c.haunts.clear()
			w.generator.build_schedule(c)


func _reopen_vacancies() -> void:
	var t: SimTuning = w.tuning
	for bld: BuildingRecord in w.buildings.values():
		if bld.business != &"" or bld.vacant_since_day < 0 or w.day() - bld.vacant_since_day < t.reopen_min_days:
			continue
		var blk: BlockRecord = w.blocks[bld.block]
		if not chance(t.reopen_chance * (blk.foot_traffic / 50.0) * (1.0 - blk.crime_index / 100.0)):
			continue
		var template: BusinessDef = (pick(w.district.businesses) as BusinessDef).duplicate()
		template.building = bld.id
		var pool: PackedStringArray = w.names.business_names.get(template.kind, PackedStringArray([template.display_name]))
		var b: BusinessRecord = open_business(template, pick(Array(pool)), rng)
		b.health = 55.0
		w.record(&"business_opened", bld.block, bld.id, [b.id], "%s opened in a building that sat empty for %d days." % [b.display_name, w.day() - bld.vacant_since_day])


func _vacancy(block_id: StringName) -> float:
	var units: int = 0
	var empty: int = 0
	for bld: BuildingRecord in w.buildings.values():
		if bld.block != block_id:
			continue
		for u: StringName in bld.occupants:
			units += 1
			if (bld.occupants[u] as Array).is_empty():
				empty += 1
	return float(empty) / units if units > 0 else 0.0


func _block_def(id: StringName) -> BlockDef:
	for bd: BlockDef in w.district.blocks:
		if bd.id == id:
			return bd
	return null
