class_name Steps
extends RefCounted
## The sound of somebody's feet: one each time they have gone a step's length.

var _body: Node3D
var _short: float
var _long: float
var _loud: float
var _gone := 0.0


## Lengths of a step at a walk and at a full run, and how loud next to a person's.
func _init(body: Node3D, short := 0.72, long := 1.35, loud := 0.0) -> void:
	_body = body
	_short = short
	_long = long
	_loud = loud


func update(delta: float, speed: float, fastest: float, on_floor: bool, low := false) -> void:
	if not on_floor or speed < 0.4:
		_gone = _short * 0.6
		return
	_gone += speed * delta
	var share := clampf(speed / fastest, 0.0, 1.0)
	if _gone < lerpf(_short, _long, share):
		return
	_gone = 0.0
	var ground := Soundscape.ground_at(_body.global_position)
	Sounds.at(_body, StringName("step_" + ground), _loud + lerpf(-7.0, -2.0, share) - (8.0 if low else 0.0), 30.0, Sounds.about(1.0, 0.08))
