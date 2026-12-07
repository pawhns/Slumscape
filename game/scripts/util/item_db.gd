class_name ItemDb
extends RefCounted
## Looks up ItemDefs by id from data/items/. Loaded once, on first use.

const DIR: String = "res://data/items/"
static var _items: Dictionary = {}


static func get_item(id: StringName) -> ItemDef:
	if _items.is_empty():
		for f: String in ResourceLoader.list_directory(DIR):
			if f.ends_with(".tres"):
				var d: ItemDef = load(DIR + f)
				_items[d.id] = d
	return _items.get(id)
