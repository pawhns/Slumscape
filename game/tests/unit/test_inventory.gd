extends GutTest
## 03_player_and_controls.md, Inventory: 6 pocket slots, volume bags, two-handed never stowed.


func test_small_items_go_to_pockets_then_bag() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add(ItemDb.get_item(&"key_gym_door")), &"pocket")
	assert_eq(inv.add(ItemDb.get_item(&"loot_laptop")), &"bag")
	assert_almost_eq(inv.bag_used_l(), 3.0, 0.001)


func test_pockets_hold_six_slots() -> void:
	var inv := Inventory.new()
	inv.bag_kind = &""
	var ids: Array[StringName] = [&"key_gym_door", &"cash_roll", &"loot_wallet", &"tool_flashlight", &"food_canned_beans", &"junk_bottle"]
	var placed: int = 0
	for id: StringName in ids:
		if inv.add(ItemDb.get_item(id)) == &"pocket":
			placed += 1
	assert_eq(placed, 5, "the bottle is too big for a pocket")
	assert_eq(inv.add(ItemDb.get_item(&"food_canned_beans")), &"pocket", "stack_max 1: a second can takes the sixth slot")
	assert_eq(inv.add(ItemDb.get_item(&"cash_roll")), &"", "pockets full and no bag")


func test_two_handed_never_fits_and_bag_volume_limits() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add(ItemDb.get_item(&"loot_tv_crt_27")), &"")
	for i: int in 6:
		inv.add(ItemDb.get_item(&"loot_laptop"))
	assert_almost_eq(inv.bag_used_l(), 18.0, 0.01, "backpack is 20 L: six laptops, not seven")
	assert_eq(inv.add(ItemDb.get_item(&"loot_laptop")), &"")


func test_round_trip() -> void:
	var inv := Inventory.new()
	inv.add(ItemDb.get_item(&"cash_roll"))
	inv.add(ItemDb.get_item(&"loot_laptop"))
	var back := Inventory.new()
	back.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_eq(back.count(&"cash_roll"), 1)
	assert_eq(back.count(&"loot_laptop"), 1)
	assert_almost_eq(back.weight_kg(), inv.weight_kg(), 0.001)
