class_name LookRows
extends VBoxContainer
## The buttons for LookSettings, for any menu.


func _ready() -> void:
	_add(LookSettings.faster, func() -> String: return "Look speed: %d%%" % roundi(LookSettings.speed * 100.0))
	_add(LookSettings.turn_over, func() -> String: return "Look up and down: %s" % ("turned over" if LookSettings.inverted else "normal"))
	_add(LookSettings.switch_flashes, func() -> String: return "Lightning: %s" % ("flashes" if LookSettings.flashes else "only heard"))
	_add(LookSettings.switch_screen, func() -> String: return "Full screen: %s" % ("on" if LookSettings.fills_screen() else "off"))


func _add(does: Callable, says: Callable) -> void:
	var button := Button.new()
	button.custom_minimum_size.x = 400
	button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = says.call()
	button.pressed.connect(func() -> void:
		does.call()
		button.text = says.call())
	visibility_changed.connect(func() -> void: button.text = says.call())
	add_child(button)
