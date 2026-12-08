extends SceneTree
## Writes the Phase 1 data-only test district, the two starting factions, the name pool and
## sim tuning. 13_production_plan.md, Phase 1: 6 blocks, 30 buildings, 2 businesses per block.
## Run from game/: godot --headless -s res://tools/make_test_district.gd
## Re-running overwrites the files; hand edits to them are lost.

const AVENUES: PackedStringArray = ["kessler", "dock", "mercer", "tanner"]
const STREETS: PackedStringArray = ["7th", "8th", "9th"]
const BLOCK_SIZE: Vector2 = Vector2(90, 70)
const STREET_W: float = 20.0
## kind, income range, daily costs, shift start hour, staff count
const BUSINESS_KINDS: Dictionary = {
	&"bodega": [Vector2i(260, 380), 300, 7, 3],
	&"diner": [Vector2i(320, 460), 380, 6, 5],
	&"bar": [Vector2i(300, 520), 390, 16, 4],
	&"laundromat": [Vector2i(160, 240), 190, 8, 2],
	&"pawn_shop": [Vector2i(200, 360), 260, 10, 2],
	&"barber": [Vector2i(150, 230), 180, 9, 3],
	&"liquor_store": [Vector2i(280, 400), 320, 11, 3],
	&"pizzeria": [Vector2i(300, 420), 350, 11, 5],
	&"check_cashing": [Vector2i(220, 320), 260, 9, 2],
}
const BLOCK_BUSINESSES: Array = [
	[&"bodega", &"diner"], [&"bar", &"laundromat"], [&"pawn_shop", &"barber"],
	[&"liquor_store", &"pizzeria"], [&"bar", &"check_cashing"], [&"bodega", &"diner"],
]

## Phase 3: the whitebox city now has real lots (game/data/world/chunk_index.json). A
## business kind matching one of these named places takes its lot id and world position;
## everything else (homes, workplaces, duplicate business kinds) takes an unnamed lot near
## Mercer Park. 11_technical_architecture.md, World streaming.
const CHUNK_INDEX_PATH: String = "res://data/world/chunk_index.json"
const MERCER_PARK: Vector2 = Vector2(2065.0, 939.0)
const KIND_TO_PLACE: Dictionary = {
	&"bodega": "Lucky's Mart", &"pizzeria": "Big Nero's Pizza", &"bar": "Rusty's",
	&"laundromat": "Suds 'n' Duds Laundromat", &"pawn_shop": "Marisol's Pawn & Loan",
	&"liquor_store": "Liquor store, Kessler Ave", &"check_cashing": "Check-cashing place",
}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var pool: NamePoolDef


func _initialize() -> void:
	rng.seed = 7
	pool = _names()
	_save(pool, "res://data/npcs/name_pool.tres")
	_save(SimTuning.new(), "res://data/tuning/sim.tres")
	var d: DistrictDef = _district()
	_save(d, "res://data/districts/test_district.tres")
	_save(_faction(&"faction_ferrante", "the Ferrante family", Color(0.62, 0.12, 0.14), 12000, ["corner_kessler_7th", "corner_dock_7th", "corner_mercer_7th"], 7, {"expand": 0.4, "defend": 0.5, "get_rich": 0.6, "lie_low": 0.2}, []), "res://data/factions/faction_ferrante.tres")
	_save(_faction(&"faction_mercer_boys", "the Mercer Boys", Color(0.95, 0.75, 0.15), 4000, ["corner_kessler_9th", "corner_dock_9th", "corner_mercer_9th", "corner_tanner_9th"], 9, {"expand": 0.6, "retaliate": 0.5, "defend": 0.3, "lie_low": 0.1}, [&"mugging", &"robbery"]), "res://data/factions/faction_mercer_boys.tres")
	print("test district: %d blocks, %d buildings, %d businesses, capacity %d" % [d.blocks.size(), d.buildings.size(), d.businesses.size(), d.population_capacity])
	quit()


