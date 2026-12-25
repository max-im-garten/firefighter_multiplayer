extends Node
## Keyboard, mouse and controller. The same three buttons as in "Drop Everything!": use (world), tool, adjust.

const KEYS: Dictionary = {
	fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT],
	jump = [KEY_SPACE], sprint = [KEY_SHIFT], crouch = [KEY_CTRL, KEY_C], use = [KEY_E], tool = [KEY_F], adjust = [KEY_R],
	drop = [KEY_Q], menu = [KEY_ESCAPE], tuning = [KEY_F3], shout = [KEY_G], view = [KEY_V],
}
const BUTTONS: Dictionary = {
	jump = JOY_BUTTON_A, use = JOY_BUTTON_Y, tool = JOY_BUTTON_X, adjust = JOY_BUTTON_B, sprint = JOY_BUTTON_LEFT_STICK,
	crouch = JOY_BUTTON_RIGHT_STICK, drop = JOY_BUTTON_LEFT_SHOULDER, shout = JOY_BUTTON_RIGHT_SHOULDER, menu = JOY_BUTTON_START, view = JOY_BUTTON_DPAD_UP,
}
const AXES: Dictionary = {
	fwd = [JOY_AXIS_LEFT_Y, -1.0], back = [JOY_AXIS_LEFT_Y, 1.0], left = [JOY_AXIS_LEFT_X, -1.0], right = [JOY_AXIS_LEFT_X, 1.0],
	tool = [JOY_AXIS_TRIGGER_RIGHT, 1.0], look_up = [JOY_AXIS_RIGHT_Y, -1.0], look_down = [JOY_AXIS_RIGHT_Y, 1.0],
	look_left = [JOY_AXIS_RIGHT_X, -1.0], look_right = [JOY_AXIS_RIGHT_X, 1.0],
}
const NAMES: Dictionary = {use = "E", tool = "Click", adjust = "Mouse wheel", jump = "Space", crouch = "Ctrl", sprint = "Shift", drop = "Q", menu = "Esc", tuning = "F3", shout = "G", view = "V", move = "WASD"}
const PAD: Dictionary = {use = "Y", tool = "RT", adjust = "B", jump = "A", crouch = "R3", sprint = "L3", drop = "LB", menu = "Menu", tuning = "F3", shout = "RB", view = "D-pad up", move = "Left stick"}

var pad: bool = false


func _enter_tree() -> void:
	for action: String in KEYS.keys() + ["look_up", "look_down", "look_left", "look_right", "wheel_up", "wheel_down"]:
		InputMap.add_action(action, 0.2)
	for action: String in KEYS:
		for k: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	for action: String in BUTTONS:
		var e := InputEventJoypadButton.new()
		e.button_index = BUTTONS[action]
		e.device = -1
		InputMap.action_add_event(action, e)
	for action: String in AXES:
		var e := InputEventJoypadMotion.new()
		e.axis = AXES[action][0]
		e.axis_value = AXES[action][1]
		e.device = -1
		InputMap.action_add_event(action, e)
	for pair: Array in [["tool", MOUSE_BUTTON_LEFT], ["wheel_up", MOUSE_BUTTON_WHEEL_UP], ["wheel_down", MOUSE_BUTTON_WHEEL_DOWN]]:
		var e := InputEventMouseButton.new()
		e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func label(action: String) -> String:
	return (PAD if pad else NAMES).get(action, "?")


## Replaces {use}, {tool} and so on in a text by the button in use
func fill(text: String) -> String:
	return text.format(PAD if pad else NAMES)
