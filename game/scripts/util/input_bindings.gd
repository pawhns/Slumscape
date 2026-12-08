class_name InputBindings
extends RefCounted
## Default bindings, 03_player_and_controls.md, Controls. Each action lists its keyboard/mouse
## and gamepad (Xbox layout) events as small dicts, the same shape remaps are saved in.
## Jog toggle and sprint share the left stick click: a tap toggles, a hold sprints.

const KEY: String = "key"
const MOUSE: String = "mouse"
const JOY: String = "joy"
const AXIS: String = "axis"

## action -> [events]; event = {t, code} or {t: axis, code, dir}
const DEFAULTS: Dictionary = {
	"move_forward": [{"t": KEY, "code": KEY_W}, {"t": AXIS, "code": JOY_AXIS_LEFT_Y, "dir": -1}],
	"move_back": [{"t": KEY, "code": KEY_S}, {"t": AXIS, "code": JOY_AXIS_LEFT_Y, "dir": 1}],
	"move_left": [{"t": KEY, "code": KEY_A}, {"t": AXIS, "code": JOY_AXIS_LEFT_X, "dir": -1}],
	"move_right": [{"t": KEY, "code": KEY_D}, {"t": AXIS, "code": JOY_AXIS_LEFT_X, "dir": 1}],
	"look_left": [{"t": AXIS, "code": JOY_AXIS_RIGHT_X, "dir": -1}],
	"look_right": [{"t": AXIS, "code": JOY_AXIS_RIGHT_X, "dir": 1}],
	"look_up": [{"t": AXIS, "code": JOY_AXIS_RIGHT_Y, "dir": -1}],
	"look_down": [{"t": AXIS, "code": JOY_AXIS_RIGHT_Y, "dir": 1}],
	"jog_toggle": [{"t": KEY, "code": KEY_CAPSLOCK}, {"t": JOY, "code": JOY_BUTTON_LEFT_STICK}],
	"sprint": [{"t": KEY, "code": KEY_SHIFT}, {"t": JOY, "code": JOY_BUTTON_LEFT_STICK}],
	"crouch_toggle": [{"t": JOY, "code": JOY_BUTTON_B}], ## keyboard crouch is Ctrl only (developer rule)
	"zoom": [{"t": KEY, "code": KEY_C}], ## no pad default: every button is taken; remappable
	"crouch_hold": [{"t": KEY, "code": KEY_CTRL}],
	"jump": [{"t": KEY, "code": KEY_SPACE}, {"t": JOY, "code": JOY_BUTTON_A}],
	"lean_left": [{"t": KEY, "code": KEY_Q}, {"t": JOY, "code": JOY_BUTTON_LEFT_SHOULDER}],
	"lean_right": [{"t": KEY, "code": KEY_E}, {"t": JOY, "code": JOY_BUTTON_RIGHT_SHOULDER}],
	"interact": [{"t": KEY, "code": KEY_F}, {"t": JOY, "code": JOY_BUTTON_X}],
	"primary": [{"t": MOUSE, "code": MOUSE_BUTTON_LEFT}, {"t": AXIS, "code": JOY_AXIS_TRIGGER_RIGHT, "dir": 1}],
	"secondary": [{"t": MOUSE, "code": MOUSE_BUTTON_RIGHT}, {"t": AXIS, "code": JOY_AXIS_TRIGGER_LEFT, "dir": 1}],
	"drop": [{"t": KEY, "code": KEY_G}, {"t": JOY, "code": JOY_BUTTON_DPAD_DOWN}],
	"inventory": [{"t": KEY, "code": KEY_TAB}, {"t": JOY, "code": JOY_BUTTON_BACK}],
	"phone": [{"t": KEY, "code": KEY_P}, {"t": JOY, "code": JOY_BUTTON_DPAD_UP}],
	"notebook": [{"t": KEY, "code": KEY_N}, {"t": JOY, "code": JOY_BUTTON_DPAD_RIGHT}],
	"map": [{"t": KEY, "code": KEY_M}, {"t": JOY, "code": JOY_BUTTON_DPAD_LEFT}],
	"watch": [{"t": KEY, "code": KEY_V}, {"t": JOY, "code": JOY_BUTTON_Y}],
	"quick_1": [{"t": KEY, "code": KEY_1}],
	"quick_2": [{"t": KEY, "code": KEY_2}],
	"quick_3": [{"t": KEY, "code": KEY_3}],
	"quick_4": [{"t": KEY, "code": KEY_4}],
	"flashlight": [{"t": KEY, "code": KEY_L}, {"t": JOY, "code": JOY_BUTTON_RIGHT_STICK}],
	"pause": [{"t": KEY, "code": KEY_ESCAPE}, {"t": JOY, "code": JOY_BUTTON_START}],
	"debug_noise": [{"t": KEY, "code": KEY_F3}],
}

## Hold actions that accessibility lets the player switch to toggles.
const HOLD_ACTIONS: Array[String] = ["sprint", "crouch_hold", "lean_left", "lean_right", "watch"]


static func to_event(d: Dictionary) -> InputEvent:
	match String(d.t):
		KEY:
			var k := InputEventKey.new()
			k.physical_keycode = int(d.code) as Key
			return k
		MOUSE:
			var m := InputEventMouseButton.new()
			m.button_index = int(d.code) as MouseButton
			return m
		JOY:
			var j := InputEventJoypadButton.new()
			j.button_index = int(d.code) as JoyButton
			return j
		AXIS:
			var a := InputEventJoypadMotion.new()
			a.axis = int(d.code) as JoyAxis
			a.axis_value = float(d.dir)
			return a
	return null


## Inverse of to_event, for saving remaps. Returns {} for events we don't bind.
static func from_event(e: InputEvent) -> Dictionary:
	if e is InputEventKey:
		var k: InputEventKey = e
		return {"t": KEY, "code": int(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)}
	if e is InputEventMouseButton:
		return {"t": MOUSE, "code": int((e as InputEventMouseButton).button_index)}
	if e is InputEventJoypadButton:
		return {"t": JOY, "code": int((e as InputEventJoypadButton).button_index)}
	if e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5:
		var a: InputEventJoypadMotion = e
		return {"t": AXIS, "code": int(a.axis), "dir": signf(a.axis_value)}
	return {}


static func is_pad(d: Dictionary) -> bool:
	return d.t == JOY or d.t == AXIS
