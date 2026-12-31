class_name Graphics
extends RefCounted
## How much the picture costs to draw. High is how the game is meant to look.

## The world is drawn at most this many lines high, then scaled up to fill the screen.
const LINES_HIGH := 1080.0
const LINES_LOW := 720.0
## What low graphics goes without, dearest first.
const DEAR: Array[StringName] = [&"volumetric_fog_enabled", &"ssr_enabled", &"ssao_enabled"]

static var low := false


static func scale_for(screen_lines: float) -> float:
	return clampf((LINES_LOW if low else LINES_HIGH) / screen_lines, 0.4, 1.0)


## Call when a map appears, the window changes size or `low` changes.
static func apply(viewport: Viewport) -> void:
	var size := scale_for(viewport.get_window().size.y)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if size == 1.0 else Viewport.SCALING_3D_MODE_FSR
	viewport.scaling_3d_scale = size
	var air := viewport.find_world_3d().environment
	if air == null:
		return
	for effect in DEAR:
		if not air.has_meta(effect):  # what this map asks for
			air.set_meta(effect, air.get(effect))
		air.set(effect, air.get_meta(effect) and not low)
