extends Node
## Player settings, input remaps and accessibility toggles, saved as JSON in user://.
## 11_technical_architecture.md, Autoloads; 03_player_and_controls.md, Accessibility.

signal changed

const PATH: String = "user://settings.json"
const DEADZONE: float = 0.2

var remaps: Dictionary = {} ## action -> [event dicts], only actions the player changed
var hold_as_toggle: Dictionary = {} ## hold action -> true when the player wants it as a toggle
var values: Dictionary = {"fov": 75.0, "bob_scale": 1.0, "mouse_sensitivity": 1.0, "invert_y": false, "msaa": 0, "resolution_scale": 1.0}


func _ready() -> void:
	load_settings()
	apply_bindings()


func apply_bindings() -> void:
	for action: String in InputBindings.DEFAULTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)
		InputMap.action_erase_events(action)
		for d: Dictionary in remaps.get(action, InputBindings.DEFAULTS[action]):
			var e: InputEvent = InputBindings.to_event(d)
			if e:
				InputMap.action_add_event(action, e)


## Replaces the action's binding on the same device class (keyboard/mouse or gamepad).
func rebind(action: String, event: InputEvent) -> void:
	var d: Dictionary = InputBindings.from_event(event)
	if d.is_empty():
		return
	var events: Array = (remaps.get(action, InputBindings.DEFAULTS[action]) as Array).duplicate(true)
	events = events.filter(func(x: Dictionary) -> bool: return InputBindings.is_pad(x) != InputBindings.is_pad(d))
	events.append(d)
	remaps[action] = events
	apply_bindings()
	save_settings()
	changed.emit()


func reset_bindings() -> void:
	remaps.clear()
	apply_bindings()
	save_settings()
	changed.emit()


func is_toggle(action: String) -> bool:
	return bool(hold_as_toggle.get(action, false))


func set_value(key: String, v: Variant) -> void:
	values[key] = v
	save_settings()
	changed.emit()


func save_settings() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"remaps": remaps, "hold_as_toggle": hold_as_toggle, "values": values}, "\t"))


## Bad or missing files fall back to defaults: settings must never block the game from starting.
func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	if typeof(data.get("remaps")) == TYPE_DICTIONARY:
		for action: String in data.remaps:
			if InputBindings.DEFAULTS.has(action) and typeof(data.remaps[action]) == TYPE_ARRAY:
				remaps[action] = data.remaps[action]
	if typeof(data.get("hold_as_toggle")) == TYPE_DICTIONARY:
		hold_as_toggle = data.hold_as_toggle
	if typeof(data.get("values")) == TYPE_DICTIONARY:
		values.merge(data.values, true)
