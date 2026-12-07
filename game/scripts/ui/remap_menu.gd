class_name RemapMenu
extends PanelContainer
## Remapping stub: every action with its keyboard/mouse and gamepad binding; click one, press
## the new input. The real menu is the printed settings form (10_art_direction.md, UI); this is
## the working plumbing under it.

var _waiting_action: String = ""
var _list: VBoxContainer


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 600)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	Settings.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.pressed.connect(Settings.reset_bindings)
	_list.add_child(reset)
	for action: String in InputBindings.DEFAULTS:
		var row := HBoxContainer.new()
		var name_label := Label.new()
		name_label.text = action.replace("_", " ").capitalize()
		name_label.custom_minimum_size.x = 180
		row.add_child(name_label)
		var b := Button.new()
		b.text = "press a key..." if action == _waiting_action else _describe(action)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_waiting_action = action
			_rebuild())
		row.add_child(b)
		if action in InputBindings.HOLD_ACTIONS:
			var t := CheckBox.new()
			t.text = "toggle"
			t.button_pressed = Settings.is_toggle(action)
			t.toggled.connect(func(on: bool) -> void:
				Settings.hold_as_toggle[action] = on
				Settings.save_settings())
			row.add_child(t)
		_list.add_child(row)


func _input(event: InputEvent) -> void:
	if _waiting_action == "" or not event.is_pressed() or event.is_echo():
		return
	if InputBindings.from_event(event).is_empty():
		return
	get_viewport().set_input_as_handled()
	var action: String = _waiting_action
	_waiting_action = ""
	Settings.rebind(action, event)


func _describe(action: String) -> String:
	var parts: PackedStringArray = []
	for e: InputEvent in InputMap.action_get_events(action):
		parts.append(e.as_text().replace(" (Physical)", ""))
	return "  |  ".join(parts)
