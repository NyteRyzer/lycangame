class_name Hud
extends CanvasLayer
## Everything drawn over the game: the prompt, spoken lines, documents, the form selector,
## the Instinct meter, hints and pause.
##
## Only one line or document is open at a time. Whoever opened it waits for `closed`.

signal closed

## Seconds the control hints stay up when a game starts.
@export var hint_time := 16.0

## Why a change of form did not happen.
const REFUSALS: Dictionary[StringName, String] = {
	&"lost": "The beast won't let go",
	&"cured": "Nothing answers",
	&"suppressed": "The suppressant holds it down",
	&"tired": "Not enough Instinct",
	&"cramped": "Not enough room to change",
	&"strong": "Too strong to hold. Wear it down first",
	&"nothing": "Nothing there to take hold of",
}
const NOTE_TIME := 2.2
const FADE_TIME := 0.7
## Seconds lying there before the screen goes dark.
const FALL_TIME := 1.5
## A fight stays named this long after the last blow.
const FOE_TIME := 4.0
const MENU := "res://scenes/ui/main_menu.tscn"
const ENDING := "res://scenes/ui/ending.tscn"
## Mouse pixels to selector units.
const WHEEL_MOUSE := 0.6

var _lines: Array[SpokenLine] = []
var _line := 0
var _on_pad := false
## Counts on from map to map, so the list is only there once a sitting.
static var _hint_left := INF
var _watched: Interactable
var _player: Player
var _note_left := 0.0
var _foe: Enemy
var _hurt := 0.0
var _health_for := 0.0
var _interrupted := false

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
@onready var _menu: Button = %Menu
@onready var _volumes: Dictionary[StringName, Button] = {&"World": %SoundVolume, &"Music": %MusicVolume}
@onready var _speed: Label = %Speed
@onready var _health: ThinBar = %Health
@onready var _foe_box: Control = %Foe
@onready var _foe_name: Label = %FoeName
@onready var _foe_health: ThinBar = %FoeHealth
@onready var _hurt_edge: ColorRect = %HurtEdge
@onready var _choices: ChoiceList = %Choices
@onready var _news: NewsFeed = %News
@onready var _sight: Viewfinder = %Sight
@onready var _flash: ColorRect = %Flash
@onready var _tool: Label = %Tool
@onready var _goal: Label = %Goal
@onready var _control: ThinBar = %Control
@onready var journal: Journal = %Journal


static func of(node: Node) -> Hud:
	return node.get_tree().get_first_node_in_group(&"hud") as Hud


func _ready() -> void:
	_resume.pressed.connect(set_paused.bind(false))
	_quit.pressed.connect(_leave_the_game)
	_graphics.pressed.connect(_switch_graphics)
	_menu.pressed.connect(_leave_for_menu)
	for bus: StringName in _volumes:
		_volumes[bus].pressed.connect(_turn_volume.bind(bus))
		_volumes[bus].text = Volume.label(bus)
	Sounds.on_buttons(_pause)
	get_viewport().size_changed.connect(_refresh_graphics)
	_refresh_graphics()
	_hint_left = minf(_hint_left, hint_time)
	Chronicle.news.changed.connect(_refresh_goal)
	Chronicle.news.told.connect(_on_told)
	_refresh_goal()
	_refresh_labels()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if get_parent() is Node3D:
		GameLog.seen(get_parent().name)


## Lists the controls again in the next map.
static func list_controls() -> void:
	_hint_left = INF


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not is_paused():
		set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_keep()


func _process(delta: float) -> void:
	if is_paused():
		_speed.text = "%d frames a second" % Engine.get_frames_per_second()
	else:
		_hint_left = maxf(_hint_left - delta, 0.0)
	_note_left = maxf(_note_left - delta, 0.0)
	_note.modulate.a = clampf(_note_left * 3.0, 0.0, 1.0)
	_fade_status(delta)
	_show_fight(delta)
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


## The story is over.
func _on_told(what: StringName) -> void:
	if what != &"ending":
		return
	while is_inside_tree() and is_open():
		await get_tree().process_frame
	await fade_out()
	get_tree().change_scene_to_file(ENDING)


# -------------------------------------------------------------------- form

