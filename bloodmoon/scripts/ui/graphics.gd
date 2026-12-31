class_name Graphics
extends RefCounted
## How much the picture costs to draw. High is how the game is meant to look.

## The world is drawn at most this many lines high, then scaled up to fill the screen.
const LINES_HIGH := 1080.0
const LINES_LOW := 720.0
## What low graphics goes without, dearest first.
const DEAR: Array[StringName] = [&"volumetric_fog_enabled", &"ssao_enabled"]

static var low := false
## Whether this computer can draw volumetric fog at all.
static var thick_fog := can_draw_thick_fog(RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name())
## Where the choice is kept between games.
static var file := "user://settings.cfg"


## On a Mac with macOS 14 or later Godot 4.5 expects every chip to do what only those from
## Apple's sixth generation can, and crashes on the first frame of fog on the others. The
## generation is in the name: "Apple M1 (Apple7)".
static func can_draw_thick_fog(driver: String, chip: String) -> bool:
	if driver != "metal" or not "(Apple" in chip:
		return true
	return chip.get_slice("(Apple", chip.get_slice_count("(Apple") - 1).to_int() >= 6


static func scale_for(screen_lines: float) -> float:
	return clampf((LINES_LOW if low else LINES_HIGH) / screen_lines, 0.4, 1.0)


## Changes between high and low, and remembers it.
static func switch() -> void:
	low = not low
	var settings := ConfigFile.new()
	settings.load(file)  # there may be more in it than this
	settings.set_value("graphics", "low", low)
	settings.save(file)


static func recall() -> void:
	var settings := ConfigFile.new()
	settings.load(file)  # nothing saved yet is fine
	low = settings.get_value("graphics", "low", false)


## What the button that switches it says.
static func label() -> String:
	return "Graphics: low" if low else "Graphics: high"


## Call when a map appears, the window changes size or `low` changes.
static func apply(viewport: Viewport) -> void:
	var size := scale_for(viewport.get_window().size.y)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if size == 1.0 else Viewport.SCALING_3D_MODE_FSR
	viewport.scaling_3d_scale = size
	var air := viewport.find_world_3d().environment
	if air:
		apply_to(air)


## Turns the dear effects on or off in one map's air.
static func apply_to(air: Environment) -> void:
	for effect in DEAR:
		if not air.has_meta(effect):  # what this map asks for
			air.set_meta(effect, air.get(effect))
		air.set(effect, air.get_meta(effect) and not low and (thick_fog or effect != &"volumetric_fog_enabled"))
