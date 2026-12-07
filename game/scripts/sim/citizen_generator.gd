class_name CitizenGenerator
extends SimSystem
## Makes citizens from the seed: homes, jobs, traits, wealth, relationships, schedules.
## 04_alife.md, Citizens. Also builds schedules for anyone whose life changes later.

const TRAITS: Array[StringName] = [&"nosy", &"brave", &"drunk", &"paranoid", &"gossip", &"heavy_sleeper", &"night_owl", &"dog_owner", &"religious", &"debtor", &"user"]
const WEEKDAYS: int = 0b0011111
const TUE_SAT: int = 0b0111110
const FRI_SAT: int = 0b0110000


func populate() -> void:
	var target: int = roundi(w.district.population_capacity * w.tuning.initial_fill)
	var units: Array = _all_units()
	# Spread people over units first, then top up, so no unit starts overfull.
	var made: int = 0
	var pass_i: int = 0
	while made < target and pass_i < 4:
		for u: Array in units:
			if made >= target:
				break
			var bld: BuildingRecord = u[0]
			var unit: StringName = u[1]
			if (bld.occupants[unit] as Array).size() < (bld.unit_capacity[unit] as int) and chance(0.75 if pass_i == 0 else 0.5):
				make_citizen(bld, unit, false)
				made += 1
		pass_i += 1
	_assign_jobs()
	_assign_criminals()
	for c: CitizenRecord in w.citizens.values():
		_link_relationships(c)
		build_schedule(c)


## Creates one citizen living in the given unit. moving_in marks replacements arriving later.
func make_citizen(bld: BuildingRecord, unit: StringName, moving_in: bool) -> CitizenRecord:
	var c := CitizenRecord.new()
	c.id = w.new_id("cit")
	c.name = "%s %s" % [pick(Array(w.names.first_names)), pick(Array(w.names.last_names))]
	if chance(w.tuning.nickname_chance):
		c.nickname = pick(Array(w.names.nicknames))
	c.age = rng.randi_range(18, 82)
	c.home_building = bld.id
	c.home_unit = unit
	c.location = bld.id
	var block: BlockRecord = w.blocks[bld.block]
	# Rent shapes who lives where: pricier blocks hold wealthier people, crime pushes it down.
	var base: float = 20.0 + block.rent_level / 20.0 - block.crime_index * 0.2
	c.wealth = clampi(roundi(base + rng.randfn(0.0, 14.0)), 0, 100)
	var n_traits: int = rng.randi_range(2, 3)
	while c.traits.size() < n_traits:
		var i: int = pick_weighted(_trait_weights(c))
		if not c.traits.has(TRAITS[i]):
			c.traits.append(TRAITS[i])
	c.possessions = {"car": "", "cash": c.wealth * 3, "valuables": rng.randi_range(0, 3) + c.wealth / 30, "dog": c.has_trait(&"dog_owner")}
	if c.wealth > 40 and chance(0.5):
		c.possessions.car = pick(Array(w.names.car_models))
	(bld.occupants[unit] as Array).append(c.id)
	w.citizens[c.id] = c
	if moving_in:
		take_local_job(c)
		_link_relationships(c)
		build_schedule(c)
	return c


func _trait_weights(c: CitizenRecord) -> Array[float]:
	var out: Array[float] = []
	for t: StringName in TRAITS:
		var wt: float = w.tuning.trait_weights.get(t, 1.0)
		if t == &"debtor" or t == &"user":
			wt *= 1.6 if c.wealth < 30 else 0.6
		out.append(wt)
	return out


func _all_units() -> Array:
	var out: Array = []
	for b: BuildingRecord in w.buildings.values():
		for u: StringName in b.occupants:
			out.append([b, u])
	return out


func _assign_jobs() -> void:
	for c: CitizenRecord in w.citizens.values():
		if c.age > 66 or not chance(w.tuning.employment_rate):
			continue
		if not take_local_job(c) or chance(w.tuning.elsewhere_job_share):
			c.job_business = SimWorld.PLACE_ELSEWHERE


## Fills an open staff slot in the district. Returns false when every slot is taken.
func take_local_job(c: CitizenRecord) -> bool:
	var open: Array[BusinessRecord] = []
	for b: BusinessRecord in w.businesses.values():
		if b.open and b.staff.size() < b.staff_slots:
			open.append(b)
	if open.is_empty():
		return false
	var biz: BusinessRecord = pick(open)
	biz.staff.append(c.id)
	c.job_business = biz.id
	return true


func _assign_criminals() -> void:
	var pool: Array[CitizenRecord] = []
	for c: CitizenRecord in w.citizens.values():
		if c.job_business == &"" and c.age < 50:
			pool.append(c)
	_shuffle(pool)
	var burglars: int = rng.randi_range(w.tuning.burglars_min, w.tuning.burglars_max)
	# Burglars first: they are few and every district needs them; factions take what's left.
	for i: int in burglars:
		if pool.is_empty():
			break
		(pool.pop_back() as CitizenRecord).archetype = &"arch_burglar"
	for f: FactionRecord in w.factions.values():
		for i: int in w.faction_sys.starting_members.get(f.id, 0):
			if pool.is_empty():
				break
			var c: CitizenRecord = pool.pop_back()
			c.faction = f.id
			c.archetype = &"arch_soldier"
			f.members.append(c.id)


