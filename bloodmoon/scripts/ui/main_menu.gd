class_name MainMenu
extends Control
## The first screen. A picture and some buttons, nothing heavy, so that it opens anywhere and
## graphics can be turned down before a map has to be drawn.

const FIRST_MAP := "res://scenes/locations/ashford_block.tscn"

@onready var _play: Button = %Play
@onready var _graphics: Button = %Graphics
@onready var _controls: Button = %Controls
@onready var _quit: Button = %Quit
@onready var _rows: Control = $Rows
@onready var _page: Control = %ControlsPage
@onready var _back: Button = %Back
@onready var _loading: Control = %Loading


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Graphics.recall()
	_graphics.text = Graphics.label()
	%Version.text = "Playtest %s" % ProjectSettings.get_setting("application/config/version")
	_play.pressed.connect(_start)
	_graphics.pressed.connect(_switch_graphics)
	_controls.pressed.connect(_show_controls)
	_back.pressed.connect(_hide_controls)
	_quit.pressed.connect(get_tree().quit)
	_play.grab_focus()
	GameLog.machine()
	GameLog.seen("Menu")


func _input(event: InputEvent) -> void:
	if _page.visible and event.is_action_pressed(&"ui_cancel"):
		_hide_controls()
		get_viewport().set_input_as_handled()


func _start() -> void:
	_play.disabled = true
	_loading.visible = true
	# Loading holds everything up, so let the word appear first.
	for i in 3:
		await get_tree().process_frame
	get_tree().change_scene_to_file(FIRST_MAP)


func _switch_graphics() -> void:
	Graphics.switch()
	_graphics.text = Graphics.label()


func _show_controls() -> void:
	var what: PackedStringArray = []
	var keys: PackedStringArray = []
	var pad: PackedStringArray = []
	for row in InputPrompt.controls(false, "Flashlight, listen or smell"):
		keys.append(row[0])
		what.append(row[1])
	for row in InputPrompt.controls(true, "Flashlight, listen or smell"):
		pad.append(row[0])
	%ControlsText.text = "\n".join(what)
	%Keys.text = "\n".join(keys)
	%Pad.text = "\n".join(pad)
	_page.visible = true
	_rows.visible = false
	_back.grab_focus()


func _hide_controls() -> void:
	_page.visible = false
	_rows.visible = true
	_controls.grab_focus()
