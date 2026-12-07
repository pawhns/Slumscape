class_name Inventory
extends RefCounted
## Pockets and a volume-based bag. 03_player_and_controls.md, Inventory.
## Items are stored by id; counts stack up to the item's stack_max.

const POCKET_SLOTS: int = 6
const POCKET_MAX_L: float = 0.5 ## anything bigger needs the bag
const BAGS: Dictionary = {&"backpack": 20.0, &"duffel": 45.0, &"hockey_bag": 70.0}

var pockets: Array[Dictionary] = [] ## {id, count}
var bag_kind: StringName = &"backpack" ## empty when the player carries no bag
var bag: Array[Dictionary] = []


func bag_capacity_l() -> float:
	return BAGS.get(bag_kind, 0.0)


func bag_used_l() -> float:
	var v: float = 0.0
	for e: Dictionary in bag:
		v += ItemDb.get_item(e.id).volume_l * int(e.count)
	return v


func weight_kg() -> float:
	var w: float = 0.0
	for e: Dictionary in pockets + bag:
		w += ItemDb.get_item(e.id).weight_kg * int(e.count)
	return w


## Pockets first for small things, then the bag. Two-handed items never go in.
## Returns where it went: &"pocket", &"bag", or &"" when there is no room.
func add(item: ItemDef) -> StringName:
	if item.hands == 2:
		return &""
	if item.volume_l <= POCKET_MAX_L and _stack_or_append(pockets, item, POCKET_SLOTS):
		return &"pocket"
	if bag_kind != &"" and bag_used_l() + item.volume_l <= bag_capacity_l() + 0.0001 and _stack_or_append(bag, item, 1000):
		return &"bag"
	return &""


func remove(id: StringName) -> bool:
	for list: Array[Dictionary] in [bag, pockets]:
		for i: int in list.size():
			if list[i].id == id:
				list[i].count = int(list[i].count) - 1
				if int(list[i].count) <= 0:
					list.remove_at(i)
				return true
	return false


func count(id: StringName) -> int:
	var n: int = 0
	for e: Dictionary in pockets + bag:
		if e.id == id:
			n += int(e.count)
	return n


func _stack_or_append(list: Array[Dictionary], item: ItemDef, max_slots: int) -> bool:
	for e: Dictionary in list:
		if e.id == item.id and int(e.count) < item.stack_max:
			e.count = int(e.count) + 1
			return true
	if list.size() >= max_slots:
		return false
	list.append({"id": item.id, "count": 1})
	return true


func to_dict() -> Dictionary:
	return {"pockets": pockets.duplicate(true), "bag_kind": String(bag_kind), "bag": bag.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	bag_kind = StringName(d.get("bag_kind", "backpack"))
	pockets.clear()
	bag.clear()
	for e: Dictionary in d.get("pockets", []):
		pockets.append({"id": StringName(e.id), "count": int(e.count)})
	for e: Dictionary in d.get("bag", []):
		bag.append({"id": StringName(e.id), "count": int(e.count)})
