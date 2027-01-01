class_name InputPrompt
extends RefCounted
## Names the key or button bound to an action, so prompts stay right after rebinding.

const PAD_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_RIGHT: "D-pad right", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_RIGHT_STICK: "Right stick click",
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back",
}


const MOUSE_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Left mouse", MOUSE_BUTTON_RIGHT: "Right mouse", MOUSE_BUTTON_MIDDLE: "Middle mouse",
}


## Macs use Ctrl for shortcuts of their own, so another key is named if there is one.
static var on_mac := OS.has_feature("macos")


static func label_for(action: StringName, on_pad: bool) -> String:
	var only := "?"
	for event in InputMap.action_get_events(action):
		if on_pad and event is InputEventJoypadButton:
			var button := (event as InputEventJoypadButton).button_index
			return PAD_NAMES.get(button, "Button %d" % button)
		if on_pad and event is InputEventJoypadMotion:
			match (event as InputEventJoypadMotion).axis:
				JOY_AXIS_TRIGGER_LEFT: return "LT"
				JOY_AXIS_TRIGGER_RIGHT: return "RT"
		if not on_pad and event is InputEventKey:
			var key := event as InputEventKey
			var code := key.keycode
			if code == KEY_NONE and DisplayServer.get_name() != "headless":  # tests have no keyboard layout
				code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			if code == KEY_NONE:
				code = key.physical_keycode
			if on_mac and code == KEY_CTRL:
				only = OS.get_keycode_string(code)
				continue
			return OS.get_keycode_string(code)
		if not on_pad and event is InputEventMouseButton:
			var button := (event as InputEventMouseButton).button_index
			return MOUSE_NAMES.get(button, "Mouse %d" % button)
	return only


## Every control as [button, what it does]. Leave `sense` empty to leave that row out.
static func controls(on_pad: bool, sense: String, beast := false) -> Array[PackedStringArray]:
	var keys := " ".join([&"move_forward", &"move_left", &"move_back", &"move_right"].map(label_for.bind(on_pad)))
	var rows: Array[PackedStringArray] = [
		["Left stick" if on_pad else keys, "Move"],
		["Right stick" if on_pad else "Mouse", "Look"],
	]
	var names: Dictionary[StringName, String] = {
		&"sprint": "Sprint", &"jump": "Jump or climb", &"dodge": "Slide. Handbrake when driving", &"interact": "Use",
		&"attack": "Attack", &"sense": sense + ". Radio when driving" if sense else "", &"form_wheel": "Change form",
		&"use_tool": "Strike all around" if beast else "Use tool", &"next_tool": "Grab" if beast else "Next tool",
		&"aim": "Guard" if beast else "Aim", &"journal": "Journal",
	}
	for action in names:
		if names[action] != "":
			rows.append(PackedStringArray([label_for(action, on_pad), names[action]]))
	return rows
