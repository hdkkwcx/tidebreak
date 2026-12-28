extends Node
## Registers every input action for keyboard, mouse and gamepad.

const KEYS := {
	"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
	"sprint": [KEY_SHIFT], "jump": [KEY_SPACE], "crouch": [KEY_C], "interact": [KEY_E],
	"enter_vehicle": [KEY_F], "handbrake": [KEY_SPACE], "rocket": [KEY_SHIFT], "reload": [KEY_R], "cover": [KEY_Q],
	"fly_rise": [KEY_SPACE], "fly_sink": [KEY_C], "fly_left": [KEY_Q], "fly_right": [KEY_E], "searchlight": [KEY_L],
	"phone": [KEY_T], "map": [KEY_M], "pause": [KEY_ESCAPE], "radio_next": [KEY_X],
	"map_next": [KEY_TAB], "map_closer": [KEY_EQUAL, KEY_KP_ADD], "map_wider": [KEY_MINUS, KEY_KP_SUBTRACT],
	"photo_left": [KEY_Q], "photo_right": [KEY_E], "photo_rise": [KEY_SPACE], "photo_sink": [KEY_C], "photo_take": [KEY_ENTER, KEY_KP_ENTER],
}
const MOUSE := {
	"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT,
	"craft_gun": MOUSE_BUTTON_LEFT, "craft_rocket": MOUSE_BUTTON_RIGHT,
	"weapon_next": MOUSE_BUTTON_WHEEL_DOWN, "weapon_previous": MOUSE_BUTTON_WHEEL_UP,
}
const PAD_BUTTONS := {
	"sprint": JOY_BUTTON_LEFT_STICK, "jump": JOY_BUTTON_A, "crouch": JOY_BUTTON_B,
	"interact": JOY_BUTTON_X, "enter_vehicle": JOY_BUTTON_Y, "handbrake": JOY_BUTTON_RIGHT_SHOULDER, "rocket": JOY_BUTTON_A,
	"reload": JOY_BUTTON_X, "cover": JOY_BUTTON_RIGHT_SHOULDER, "phone": JOY_BUTTON_DPAD_UP,
	"map": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START, "radio_next": JOY_BUTTON_DPAD_RIGHT,
	"fly_left": JOY_BUTTON_LEFT_SHOULDER, "fly_right": JOY_BUTTON_RIGHT_SHOULDER, "searchlight": JOY_BUTTON_B,
	"craft_gun": JOY_BUTTON_X, "craft_rocket": JOY_BUTTON_A,  # the triggers climb and sink
	"weapon_next": JOY_BUTTON_DPAD_DOWN, "weapon_previous": JOY_BUTTON_DPAD_LEFT,
	"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B,  # the engine binds these to keys only
	"map_next": JOY_BUTTON_X, "photo_left": JOY_BUTTON_LEFT_SHOULDER, "photo_right": JOY_BUTTON_RIGHT_SHOULDER,
	"photo_rise": JOY_BUTTON_DPAD_UP, "photo_sink": JOY_BUTTON_DPAD_DOWN, "photo_take": JOY_BUTTON_A,
}
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"accelerate": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"fly_rise": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "fly_sink": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "aim": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"map_closer": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "map_wider": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
const DRIVE_KEYS := {"accelerate": [KEY_W], "brake": [KEY_S]}


func _enter_tree() -> void:
	for table: Dictionary in [KEYS, DRIVE_KEYS]:
		for action: String in table:
			for key: Key in table[action]:
				var event := InputEventKey.new()
				event.physical_keycode = key
				_bind(action, event)
	for action: String in MOUSE:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE[action]
		_bind(action, event)
	for action: String in PAD_BUTTONS:
		var event := InputEventJoypadButton.new()
		event.button_index = PAD_BUTTONS[action]
		_bind(action, event)
	for action: String in PAD_AXES:
		var event := InputEventJoypadMotion.new()
		event.axis = PAD_AXES[action][0]
		event.axis_value = PAD_AXES[action][1]
		_bind(action, event)


func _bind(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.15)
	InputMap.action_add_event(action, event)
