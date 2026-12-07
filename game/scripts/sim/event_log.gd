class_name EventLog
extends RefCounted
## Every notable sim event, in order. Entries are JSON-safe dicts so the log saves as-is and
## two runs can be compared by hash. Systems also read it (newspaper, rumors) later.

var entries: Array[Dictionary] = []


func add(minute: int, type: StringName, block: StringName, place: StringName, actors: Array, text: String) -> Dictionary:
	var ids: Array = []
	for a: Variant in actors:
		ids.append(String(a))
	var e: Dictionary = {"t": minute, "type": String(type), "block": String(block), "place": String(place), "actors": ids, "text": text}
	entries.append(e)
	return e


func count(type: StringName) -> int:
	var n: int = 0
	for e: Dictionary in entries:
		if e.type == type:
			n += 1
	return n


func hash_all() -> int:
	return JSON.stringify(entries).hash()


func to_array() -> Array:
	return entries.duplicate(true)


func from_array(data: Array) -> void:
	entries.assign(data)
