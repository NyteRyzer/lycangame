class_name GroundState
extends PlayerState
## Standing, walking and sprinting.

## How far ahead of the body a ledge can be when climbing from the ground.
const CLIMB_REACH := 0.75

var _off_floor_for := 0.0


func enter(_data: Variant) -> void:
	_off_floor_for = 0.0


func update(delta: float) -> void:
	var form := player.form
	var wish := player.wish()

	if player.intent.interact and player.interactor.use_current():
		return
	if player.intent.attack and player.is_human() and player.toolbelt.current() == &"stake":
		var under := StakeState.beside(player)
		if under:
			player.change_state(&"stake", under)
			return
	if player.intent.attack and not form.attacks.is_empty():
		var running := form.running_attack != null and player.horizontal_speed() > lerpf(form.walk_speed, form.sprint_speed, 0.6)
		player.change_state(&"attack", true if running else 0)
		return
	if player.take_jump():
		var toward := wish.normalized() if wish.length() > 0.2 else player.facing_direction()
		var ledge := player.ledges.find(toward, CLIMB_REACH)
		if ledge:
			player.change_state(&"climb", ledge)
		else:
			player.velocity.y = form.jump_velocity()
			player.change_state(&"air", true)
			player.move(delta)
		return
	if player.take_dodge():
		player.change_state(&"slide")
		return

	var top_speed := form.sprint_speed if player.intent.sprint else form.walk_speed
	player.steer(wish * top_speed, form.acceleration if wish.length() > 0.05 else form.deceleration, delta)
	if player.is_on_floor():
		_off_floor_for = 0.0
		player.velocity.y = 0.0
	else:
		_off_floor_for += delta
		player.fall(delta)
	player.move(delta)
	player.animator.show_locomotion(player.horizontal_speed())

	# Short drops, such as a curb, are not falls. The jump grace also lives here: until this
	# runs out the hunter still counts as grounded and can jump.
	if _off_floor_for > form.jump_grace:
		player.change_state(&"air", false)
