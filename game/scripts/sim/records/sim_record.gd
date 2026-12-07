class_name SimRecord
extends RefCounted
## Base for sim records. to_dict/from_dict walk the script's own vars, so adding a field never
## needs serializer changes. Output is JSON-safe (saves are JSON, never Resources).
## Subclasses with nested records override _encode_field/_decode_field for those fields only.


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[p.name] = _encode_field(p.name, get(p.name))
	return out


## Typed vars convert JSON floats back to int and Strings back to StringName on assignment.
func from_dict(data: Dictionary) -> SimRecord:
	for p: Dictionary in get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not data.has(p.name):
			continue
		var value: Variant = _decode_field(p.name, data[p.name])
		if p.type == TYPE_ARRAY:
			(get(p.name) as Array).assign(value)
		else:
			set(p.name, value)
	return self


func _encode_field(_field: String, value: Variant) -> Variant:
	return SimRecord.encode(value)


func _decode_field(_field: String, value: Variant) -> Variant:
	return value


static func encode(value: Variant) -> Variant:
	match typeof(value):
		TYPE_STRING_NAME:
			return String(value)
		TYPE_ARRAY:
			var arr: Array = []
			for e: Variant in value:
				arr.append(encode(e))
			return arr
		TYPE_DICTIONARY:
			var dict: Dictionary = {}
			for k: Variant in value:
				dict[str(k)] = encode(value[k])
			return dict
		TYPE_OBJECT:
			return (value as SimRecord).to_dict() if value is SimRecord else null
	return value
