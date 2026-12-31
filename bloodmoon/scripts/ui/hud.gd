class_name Hud
extends CanvasLayer
## Everything drawn over the game: the prompt, spoken lines, documents, the form selector,
## the Instinct meter, hints and pause.
##
## Only one line or document is open at a time. Whoever opened it waits for `closed`.

signal closed

## Seconds the control hints stay up when a level starts.
@export var hint_time := 16.0

## Why a change of form did not happen.
const REFUSALS: Dictionary[StringName, String] = {
	&"tired": "Not enough Instinct",
	&"cramped": "Not enough room to change",
}
const NOTE_TIME := 2.2
const FADE_TIME := 0.7
## Mouse pixels to selector units.
const WHEEL_MOUSE := 0.6

var _lines: Array[SpokenLine] = []
var _line := 0
var _on_pad := false
var _hint_left := 0.0
var _watched: Interactable
var _player: Player
var _note_left := 0.0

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
@onready var _note: Label = %Note
@onready var _fade: ColorRect = %Fade
@onready var _wheel: FormWheel = %FormWheel
@onready var _meter: InstinctMeter = %Meter
@onready var _form_name: Label = %FormName
@onready var _status: Control = %Status
@onready var _hints: Label = %Hints
@onready var _pause: Control = %Pause
@onready var _pause_hints: Label = %PauseHints
@onready var _resume: Button = %Resume
@onready var _quit: Button = %Quit
@onready var _graphics: Button = %Graphics
@onready var _speed: Label = %Speed


static func of(node: Node) -> Hud:
	return node.get_tree().get_first_node_in_group(&"hud") as Hud


func _ready() -> void:
	_resume.pressed.connect(set_paused.bind(false))
	_quit.pressed.connect(get_tree().quit)
	_graphics.pressed.connect(_switch_graphics)
	get_viewport().size_changed.connect(_refresh_graphics)
	_refresh_graphics()
	_hint_left = hint_time
	_refresh_labels()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not is_paused():
		set_paused(true)


func _process(delta: float) -> void:
	if is_paused():
		_speed.text = "%d frames a second" % Engine.get_frames_per_second()
	else:
		_hint_left = maxf(_hint_left - delta, 0.0)
	_note_left = maxf(_note_left - delta, 0.0)
	_note.modulate.a = clampf(_note_left * 3.0, 0.0, 1.0)
	_fade_status(delta)
	_hints.modulate.a = 0.0 if is_open() or is_paused() else clampf(_hint_left, 0.0, 1.0)


# -------------------------------------------------------------------- fade

## Goes to black. Await it.
func fade_out() -> void:
	await _fade_to(1.0)


## Comes back from black.
func fade_in() -> void:
	_fade.color.a = 1.0
	await _fade_to(0.0)


func _fade_to(dark: float) -> void:
	_fade.visible = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)  # or a paused game would change maps
	tween.tween_property(_fade, "color:a", dark, FADE_TIME)
	await tween.finished
	_fade.visible = dark > 0.0


# -------------------------------------------------------------------- form

## Called by the player when it appears, so the HUD can show its form and Instinct.
func follow(player: Player) -> void:
	_player = player
	player.refused.connect(func(reason: StringName) -> void: say(REFUSALS[reason]))
	player.instinct.changed.connect(_refresh_status)
	player.form_changed.connect(func(_form: FormConfig) -> void: _refresh_labels())
	_status.modulate.a = 0.0
	_refresh_labels()


## A short message that fades by itself.
func say(words: String) -> void:
	_note.text = words
	_note_left = NOTE_TIME


func note_text() -> String:
	return _note.text if _note_left > 0.0 else ""


func wheel() -> FormWheel:
	return _wheel


func _refresh_status() -> void:
	_meter.share = _player.instinct.amount / Instinct.FULL
	_meter.low = _player.instinct.is_low() and not _player.is_human()
	_form_name.text = _player.form.display_name


## The meter shows while it matters: changed, or not yet recovered.
func _fade_status(delta: float) -> void:
	var needed := is_instance_valid(_player) and not is_open() and not is_paused() and (
			not _player.is_human() or _player.instinct.amount < Instinct.FULL or _wheel.is_open())
	_status.modulate.a = move_toward(_status.modulate.a, 1.0 if needed else 0.0, delta * 3.0)


func _open_wheel() -> void:
	if is_instance_valid(_player):
		var labels: Array[String] = []
		for action in PlayerInput.FORM_ACTIONS:
			labels.append(InputPrompt.label_for(action, _on_pad))
		_wheel.open(_player, labels)


func _close_wheel() -> void:
	var index := _wheel.close()
	if index >= 0 and _player.forms[index] != _player.form:
		_player.want_form(_player.forms[index])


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
	if not _prompt.visible:
		return ""
	return "[%s] %s" % [_prompt_key.text, _prompt_text.text] if _prompt_key.visible else _prompt_text.text


func _refresh_prompt() -> void:
	_prompt.visible = is_instance_valid(_watched) and not is_open() and not is_paused()
	if is_instance_valid(_watched):
		var refusal := _watched.refusal(_player.form) if is_instance_valid(_player) else ""
		_prompt_key.visible = refusal == ""
		_prompt.modulate.a = 1.0 if refusal == "" else 0.6
		if refusal != "":
			_prompt_text.text = "%s: %s" % [_watched.prompt, refusal]
			return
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
	if _wheel.is_open():
		var motion := event as InputEventMouseMotion
		if motion:
			_wheel.point(motion.screen_relative * WHEEL_MOUSE)
		if event.is_action_released(&"form_wheel"):
			_close_wheel()
		elif event.is_action_pressed(&"pause"):
			_wheel.close()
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
	elif event.is_action_pressed(&"form_wheel"):
		_open_wheel()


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
		"%s   Attack" % name_of.call(&"attack"),
		"%s   Change form" % name_of.call(&"form_wheel"),
	]
	if is_instance_valid(_player):
		if _player.sense() and _player.sense().label != "":
			rows.insert(rows.size() - 1, "%s   %s" % [name_of.call(&"sense"), _player.sense().label])
		_refresh_status()
	_hints.text = "\n".join(rows)
	_pause_hints.text = _hints.text
	_more.text = "[%s]" % name_of.call(&"interact")
	_put_back.text = "[%s]  Put it back" % name_of.call(&"interact")
	_refresh_prompt()


# ------------------------------------------------------------------- pause

func is_paused() -> bool:
	return _pause.visible


func _switch_graphics() -> void:
	Graphics.low = not Graphics.low
	_refresh_graphics()


func _refresh_graphics() -> void:
	Graphics.apply(get_viewport())
	_graphics.text = "Graphics: low" if Graphics.low else "Graphics: high"


func set_paused(paused: bool) -> void:
	_wheel.close()
	_pause.visible = paused
	get_tree().paused = paused
	_refresh_prompt()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		_resume.grab_focus()
