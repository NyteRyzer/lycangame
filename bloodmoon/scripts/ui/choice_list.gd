class_name ChoiceList
extends VBoxContainer
## Things to say, one below the other. Move with the arrows, the movement keys or a stick,
## or point with a number.

signal chosen(index: int)

var picked := 0
var _rows: Array[Label] = []


func offer(words: Array[String]) -> void:
	clear()
	for i in words.size():
		var row := Label.new()
		row.text = words[i]
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override(&"font_size", 28)
		add_child(row)
		_rows.append(row)
	visible = true
	_pick(0)


func clear() -> void:
	for row in _rows:
		remove_child(row)
		row.queue_free()
	_rows.clear()
	visible = false


func words() -> Array[String]:
	var out: Array[String] = []
	for row in _rows:
		out.append(row.text.trim_prefix("›  ").strip_edges())
	return out


## True if the event was about choosing.
func handle(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key and key.pressed and key.physical_keycode >= KEY_1 and key.physical_keycode < KEY_1 + _rows.size():
		_pick(key.physical_keycode - KEY_1)
		chosen.emit(picked)
	elif event.is_action_pressed(&"move_forward") or event.is_action_pressed(&"ui_up"):
		_pick(picked - 1)
	elif event.is_action_pressed(&"move_back") or event.is_action_pressed(&"ui_down"):
		_pick(picked + 1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept"):
		chosen.emit(picked)
	else:
		return false
	return true


func _pick(index: int) -> void:
	picked = posmod(index, _rows.size())
	Sounds.here(get_tree(), &"tick", -4.0)
	for i in _rows.size():
		var on := i == picked
		var bare := _rows[i].text.trim_prefix("›  ").strip_edges()
		_rows[i].text = ("›  " if on else "    ") + bare
		_rows[i].modulate.a = 1.0 if on else 0.55