## Called by the player when it appears, so the HUD can show its form and Instinct.
func follow(player: Player) -> void:
	_player = player
	player.refused.connect(func(reason: StringName) -> void: say(REFUSALS[reason]))
	player.instinct.changed.connect(_refresh_status)
	player.form_changed.connect(func(_form: FormConfig) -> void: _refresh_labels())
	_status.modulate.a = 0.0
	_health.start_at(player.health.share())
	player.health.struck.connect(func(blow: Blow, _staggered: bool) -> void: _hurt = minf(_hurt + 0.3 + blow.power * 0.1, 1.0))
	player.fell.connect(_start_again)
	player.toolbelt.changed.connect(_refresh_tool)
	_refresh_tool()
	_refresh_labels()


## The hunter is beaten: hold on them a moment, then begin the map again.
func _start_again() -> void:
	_hurt = 1.0
	await get_tree().create_timer(FALL_TIME, false).timeout
	await fade_out()
	Travel.again(_player)


# ------------------------------------------------------------------- fight

func health_shown() -> float:
	return _health.modulate.a


func health_share() -> float:
	return _health.share


## Who is being fought, or nothing.
func foe_name() -> String:
	return _foe_name.text if _foe_box.modulate.a > 0.05 else ""


## Nothing over the view.
func is_clear() -> bool:
	return not _fade.visible and not is_open() and not is_paused() and not journal.visible


