class_name CitizenRecord
extends SimRecord
## 12_data_specs.md, Runtime records. Memory entries are small dicts {day, kind, about}
## and customer is null until the citizen starts using (Phase 6 adds CustomerProfile).

var id: StringName
var name: String
var nickname: String
var age: int
var archetype: StringName = &"arch_citizen" ## arch_citizen, arch_burglar, arch_dealer, arch_soldier
var home_unit: StringName
var home_building: StringName
var job_business: StringName ## empty when unemployed; &"elsewhere" for jobs outside the district
var haunts: Array[StringName] = []
var schedule: Array[ScheduleBlock] = []
var wealth: int
var traits: Array[StringName] = []
var needs: Dictionary = {"money": 0.5, "social": 0.5, "product": 0.0}
var relationships: Dictionary = {} ## other citizen id -> {type, strength}
var memory: Array[Dictionary] = []
var possessions: Dictionary = {"car": "", "cash": 0, "valuables": 0, "dog": false}
var status: StringName = &"normal" ## normal, injured, arrested, dead, moved_away
var status_until_day: int = -1
var faction: StringName
var location: StringName
var activity: StringName = &"home"
var travel_from: StringName
var travel_to: StringName
var travel_start: int
var next_wake: int = -1 ## minute the schedule system next looks at this citizen
var last_robbed_day: int = -1
var last_pos: Array = [] ## [x, y, z], written by the materializer on dematerialize. JSON-safe: never Vector3.


func has_trait(t: StringName) -> bool:
	return traits.has(t)


func is_active() -> bool:
	return status != &"dead" and status != &"moved_away"


func remember(day: int, kind: StringName, about: StringName, cap: int) -> void:
	memory.append({"day": day, "kind": kind, "about": about})
	if memory.size() > cap:
		memory.pop_front()


func _decode_field(field: String, value: Variant) -> Variant:
	if field != "schedule":
		return value
	var blocks: Array[ScheduleBlock] = []
	for d: Dictionary in value:
		blocks.append(ScheduleBlock.new().from_dict(d))
	return blocks
