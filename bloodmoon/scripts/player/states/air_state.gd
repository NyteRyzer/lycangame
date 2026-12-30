class_name AirState
extends PlayerState
## Jumping and falling. Pushing toward a ledge in reach grabs it.

const LEDGE_REACH := 0.55
## Landing faster than this shows the landing crouch.
const HARD_LANDING := 5.0


func enter(jumped: Variant) -> void:
	if jumped:
		player.animator.play(&"jump", 0.08)
		player.animator.queue(&"air")
	else:
		player.animator.play(&"air", 0.3)


func update(delta: float) -> void:
	var form := player.form
	var wish := player.wish()
	if player.is_low():
		player.try_stand()
	if wish.length() > 0.2:
		var speed := maxf(player.horizontal_speed(), form.walk_speed)
		player.steer(wish * speed, form.acceleration * form.air_control, delta)
		if player.velocity.y < 3.0:
			var ledge := player.ledges.find(wish.normalized(), LEDGE_REACH)
			if ledge:
				player.change_state(&"climb", ledge)
				return
	player.fall(delta)
	var impact := -player.velocity.y
	player.move(delta)
	if player.is_on_floor():
		if impact > HARD_LANDING and player.horizontal_speed() < form.walk_speed * 1.2:
			player.animator.play_over(&"land", 0.35)
		player.change_state(&"ground")
