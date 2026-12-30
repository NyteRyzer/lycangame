class_name ClimbState
extends PlayerState
## Pulls the body up onto a ledge. The way is checked before the climb starts, so the body
## is simply carried along: up first, then over.

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 0.0
var _length := 1.0


func enter(ledge: Variant) -> void:
	_from = player.global_position
	_to = (ledge as LedgeDetector.Ledge).landing
	_time = 0.0
	_length = player.form.climb_time * lerpf(0.7, 1.0, clampf(_to.y - _from.y, 0.0, 1.5))
	player.velocity = Vector3.ZERO
	var ahead := _to - _from
	player.facing = atan2(ahead.x, ahead.z)
	player.animator.play(&"climb", 0.08, player.animator.clip_length(&"climb") / _length)


func update(delta: float) -> void:
	_time = minf(_time + delta, _length)
	var t := _time / _length
	var up := smoothstep(0.0, 0.7, t)
	var over := smoothstep(0.45, 1.0, t)
	player.global_position = Vector3(
			lerpf(_from.x, _to.x, over), lerpf(_from.y, _to.y, up), lerpf(_from.z, _to.z, over))
	if t >= 1.0:
		player.velocity = player.facing_direction() * minf(player.wish().length(), 1.0) * player.form.walk_speed
		player.velocity.y = -1.0
		player.move_and_slide()  # settles onto the ledge so the next step starts grounded
		player.change_state(&"ground")