func _link_relationships(c: CitizenRecord) -> void:
	var cap: int = w.tuning.max_relationships
	var housemates: Array = (w.buildings[c.home_building] as BuildingRecord).occupants[c.home_unit]
	for other_id: StringName in housemates:
		if other_id != c.id:
			var partner: bool = housemates.size() == 2 and chance(0.6)
			link(c, w.citizens[other_id], &"partner" if partner else &"roommate", 0.7)
	if w.businesses.has(c.job_business):
		for other_id: StringName in (w.businesses[c.job_business] as BusinessRecord).staff:
			if other_id != c.id and c.relationships.size() < cap:
				link(c, w.citizens[other_id], &"coworker", 0.4)
	var all: Array = w.citizens.keys()
	var tries: int = 0
	while c.relationships.size() < rng.randi_range(2, cap) and tries < 12:
		tries += 1
		var other: CitizenRecord = w.citizens[pick(all)]
		if other == c or not other.is_active() or c.relationships.has(other.id):
			continue
		var same_block: bool = w.block_of(other.home_building) == w.block_of(c.home_building)
		if same_block or chance(0.3):
			link(c, other, &"enemy" if chance(0.08) else &"friend", rng.randf_range(0.2, 0.9))


func link(a: CitizenRecord, b: CitizenRecord, type: StringName, strength: float) -> void:
	var cap: int = w.tuning.max_relationships
	if a.relationships.size() >= cap or b.relationships.size() >= cap:
		return
	a.relationships[b.id] = {"type": type, "strength": strength}
	b.relationships[a.id] = {"type": type, "strength": strength}


## Rebuilds a citizen's week from their job, archetype and traits. 05_npc_ai.md, Schedules.
func build_schedule(c: CitizenRecord) -> void:
	var home: StringName = c.home_building
	var haunt: StringName = _haunt_for(c)
	var s: Array[ScheduleBlock] = []
	match c.archetype:
		&"arch_burglar":
			s = [_b(4 * 60, &"sleep", home), _b(13 * 60, &"home", home), _b(18 * 60, &"haunt", haunt), _b(22 * 60, &"prowl", _prowl_spot(c))]
		&"arch_dealer":
			var post: StringName = w.faction_sys.post_of(c.id)
			s = [_b(3 * 60, &"sleep", home), _b(11 * 60, &"home", home), _b(12 * 60, &"deal", post)]
		&"arch_soldier":
			var hang: StringName = w.faction_sys.hangout_of(c.faction)
			s = [_b(3 * 60, &"sleep", home), _b(12 * 60, &"home", home), _b(15 * 60, &"haunt", haunt), _b(20 * 60, &"hang", hang)]
		_:
			if c.job_business != &"":
				s = _work_week(c, home, haunt)
			else:
				var out_days: int = rng.randi_range(1, 127)
				s = [_b(9 * 60 + 30, &"home", home), _b(11 * 60, &"haunt", haunt, out_days), _b(14 * 60, &"home", home), _b(20 * 60, &"haunt", haunt, FRI_SAT | (out_days & 0b0001111)), _b(23 * 60 + 15, &"home", home), _b(23 * 60 + 45, &"sleep", home)]
	if c.has_trait(&"night_owl"):
		_shift(s, w.tuning.night_owl_shift_min)
	s.sort_custom(func(a: ScheduleBlock, b: ScheduleBlock) -> bool: return a.start < b.start)
	c.schedule = s


func _work_week(c: CitizenRecord, home: StringName, haunt: StringName) -> Array[ScheduleBlock]:
	var job_place: StringName = SimWorld.PLACE_ELSEWHERE
	var shift: int = (pick([6, 8, 9]) as int) * 60
	var days: int = WEEKDAYS
	var biz: BusinessRecord = w.businesses.get(c.job_business)
	if biz:
		job_place = biz.building
		shift = w.economy.shift_start(biz) * 60
		days = TUE_SAT if biz.kind in [&"bar", &"diner", &"liquor_store"] else WEEKDAYS
	elif chance(0.3):
		days = TUE_SAT
	var leave: int = posmod(shift - w.travel_minutes(home, job_place), 1440)
	var off_days: int = ScheduleBlock.ALL_DAYS & ~days
	return [
		_b(posmod(leave - 60, 1440), &"home", home),
		_b(leave, &"work", job_place, days),
		_b((shift + 8 * 60) % 1440, &"home", home, days),
		_b(13 * 60, &"haunt", haunt, off_days),
		_b(16 * 60, &"home", home, off_days),
		_b(20 * 60 + 30, &"haunt", haunt, FRI_SAT),
		_b(23 * 60, &"home", home),
		_b(23 * 60 + 30, &"sleep", home),
	]


## Moves every block later; blocks pushed past midnight land on the next day.
func _shift(s: Array[ScheduleBlock], minutes: int) -> void:
	for b: ScheduleBlock in s:
		b.start += minutes
		if b.start >= 1440:
			b.start -= 1440
			b.days = ((b.days << 1) | (b.days >> 6)) & ScheduleBlock.ALL_DAYS


## Burglars loiter on a corner of their own block while they look for a mark.
func _prowl_spot(c: CitizenRecord) -> StringName:
	for bd: BlockDef in w.district.blocks:
		if bd.id == w.block_of(c.home_building) and not bd.corners.is_empty():
			return bd.corners[bd.corners.size() - 1]
	return c.home_building


func _haunt_for(c: CitizenRecord) -> StringName:
	if not c.haunts.is_empty() and w.place_pos.has(c.haunts[0]):
		return c.haunts[0]
	var options: Array[StringName] = []
	for b: BusinessRecord in w.businesses.values():
		if b.open and b.kind in w.tuning.haunt_kinds:
			options.append(b.building)
	for bd: BuildingDef in w.district.buildings:
		if bd.kind == &"civic":
			options.append(bd.id)
	c.haunts = [pick(options) if not options.is_empty() else c.home_building]
	return c.haunts[0]


func _b(start: int, activity: StringName, place: StringName, days: int = ScheduleBlock.ALL_DAYS) -> ScheduleBlock:
	return ScheduleBlock.make(start, activity, place, days)


func _shuffle(arr: Array) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t