func _district() -> DistrictDef:
	var d := DistrictDef.new()
	d.id = &"district_test"
	d.display_name = "Test District"
	var capacity: int = 0
	var corner_owner: Dictionary = _corner_assignment()
	for r: int in 2:
		for c: int in 3:
			var i: int = r * 3 + c
			var blk := BlockDef.new()
			blk.id = StringName("block_%d" % i)
			blk.display_name = "%s to %s, %s to %s" % [AVENUES[c].capitalize(), AVENUES[c + 1].capitalize(), STREETS[r], STREETS[r + 1]]
			blk.rect = Rect2(Vector2(c, r) * (BLOCK_SIZE + Vector2(STREET_W, STREET_W)) + Vector2(STREET_W, STREET_W) * 0.5, BLOCK_SIZE)
			blk.base_rent = 380 + c * 60 + rng.randi_range(-30, 30)
			blk.base_property_value = blk.base_rent * 130
			for key: Vector2i in corner_owner:
				if corner_owner[key] == i:
					blk.corners.append(StringName("corner_%s_%s" % [AVENUES[key.x], STREETS[key.y]]))
					blk.corner_positions.append(Vector2(key) * (BLOCK_SIZE + Vector2(STREET_W, STREET_W)))
			d.blocks.append(blk)
			capacity += _block_buildings(d, blk, i)
	_remap_to_real_lots(d)
	# Leave slack so move-ins have somewhere to go.
	d.population_capacity = roundi(capacity * 0.8)
	return d


## Replaces each BuildingDef's synthetic id and 2D plan slot with a real lot id and world
## position from chunk_index.json, keeping the same buildings, just relocated.
func _remap_to_real_lots(d: DistrictDef) -> void:
	var chunk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHUNK_INDEX_PATH)).buildings
	var named: Dictionary = KIND_TO_PLACE.duplicate()
	var generic: PackedStringArray = _generic_mercer_lots(chunk)
	var gi: int = 0
	var old_to_new: Dictionary = {}
	for b: BuildingDef in d.buildings:
		var biz: BusinessDef = null
		for other: BusinessDef in d.businesses:
			if other.building == b.id:
				biz = other
				break
		var lot_id: String = ""
		if biz != null and named.has(biz.kind):
			lot_id = _find_lot_by_place(chunk, named[biz.kind])
			named.erase(biz.kind)
		if lot_id == "":
			lot_id = generic[gi]
			gi += 1
		var place: Dictionary = chunk[lot_id]
		old_to_new[b.id] = StringName(lot_id)
		b.id = StringName(lot_id)
		b.plan_position = Vector2(place.center.x, place.center.z)
		if place.get("place", "") != "":
			b.display_name = place.place
	for biz: BusinessDef in d.businesses:
		biz.building = old_to_new.get(biz.building, biz.building)
		biz.id = StringName("biz_%s" % biz.building)


func _find_lot_by_place(chunk: Dictionary, place_name: String) -> String:
	for lot_id: String in chunk:
		if chunk[lot_id].get("place", "") == place_name:
			return lot_id
	return ""


## Unnamed Mercer Flats lots with a real footprint, nearest to Mercer Park first.
func _generic_mercer_lots(chunk: Dictionary) -> PackedStringArray:
	var dists: Dictionary = {}
	for lot_id: String in chunk:
		var v: Dictionary = chunk[lot_id]
		if v.district == "MERCER FLATS" and v.get("place", "") == "" and int(v.floors) >= 1:
			dists[lot_id] = MERCER_PARK.distance_to(Vector2(v.center.x, v.center.z))
	var ids: Array = dists.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return dists[a] < dists[b])
	return PackedStringArray(ids)


## Each intersection belongs to exactly one block so no corner is counted twice.
func _corner_assignment() -> Dictionary:
	var out: Dictionary = {}
	for r: int in 2:
		for c: int in 3:
			out[Vector2i(c, r)] = r * 3 + c
	for c: int in 3:
		out[Vector2i(c, 2)] = 3 + c
	out[Vector2i(3, 0)] = 2
	out[Vector2i(3, 1)] = 2
	out[Vector2i(3, 2)] = 5
	return out


func _block_buildings(d: DistrictDef, blk: BlockDef, i: int) -> int:
	var capacity: int = 0
	var kinds: Array[StringName] = [&"residential", &"residential", &"residential", &"mixed", &"business"]
	if i == 4:
		kinds[2] = &"civic"
	var biz_kinds: Array = BLOCK_BUSINESSES[i]
	var biz_n: int = 0
	for j: int in kinds.size():
		var b := BuildingDef.new()
		b.id = StringName("bld_b%d_%d" % [i, j])
		b.district = d.id
		b.block = blk.id
		b.kind = kinds[j]
		var slot: Vector2 = Vector2(15 + j * 30, 18) if j < 3 else Vector2(25 + (j - 3) * 40, 52)
		b.plan_position = blk.rect.position + slot
		b.base_price = blk.base_property_value * rng.randi_range(2, 5)
		b.base_security_tier = rng.randi_range(0, 2)
		var n_units: int = 0
		match b.kind:
			&"residential": n_units = rng.randi_range(3, 5)
			&"mixed": n_units = 2
		for u: int in n_units:
			var unit := UnitDef.new()
			unit.id = StringName("%s_%d%s" % [b.id, u / 2 + 1, "AB"[u % 2]])
			unit.floor = u / 2 + 1
			unit.max_occupants = rng.randi_range(1, 4)
			capacity += unit.max_occupants
			b.units.append(unit)
		if b.kind == &"mixed" or b.kind == &"business":
			var kind: StringName = biz_kinds[biz_n]
			biz_n += 1
			var names: PackedStringArray = pool.business_names[kind]
			b.display_name = names[i % names.size()]
			d.businesses.append(_business(b, kind))
		elif b.kind == &"civic":
			b.display_name = "Mercer Park court"
		else:
			b.display_name = "%d %s St" % [rng.randi_range(1, 60) * 2 + 100, AVENUES[i % 3].capitalize()]
		d.buildings.append(b)
	return capacity


