class_name HurtState
extends PlayerState
## Thrown off balance by a blow, until the feet are found again.

const TIME := 0.42

var _time := 0.0


func enter(blow: Variant) -> void:
	_time = 0.0
	var from := (blow as Blow).direction
	player.velocity = Vector3(from.x, 0.0, from.z) * (blow as Blow).push() + Vector3.UP * minf(player.velocity.y, 0.0)
	player.animator.play(&"hurt", 0.05, player.animator.clip_length(&"hurt") / (TIME + 0.05))


func update(delta: float) -> void:
	_time += delta
	player.steer(Vector3.ZERO, player.form.deceleration * 0.35, delta)
	player.fall(delta)
	player.move(delta)
	if _time < TIME:
		return
	if player.is_low() and not player.try_stand():
		player.change_state(&"slide", true)
	else:
		player.change_state(&"ground")
