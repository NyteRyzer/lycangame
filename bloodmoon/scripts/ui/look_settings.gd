class_name LookSettings
extends RefCounted
## How the view turns, whether lightning flashes, and whether the game fills the screen. Kept in the same file as the
## graphics.

const STEPS: Array[float] = [1.0, 1.25, 1.5, 2.0, 0.5, 0.75]

static var speed := 1.0
static var inverted := false
## Lightning lights up the sky. Off, it is only heard.
static var flashes := true


static func recall() -> void:
	var settings := ConfigFile.new()
	settings.load(Graphics.file)  # nothing saved yet is fine
	speed = settings.get_value("look", "speed", 1.0)
	inverted = settings.get_value("look", "inverted", false)
	flashes = settings.get_value("look", "flashes", true)
	if settings.has_section_key("look", "full_screen"):
		_fill(settings.get_value("look", "full_screen"))


## One step faster, and from the fastest to the slowest.
static func faster() -> void:
	speed = STEPS[(STEPS.find(speed) + 1) % STEPS.size()]
	_keep("speed", speed)


static func turn_over() -> void:
	inverted = not inverted
	_keep("inverted", inverted)


static func switch_flashes() -> void:
	flashes = not flashes
	_keep("flashes", flashes)


static func fills_screen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func switch_screen() -> void:
	_fill(not fills_screen())
	_keep("full_screen", fills_screen())


static func _fill(whole: bool) -> void:
	if whole != fills_screen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if whole else DisplayServer.WINDOW_MODE_WINDOWED)


static func _keep(what: String, value: Variant) -> void:
	var settings := ConfigFile.new()
	settings.load(Graphics.file)
	settings.set_value("look", what, value)
	settings.save(Graphics.file)
