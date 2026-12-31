class_name BusyState
extends PlayerState
## Reading, talking on the phone and other moments when the controls belong to something else.


func enter(clip_role: Variant) -> void:
	# Beasts have nothing to hold a page with. They stand still and look.
	player.animator.play(clip_role if player.animator.has_role(clip_role) else &"idle", 0.3)


func update(delta: float) -> void:
	player.steer(Vector3.ZERO, player.form.deceleration, delta)
	player.fall(delta)
	player.move(delta)
