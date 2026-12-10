class_name SimWorld
extends RefCounted
## The offline A-Life simulation. 11_technical_architecture.md, The simulation core.
## Plain data and systems, no scene nodes, so it runs headless and in tests.
## Stores are id -> record dictionaries; insertion order is stable, which keeps runs reproducible.

signal event_logged(entry: Dictionary)

const MINUTES_PER_DAY: int = 1440
const PLACE_STREET: StringName = &"street"
const PLACE_ELSEWHERE: StringName = &"elsewhere"
const PLACE_JAIL: StringName = &"jail"

var world_seed: int
var tuning: SimTuning
var names: NamePoolDef
var district: DistrictDef
var now: int

var citizens: Dictionary = {}
var buildings: Dictionary = {}
var blocks: Dictionary = {}
var businesses: Dictionary = {}
var factions: Dictionary = {}
var cases: Dictionary = {}
var event_log: EventLog = EventLog.new()

## Static geometry from the defs: place id -> position, place id -> block id.
var place_pos: Dictionary = {}
var place_block: Dictionary = {}
var corner_ids: Array[StringName] = []
var faction_colors: Dictionary = {}
var building_names: Dictionary = {}

var generator: CitizenGenerator
var schedule: ScheduleSystem
var life: LifeEventSystem
var crime: CrimeSystem
var police: PoliceSystem
var faction_sys: FactionSystem
var economy: EconomySim
var rumors: RumorSystem
var weather: WeatherSystem

var _id_counters: Dictionary = {}


func setup(p_district: DistrictDef, faction_defs: Array[FactionDef], p_tuning: SimTuning, p_names: NamePoolDef, p_seed: int, start_minute: int) -> void:
	district = p_district
	tuning = p_tuning
	names = p_names
	world_seed = p_seed
	now = start_minute
	_build_static()
	generator = CitizenGenerator.new(self, 1)
	schedule = ScheduleSystem.new(self, 2)
	life = LifeEventSystem.new(self, 3)
	crime = CrimeSystem.new(self, 4)
	police = PoliceSystem.new(self, 5)
	faction_sys = FactionSystem.new(self, 6)
	economy = EconomySim.new(self, 7)
	rumors = RumorSystem.new(self, 8)
	weather = WeatherSystem.new(self, 9)
	_build_records(faction_defs)
	generator.populate()
	faction_sys.staff_corners()
	police.on_day()
	economy.on_day_blocks()
	for c: CitizenRecord in citizens.values():
		schedule.place_now(c)


func advance_minutes(count: int) -> void:
	for i: int in count:
		now += 1
		schedule.on_minute(now)
		if now % 60 != 0:
			continue
		crime.on_hour(hour())
		if weekday() == 6 and hour() == 3:
			faction_sys.on_week()
		if now % MINUTES_PER_DAY != 0:
			continue
		# Daily order: the day's weather, people's lives, then police, money, turf, gossip, so each sees the last.
		weather.on_day()
		life.on_day()
		crime.on_day()
		police.on_day()
		economy.on_day()
		faction_sys.on_day()
		rumors.on_day()


func day() -> int:
	return now / MINUTES_PER_DAY


func hour() -> int:
	return (now % MINUTES_PER_DAY) / 60


func minute_of_day() -> int:
	return now % MINUTES_PER_DAY


func weekday() -> int:
	return day() % 7


func new_id(prefix: String) -> StringName:
	var n: int = _id_counters.get(prefix, 0) + 1
	_id_counters[prefix] = n
	return StringName("%s_%04d" % [prefix, n])


func record(type: StringName, block: StringName, place: StringName, actors: Array, text: String) -> Dictionary:
	var e: Dictionary = event_log.add(now, type, block, place, actors, text)
	event_logged.emit(e)
	return e


func active_citizens() -> Array[CitizenRecord]:
	var out: Array[CitizenRecord] = []
	for c: CitizenRecord in citizens.values():
		if c.is_active():
			out.append(c)
	return out


func block_of(place: StringName) -> StringName:
	return place_block.get(place, &"")


func pos_of(place: StringName) -> Vector2:
	return place_pos.get(place, Vector2.ZERO)