func _show_fight(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var share := _player.health.share()
	if share != _health.share:
		_health.share = share
	_health_for = 2.5 if share < 1.0 else _health_for - delta
	var quiet := is_open() or is_paused()
	_health.modulate.a = move_toward(_health.modulate.a, 1.0 if _health_for > 0.0 and share < 1.0 and not quiet else 0.0, delta * 3.0)
	_hurt = maxf(_hurt - delta * 1.6, 0.0) if not _player.health.is_spent() else 1.0
	var worry := clampf(1.0 - share / 0.45, 0.0, 1.0) * (0.5 + 0.1 * sin(Time.get_ticks_msec() * 0.006))
	var edge := maxf(_hurt, worry)
	_hurt_edge.visible = edge > 0.01
	(_hurt_edge.material as ShaderMaterial).set_shader_parameter(&"strength", edge)
	_name_foe(delta, quiet)


## Closes the edges in for an instant.
func pulse(strength: float) -> void:
	_hurt = maxf(_hurt, strength)


## The nearest of those fighting, or the one last struck.
func _name_foe(delta: float, quiet: bool) -> void:
	var best: Enemy = null
	var nearest := 30.0
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		var away := enemy.global_position.distance_to(_player.global_position)
		var fighting := enemy.is_hunting() or enemy.struck_ago < (1.2 if enemy.is_down() else FOE_TIME)
		if fighting and away < nearest:
			nearest = away
			best = enemy
	if best:
		if best != _foe:
			_foe = best
			_foe_name.text = best.creature.display_name
			_foe_health.start_at(best.health.share())
		elif best.health.share() != _foe_health.share:
			_foe_health.share = best.health.share()
	elif _foe_box.modulate.a <= 0.0:
		_foe = null
	_foe_box.modulate.a = move_toward(_foe_box.modulate.a, 1.0 if best and not quiet else 0.0, delta * 3.0)


## A short message that fades by itself.
func say(words: String, stays := NOTE_TIME) -> void:
	_note.text = words
	_note_left = stays


func note_text() -> String:
	return _note.text if _note_left > 0.0 else ""


func news() -> NewsFeed:
	return _news


## The camera's flash.
func flash() -> void:
	_flash.visible = true
	_flash.modulate.a = 0.85
	var tween := create_tween()
	tween.tween_property(_flash, "modulate:a", 0.0, 0.45)
	tween.tween_callback(_flash.hide)


func show_sight(shown: bool, camera := false, unsteady := 0.0) -> void:
	_sight.visible = shown
	_sight.camera = camera
	_sight.spread = unsteady * 26.0


func goal_text() -> String:
	return _goal.text


## The next thing to do in the case being followed.
func _refresh_goal() -> void:
	var words := ""
	for case in CaseFile.all():
		if case.stage() in [CaseFile.OPEN, CaseFile.HUNT] and case.next_goal():
			words = case.next_goal().text
			break
	_goal.text = words


func _refresh_tool() -> void:
	if not is_instance_valid(_player):
		return
	var tool := _player.toolbelt.current()
	var many := _player.toolbelt.left()
	_tool.text = "" if tool == &"" else Goods.title(tool) + ("" if many < 0 else "   %d" % many)


func wheel() -> FormWheel:
	return _wheel


func _refresh_status() -> void:
	_meter.share = _player.instinct.amount / Instinct.FULL
	_meter.low = _player.instinct.is_low() and not _player.is_human()
	_form_name.text = _player.form.display_name
	_refresh_tool()


## The meter shows while it matters: changed, or not yet recovered.
func _fade_status(delta: float) -> void:
	var needed := is_instance_valid(_player) and not is_open() and not is_paused() and (
			not _player.is_human() or _player.instinct.amount < Instinct.FULL or _wheel.is_open())
	_status.modulate.a = move_toward(_status.modulate.a, 1.0 if needed else 0.0, delta * 3.0)
	var quiet := is_open() or is_paused()
	_tool.modulate.a = move_toward(_tool.modulate.a, 0.0 if quiet or not is_instance_valid(_player) or not _player.is_human() else 0.8, delta * 3.0)
	_goal.modulate.a = move_toward(_goal.modulate.a, 0.0 if quiet else 0.6, delta * 3.0)
	_news.modulate.a = 0.0 if is_paused() or journal.visible else 1.0
	if is_instance_valid(_player):
		_control.share = Chronicle.control / 100.0
		var worn := Chronicle.control < 99.0 and not quiet
		_control.modulate.a = move_toward(_control.modulate.a, 1.0 if worn else 0.0, delta * 3.0)
		if Chronicle.control < Affliction.LOW and not quiet:
			pulse(0.35 * (1.0 - Chronicle.control / Affliction.LOW) * maxf(sin(Time.get_ticks_msec() * 0.009), 0.0))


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


func watching() -> Interactable:
	return _watched if is_instance_valid(_watched) else null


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
	return _talk.visible or _document.visible or journal.visible


## Offers things to say and waits for one. -1 if something else got in the way.
func ask(words: Array[String]) -> int:
	_talk.visible = true
	_text.visible = false
	_speaker.visible = false
	_more.visible = false
	_choices.offer(words)
	_refresh_prompt()
	var picked: int = await _choices.chosen
	_choices.clear()
	_talk.visible = false
	_refresh_prompt()
	return picked


func choices() -> ChoiceList:
	return _choices


## Shuts whatever is open because something more urgent is happening.
func interrupt() -> void:
	_interrupted = true
	if journal.visible:
		journal.shut()
	elif _choices.visible:
		_choices.chosen.emit(-1)
	elif _talk.visible or _document.visible:
		close()


## Whether that happened since the last time this was asked.
func take_interruption() -> bool:
	var was := _interrupted
	_interrupted = false
	return was


func show_lines(lines: Array[SpokenLine]) -> void:
	_lines = lines
	_line = 0
	_talk.visible = true
	_text.visible = true
	_more.visible = true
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
	Sounds.here(get_tree(), &"tick", -9.0, 0.8)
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
	if journal.visible:
		if event.is_action_pressed(&"journal") or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
			journal.shut()
			get_viewport().set_input_as_handled()
		return
	if _choices.visible:
		if _choices.handle(event):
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
	elif event.is_action_pressed(&"journal") and is_instance_valid(_player) and is_clear():
		journal.open(_player)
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
	var sense := ""
	if is_instance_valid(_player):
		if _player.sense():
			sense = _player.sense().label
		_refresh_status()
	var rows: Array[String] = []
	for row in InputPrompt.controls(_on_pad, sense, is_instance_valid(_player) and not _player.is_human()):
		rows.append("%s   %s" % [row[0], row[1]])
	_hints.text = "\n".join(rows)
	_pause_hints.text = _hints.text
	_more.text = "[%s]" % name_of.call(&"interact")
	_put_back.text = "[%s]  Put it back" % name_of.call(&"interact")
	_refresh_prompt()


# ------------------------------------------------------------------- pause

func is_paused() -> bool:
	return _pause.visible


## Nobody expects to lose anything by stopping. In a fight or in the middle of a talk it is the
## last save that counts.
func _keep() -> void:
	if is_instance_valid(_player) and (_player.is_free() or _player.state_name() == &"drive"):
		Travel.keep(_player)


func _leave_the_game() -> void:
	_keep()
	get_tree().quit()


func _leave_for_menu() -> void:
	_keep()
	set_paused(false)
	get_tree().change_scene_to_file(MENU)


func _switch_graphics() -> void:
	Graphics.switch()
	_refresh_graphics()


func _turn_volume(bus: StringName) -> void:
	Volume.turn(bus)
	_volumes[bus].text = Volume.label(bus)


func _refresh_graphics() -> void:
	Graphics.apply(get_viewport())
	_graphics.text = Graphics.label()


func set_paused(paused: bool) -> void:
	_wheel.close()
	_pause.visible = paused
	get_tree().paused = paused
	_refresh_prompt()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		_resume.grab_focus()
