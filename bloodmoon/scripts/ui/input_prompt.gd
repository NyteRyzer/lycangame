class_name InputPrompt
extends RefCounted
## Names the key or button bound to an action, so prompts stay right after rebinding.

const PAD_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back",
}


static func label_for(action: StringName, on_pad: bool) -> String:
	for event in InputMap.action_get_events(action):
		if on_pad and event is InputEventJoypadButton:
			var button := (event as InputEventJoypadButton).button_index
			return PAD_NAMES.get(button, "Button %d" % button)
		if not on_pad and event is InputEventKey:
			var key := event as InputEventKey
			var code := key.keycode
			if code == KEY_NONE and DisplayServer.get_name() != "headless":  # tests have no keyboard layout
				code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			return OS.get_keycode_string(code if code != KEY_NONE else key.physical_keycode)
		if not on_pad and event is InputEventMouseButton:
			return "Mouse %d" % (event as InputEventMouseButton).button_index
	return "?"
