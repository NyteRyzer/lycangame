class_name MainMenu
extends Control
## The first screen. A picture and some buttons, nothing heavy, so that it opens anywhere and
## graphics can be turned down before a map has to be drawn.

const FIRST_MAP := "res://scenes/locations/ashford_block.tscn"

@onready var _carry_on: Button = %CarryOn
@onready var _play: Button = %Play
@onready var _graphics: Button = %Graphics
@onready var _settings: Button = %Settings
@onready var _settings_page: Control = %SettingsPage
@onready var _controls: Button = %Controls
@onready var _volumes: Dictionary[StringName, Button] = {&"World": %SoundVolume, &"Music": %MusicVolume}
@onready var _quit: Button = %Quit
@onready var _rows: Control = $Rows
@onready var _page: Control = %ControlsPage
@onready var _back: Button = %Back

## Asked once already whether to start over.
var _sure := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Graphics.recall()
	Volume.recall()
	LookSettings.recall()
	Score.want(get_tree(), &"music_menu", -7.0, 3.0)
	Sounds.on_buttons(self)
	for bus: StringName in _volumes:
		_volumes[bus].pressed.connect(_turn_volume.bind(bus))
		_volumes[bus].text = Volume.label(bus)
	_graphics.text = Graphics.label()
	%Version.text = "Playtest %s" % ProjectSettings.get_setting("application/config/version")
	_play.pressed.connect(_start)
	_carry_on.pressed.connect(_continue)
	_carry_on.visible = SaveFile.exists()
	_graphics.pressed.connect(_switch_graphics)
	_settings.pressed.connect(_show_settings)
	(%SettingsBack as Button).pressed.connect(_leave_page)
	_controls.pressed.connect(_show_controls)
	_back.pressed.connect(_leave_page)
	_quit.pressed.connect(get_tree().quit)
	(_carry_on if _carry_on.visible else _play).grab_focus()
	GameLog.machine()
	GameLog.seen("Menu")


func _input(event: InputEvent) -> void:
	if not _rows.visible and event.is_action_pressed(&"ui_cancel"):
		_leave_page()
		get_viewport().set_input_as_handled()


func _start() -> void:
	if _carry_on.visible and not _sure:
		_sure = true
		_play.text = "New game: lose the old one?"
		return
	_play.disabled = true
	_carry_on.disabled = true
	Travel.begin(get_tree(), FIRST_MAP)


func _continue() -> void:
	if Travel.carry_on(get_tree()):
		_play.disabled = true
		_carry_on.disabled = true
	else:
		_carry_on.text = "That save can't be read"
		_carry_on.disabled = true
		_play.grab_focus()


func _switch_graphics() -> void:
	Graphics.switch()
	_graphics.text = Graphics.label()


func _turn_volume(bus: StringName) -> void:
	Volume.turn(bus)
	_volumes[bus].text = Volume.label(bus)


func _show_settings() -> void:
	_settings_page.visible = true
	_rows.visible = false
	_graphics.grab_focus()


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


## Back to the buttons, on the one that led here.
func _leave_page() -> void:
	var left := _controls if _page.visible else _settings
	_page.visible = false
	_settings_page.visible = false
	_rows.visible = true
	left.grab_focus()
