class_name Hud
extends CanvasLayer
## Everything drawn over the game: the prompt, spoken lines, documents, hints and pause.
##
## Only one line or document is open at a time. Whoever opened it waits for `closed`.

signal closed

## Seconds the control hints stay up when a level starts.
@export var hint_time := 16.0

var _lines: Array[SpokenLine] = []
var _line := 0
var _on_pad := false
var _hint_left := 0.0
var _watched: Interactable

@onready var _prompt: Control = %Prompt
@onready var _prompt_key: Label = %PromptKey
@onready var _prompt_text: Label = %PromptText
@onready var _talk: Control = %Talk
@onready var _speaker: Label = %Speaker
@onready var _text: Label = %Text
@onready var _more: Label = %More
@onready var _document: Control = %Document
@onready var _page: TextureRect = %Page
@onready var _put_back: Label = %PutBack
@onready var _hints: Label = %Hints
@onready var _pause: Control = %Pause
@onready var _pause_hints: Label = %PauseHints
@onready var _resume: Button = %Resume
@onready var _quit: Button = %Quit


static func of(node: Node) -> Hud:
	return node.get_tree().get_first_node_in_group(&"hud") as Hud


func _ready() -> void:
	_resume.pressed.connect(set_paused.bind(false))
	_quit.pressed.connect(get_tree().quit)
	_hint_left = hint_time
	_refresh_labels()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not is_paused():
		set_paused(true)


func _process(delta: float) -> void:
	if not is_paused():
		_hint_left = maxf(_hint_left - delta, 0.0)
	_hints.modulate.a = 0.0 if is_open() or is_paused() else clampf(_hint_left, 0.0, 1.0)


# ------------------------------------------------------------------ prompt

## Called by the player's interactor whenever its target changes.
func watch(target: Interactable) -> void:
	if is_instance_valid(_watched) and _watched.prompt_changed.is_connected(_refresh_prompt):
		_watched.prompt_changed.disconnect(_refresh_prompt)
	_watched = target
	if _watched:
		_watched.prompt_changed.connect(_refresh_prompt)
	_refresh_prompt()


## The visible prompt as plain text, or nothing if hidden.
func prompt_text() -> String:
	return "[%s] %s" % [_prompt_key.text, _prompt_text.text] if _prompt.visible else ""


func _refresh_prompt() -> void:
	_prompt.visible = is_instance_valid(_watched) and not is_open() and not is_paused()
	if is_instance_valid(_watched):
		_prompt_key.text = InputPrompt.label_for(&"interact", _on_pad)
		_prompt_text.text = _watched.prompt


# ------------------------------------------------------- lines and documents

func is_open() -> bool:
	return _talk.visible or _document.visible


func show_lines(lines: Array[SpokenLine]) -> void:
	_lines = lines
	_line = 0
	_talk.visible = true
	_show_line()
	_refresh_prompt()


func line_text() -> String:
	return _text.text if _talk.visible else ""


func show_document(page: Texture2D) -> void:
	_page.texture = page
	_document.visible = true
	_refresh_prompt()


func close() -> void:
	_talk.visible = false
	_document.visible = false
	_refresh_prompt()
	closed.emit()


func _show_line() -> void:
	var line := _lines[_line]
	_speaker.text = line.speaker
	_speaker.visible = line.speaker != ""
	_text.text = line.text


func _advance() -> void:
	_line += 1
	if _talk.visible and _line < _lines.size():
		_show_line()
	else:
		close()


# ------------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	_note_device(event)
	if is_paused():
		if event.is_action_pressed(&"pause"):
			set_paused(false)
			get_viewport().set_input_as_handled()
		return
	if is_open():
		if event.is_action_pressed(&"pause") or (_document.visible and event.is_action_pressed(&"dodge")):
			close()
		elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
			_advance()
		return
	if event.is_action_pressed(&"pause"):
		set_paused(true)
		get_viewport().set_input_as_handled()


## Prompts name the keys of whatever was touched last.
func _note_device(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	var pad := event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.4)
	var desk := event is InputEventKey or event is InputEventMouse
	if (pad and not _on_pad) or (desk and _on_pad):
		_on_pad = pad
		_refresh_labels()


func _refresh_labels() -> void:
	var name_of := func(action: StringName) -> String: return InputPrompt.label_for(action, _on_pad)
	var move := "Left stick" if _on_pad else "%s %s %s %s" % [name_of.call(&"move_forward"),
			name_of.call(&"move_left"), name_of.call(&"move_back"), name_of.call(&"move_right")]
	var rows: Array[String] = [
		"%s   Move" % move,
		"%s   Look" % ("Right stick" if _on_pad else "Mouse"),
		"%s   Sprint" % name_of.call(&"sprint"),
		"%s   Jump or climb" % name_of.call(&"jump"),
		"%s   Slide" % name_of.call(&"dodge"),
		"%s   Use" % name_of.call(&"interact"),
	]
	_hints.text = "\n".join(rows)
	_pause_hints.text = _hints.text
	_more.text = "[%s]" % name_of.call(&"interact")
	_put_back.text = "[%s]  Put it back" % name_of.call(&"interact")
	_refresh_prompt()


# ------------------------------------------------------------------- pause

func is_paused() -> bool:
	return _pause.visible


func set_paused(paused: bool) -> void:
	_pause.visible = paused
	get_tree().paused = paused
	_refresh_prompt()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		_resume.grab_focus()
