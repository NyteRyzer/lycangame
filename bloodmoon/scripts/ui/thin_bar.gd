class_name ThinBar
extends Control
## A thin bar. What was just lost stays pale for a moment before it goes.

const EMPTY := Color(0.03, 0.03, 0.04, 0.72)
const LOST := Color(0.93, 0.9, 0.83, 0.85)

@export var colour := Color(0.74, 0.13, 0.09)
## Fills from the middle outward.
@export var centred := false
## Fills from the left, as loading does. Health empties toward the right edge of the screen.
@export var from_left := false

## From 0 to 1.
var share := 1.0:
	set(value):
		if value < share:
			_hold = 0.45
		share = value
		queue_redraw()
var _shown := 1.0
var _hold := 0.0


## Jumps to a share with nothing trailing.
func start_at(value: float) -> void:
	share = value
	_shown = value
	_hold = 0.0


func _process(delta: float) -> void:
	_hold -= delta
	var before := _shown
	_shown = maxf(share, _shown - delta * 0.55) if _hold <= 0.0 else maxf(share, _shown)
	if _shown != before:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), EMPTY)
	_fill(_shown, LOST)
	_fill(share, colour)


func _fill(amount: float, with: Color) -> void:
	var width := size.x * amount
	var spare := size.x - width
	var start := 0.0 if from_left else (spare * 0.5 if centred else spare)
	draw_rect(Rect2(Vector2(start, 0), Vector2(width, size.y)), with)
