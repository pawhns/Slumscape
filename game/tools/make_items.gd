extends SceneTree
## Writes the Phase 2 gym items to data/items/. 12_data_specs.md, Item definitions.
## godot --headless -s res://tools/make_items.gd  (overwrites those files)

## id, name, category, kg, L, hands, value, conspicuousness, tags, graybox size, color
const ITEMS: Array = [
	["loot_tv_crt_27", "27\" CRT TV", "loot", 30.0, 90.0, 2, 300, 1.0, ["electronics"], Vector3(0.68, 0.52, 0.5), Color(0.18, 0.18, 0.2)],
	["supply_crate", "Wooden crate", "supply", 12.0, 60.0, 2, 0, 0.3, [], Vector3(0.6, 0.4, 0.4), Color(0.55, 0.4, 0.25)],
	["supply_soil_25", "Grow medium (25 kg)", "supply", 25.0, 40.0, 2, 0, 0.2, [], Vector3(0.55, 0.15, 0.4), Color(0.3, 0.25, 0.2)],
	["loot_laptop", "Laptop", "loot", 2.6, 3.0, 1, 250, 0.6, ["electronics"], Vector3(0.34, 0.04, 0.26), Color(0.25, 0.25, 0.28)],
	["junk_bottle", "Empty bottle", "loot", 0.4, 0.8, 1, 0, 0.0, [], Vector3(0.08, 0.28, 0.08), Color(0.2, 0.45, 0.25)],
	["junk_brick", "Brick", "loot", 2.3, 1.2, 1, 0, 0.1, [], Vector3(0.2, 0.06, 0.1), Color(0.6, 0.25, 0.18)],
	["key_gym_door", "Key (gym office)", "key", 0.02, 0.01, 0, 0, 0.0, [], Vector3(0.05, 0.01, 0.02), Color(0.8, 0.7, 0.3)],
	["cash_roll", "Roll of cash", "cash", 0.05, 0.05, 0, 0, 0.2, [], Vector3(0.07, 0.03, 0.03), Color(0.4, 0.6, 0.35)],
	["loot_wallet", "Wallet", "loot", 0.15, 0.2, 0, 40, 0.1, [], Vector3(0.11, 0.02, 0.09), Color(0.3, 0.2, 0.12)],
	["tool_flashlight", "Flashlight", "tool", 0.4, 0.4, 0, 15, 0.1, [], Vector3(0.04, 0.04, 0.2), Color(0.15, 0.15, 0.15)],
	["food_canned_beans", "Can of beans", "food", 0.45, 0.45, 0, 1, 0.0, [], Vector3(0.08, 0.11, 0.08), Color(0.7, 0.5, 0.3)],
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/items")
	for a: Array in ITEMS:
		var d := ItemDef.new()
		d.id = StringName(a[0])
		d.display_name = a[1]
		d.category = StringName(a[2])
		d.weight_kg = a[3]
		d.volume_l = a[4]
		d.hands = a[5]
		d.street_value = a[6]
		d.conspicuousness = a[7]
		d.tags.assign(a[8])
		d.graybox_size = a[9]
		d.graybox_color = a[10]
		var err: Error = ResourceSaver.save(d, "res://data/items/%s.tres" % a[0])
		assert(err == OK)
	print("wrote %d items" % ITEMS.size())
	quit()