func travel_minutes(from: StringName, to: StringName) -> int:
	var d: float = pos_of(from).distance_to(pos_of(to))
	return tuning.travel_base_min + ceili(d / tuning.walk_m_per_min)


func name_of(id: StringName) -> String:
	var c: CitizenRecord = citizens.get(id)
	if c:
		return c.name if c.nickname == "" else "%s \"%s\"" % [c.name, c.nickname]
	var b: BusinessRecord = businesses.get(id)
	if b:
		return b.display_name
	var f: FactionRecord = factions.get(id)
	if f:
		return f.display_name
	return building_names.get(id, String(id))


## Who is inside a building right now (home, working, haunting).
func people_at(place: StringName) -> Array[CitizenRecord]:
	var out: Array[CitizenRecord] = []
	for c: CitizenRecord in citizens.values():
		if c.location == place and c.is_active() and c.status != &"arrested":
			out.append(c)
	return out


## corner_kessler_8th -> "Kessler and 8th"
func corner_name(corner: StringName) -> String:
	var parts: PackedStringArray = String(corner).trim_prefix("corner_").split("_")
	return "%s and %s" % [parts[0].capitalize(), parts[1]] if parts.size() == 2 else String(corner)


func corner_holder(corner: StringName) -> StringName:
	for f: FactionRecord in factions.values():
		if f.turf.has(corner):
			return f.id
	return &""


func _build_static() -> void:
	for b: BlockDef in district.blocks:
		for i: int in b.corners.size():
			corner_ids.append(b.corners[i])
			place_pos[b.corners[i]] = b.corner_positions[i]
			place_block[b.corners[i]] = b.id
	for bd: BuildingDef in district.buildings:
		place_pos[bd.id] = bd.plan_position
		place_block[bd.id] = bd.block
		building_names[bd.id] = bd.display_name
	place_pos[PLACE_ELSEWHERE] = tuning.elsewhere_position
	place_pos[PLACE_JAIL] = tuning.jail_position


func _build_records(faction_defs: Array[FactionDef]) -> void:
	for bd: BlockDef in district.blocks:
		var br := BlockRecord.new()
		br.id = bd.id
		br.rent_level = bd.base_rent
		br.property_value = bd.base_property_value
		blocks[br.id] = br
	for d: BuildingDef in district.buildings:
		var r := BuildingRecord.new()
		r.id = d.id
		r.block = d.block
		r.kind = d.kind
		r.security_tier = d.base_security_tier
		for u: UnitDef in d.units:
			r.occupants[u.id] = []
			r.unit_capacity[u.id] = u.max_occupants
		buildings[r.id] = r
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 9
	for d: BusinessDef in district.businesses:
		economy.open_business(d, d.display_name, rng)
	for fd: FactionDef in faction_defs:
		var f := FactionRecord.new()
		f.id = fd.id
		f.display_name = fd.display_name
		f.treasury = fd.starting_treasury
		f.goals = fd.goals.duplicate()
		for corner: StringName in fd.starting_turf:
			f.turf[corner] = tuning.turf_start_pressure
		factions[f.id] = f
		faction_colors[f.id] = fd.color
	for f: FactionRecord in factions.values():
		for other: FactionRecord in factions.values():
			if other != f:
				f.relationships[other.id] = tuning.faction_start_relationship
	faction_sys.street_crimes = {}
	for fd: FactionDef in faction_defs:
		faction_sys.street_crimes[fd.id] = fd.street_crimes
		faction_sys.starting_members[fd.id] = fd.starting_members


## The Phase 1 world: test district, starting factions, default tuning and names.
static func create_test(p_seed: int, start_minute: int = 480) -> SimWorld:
	var w := SimWorld.new()
	var factions_list: Array[FactionDef] = [load("res://data/factions/faction_ferrante.tres"), load("res://data/factions/faction_mercer_boys.tres")]
	w.setup(load("res://data/districts/test_district.tres"), factions_list, load("res://data/tuning/sim.tres"), load("res://data/npcs/name_pool.tres"), p_seed, start_minute)
	return w


## Systems and the world point at each other; break the cycle so RefCounted can free them.
func dispose() -> void:
	for s: SimSystem in [generator, schedule, life, crime, police, faction_sys, economy, rumors]:
		s.w = null
