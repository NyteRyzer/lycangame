class_name DownState
extends PlayerState
## Beaten. Nothing here ends this: the map starts again.


func enter(blow: Variant) -> void:
	if blow is Blow:
		var from := (blow as Blow).direction
		player.velocity = Vector3(from.x, 0.0, from.z) * 3.2
		player.facing = atan2(-from.x, -from.z)
	player.animator.play(&"fall", 0.08)


func update(delta: float) -> void:
	player.steer(Vector3.ZERO, 5.0, delta)
	player.fall(delta)
	player.move(delta)