func _business(b: BuildingDef, kind: StringName) -> BusinessDef:
	var spec: Array = BUSINESS_KINDS[kind]
	var biz := BusinessDef.new()
	biz.id = StringName("biz_%s" % b.id)
	biz.display_name = b.display_name
	biz.kind = kind
	biz.building = b.id
	biz.price = b.base_price
	biz.legal_income_range = spec[0]
	biz.daily_costs = spec[1]
	biz.shift_start_hour = spec[2]
	for s: int in spec[3]:
		biz.staff_roles.append(&"staff")
	return biz


func _faction(id: StringName, display: String, color: Color, treasury: int, turf: Array, members: int, goals: Dictionary, crimes: Array) -> FactionDef:
	var f := FactionDef.new()
	f.id = id
	f.display_name = display
	f.color = color
	f.starting_treasury = treasury
	f.starting_turf.assign(turf)
	f.starting_members = members
	f.goals = goals
	f.street_crimes.assign(crimes)
	return f


func _names() -> NamePoolDef:
	var p := NamePoolDef.new()
	p.first_names = ["Darnell", "Maria", "Tommy", "Angela", "Ray", "Denise", "Luis", "Kim", "Frank", "Tasha", "Eddie", "Rosa", "Mike", "Linda", "Andre", "Carol", "Vinny", "Nadia", "Joe", "Brenda", "Hector", "Pam", "Terrence", "Gina", "Walt", "Yolanda", "Sean", "Irina", "Curtis", "Donna", "Paulie", "Keisha", "Stan", "Marisol", "Dmitri", "Sheila", "Reggie", "Theresa", "Kevin", "Lorraine"]
	p.last_names = ["Hughes", "Delgado", "Kowalski", "Brennan", "Okafor", "Russo", "Mendez", "Walsh", "Petrov", "Jackson", "Santos", "Murphy", "DiNapoli", "Washington", "Novak", "Rivera", "O'Hara", "Chen", "Grady", "Vasquez", "Lindqvist", "Morales", "Byrne", "Tate", "Castillo", "Fitzgerald", "Ivanov", "Reyes", "Sullivan", "Moretti"]
	p.nicknames = ["Dice", "Peanut", "Bones", "Lefty", "Smalls", "Junior", "Moose", "Dutch", "Specs", "Biscuit", "Sticks", "Red", "Boo", "Tiny", "Slim", "Cheese"]
	p.car_models = ["'94 Crown Vic", "'98 Camry", "'91 Cutlass", "'99 Civic", "'96 Caprice", "'01 Altima", "'89 Bonneville", "'97 Explorer"]
	p.street_names = ["Kessler Street", "8th Avenue", "Tanner Row", "Dock Street", "Mercer", "Gilman Court"]
	p.crew_suffixes = ["Kings", "Boys", "Crew", "Posse", "Lords"]
	p.business_names = {
		&"bodega": PackedStringArray(["Sunny Deli Grocery", "Reyes Bodega", "Quick Stop Food Mart"]),
		&"diner": PackedStringArray(["Big Nero's", "The Anchor Diner", "Mel's Breakfast"]),
		&"bar": PackedStringArray(["Rusty's", "The Low Tide Tavern", "Shamrock Lounge"]),
		&"laundromat": PackedStringArray(["Suds N Duds", "Kessler Wash Center"]),
		&"pawn_shop": PackedStringArray(["Gold & Loan", "Carver Pawn"]),
		&"barber": PackedStringArray(["Fades by Andre", "Sal's Barbershop"]),
		&"liquor_store": PackedStringArray(["Liquor Locker", "Mercer Wine & Spirits"]),
		&"pizzeria": PackedStringArray(["Pizza Pete's", "Napoli Slice"]),
		&"check_cashing": PackedStringArray(["Ca$h Now", "Check Express"]),
	}
	return p


func _save(res: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = ResourceSaver.save(res, path)
	assert(err == OK, "could not save %s" % path)
