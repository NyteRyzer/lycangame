class_name InstinctMeter
extends Control
## Three claw marks that empty as Instinct runs down.

const FULL_COLOUR := Color(0.93, 0.9, 0.83)
const LOW_COLOUR := Color(0.86, 0.16, 0.1)
const EMPTY_COLOUR := Color(0.93, 0.9, 0.83, 0.16)

## From 0 to 1.
var share := 1.0:
	set(value):
		share = value
		queue_redraw()
var low := false

var _time := 0.0


func _process(delta: float) -> void:
	if low:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var colour := FULL_COLOUR
	if low:
		colour = LOW_COLOUR.lerp(FULL_COLOUR, 0.25 + 0.25 * sin(_time * 9.0))
	for i in 3:
		var from := Vector2(size.x * (0.30 + 0.30 * i), size.y * 0.03 * absi(i - 1))
		var to := from + Vector2(-size.x * 0.26, size.y * (0.96 - 0.05 * absi(i - 1)))
		_draw_slash(from, to, 1.0, EMPTY_COLOUR)
		_draw_slash(from, to, clampf(share * 3.0 - i, 0.0, 1.0), colour)


## A tapering mark, filled from its lower end up to `filled` of its length.
func _draw_slash(from: Vector2, to: Vector2, filled: float, colour: Color) -> void:
	if filled <= 0.01:
		return
	var points := PackedVector2Array()
	var back := PackedVector2Array()
	var side := (to - from).orthogonal().normalized()
	for i in 13:
		var t := lerpf(1.0 - filled, 1.0, i / 12.0)
		var bow := side * sin(t * PI) * size.x * 0.05
		var half := size.x * 0.045 * pow(sin(clampf(t * 0.94 + 0.03, 0.0, 1.0) * PI), 0.6)
		points.append(from.lerp(to, t) + bow + side * half)
		back.append(from.lerp(to, t) + bow - side * half)
	back.reverse()
	points.append_array(back)
	draw_colored_polygon(points, colour)
