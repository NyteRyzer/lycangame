class_name Viewfinder
extends Control
## What is drawn over the view while aiming: a dot and four ticks for the revolver, a frame
## for the camera.

const LINE := Color(0.93, 0.9, 0.83, 0.8)

var camera := false:
	set(value):
		camera = value
		queue_redraw()
## Opens the ticks up while the hand is unsteady.
var spread := 0.0:
	set(value):
		if not is_equal_approx(spread, value):
			spread = value
			queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	if not camera:
		draw_circle(middle, 1.6, LINE)
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(middle + way * (9 + spread), middle + way * (18 + spread), LINE, 1.6)
		return
	var frame := Rect2(size * 0.16, size * 0.68)
	var arm := 42.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var at := frame.position + frame.size * corner
		var inward := Vector2.ONE - corner * 2.0
		draw_line(at, at + Vector2(arm * inward.x, 0), LINE, 2.0)
		draw_line(at, at + Vector2(0, arm * inward.y), LINE, 2.0)
	draw_arc(middle, 16.0, 0, TAU, 32, Color(LINE, 0.45), 1.4)
