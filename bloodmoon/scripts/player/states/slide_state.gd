class_name SlideState
extends PlayerState
## The dodge: a fast, low slide. If it ends under something low, the hunter crawls until
## there is room to stand.

const STUCK_BLEND := 0.2

var _time := 0.0
var _direction := Vector3.ZERO
var _off_floor_for := 0.0


## Pass true to start already stuck low, with no dash.
func enter(stuck: Variant) -> void:
	_time = player.form.slide_time if stuck else 0.0
	_off_floor_for = 0.0
	var wish := player.wish()
	_direction = wish.normalized() if wish.length() > 0.2 else player.facing_direction()
	player.facing = atan2(_direction.x, _direction.z)
	player.crouch_low()
	if stuck:
		player.animator.play(&"slide", STUCK_BLEND)
		return
	player.animator.play(&"slide_start", 0.08, 1.5)
	player.animator.queue(&"slide")


func exit() -> void:
	player.slide_ready_in = player.form.slide_cooldown


## Past the dash, and only still low because there is no room to stand.
func is_stuck() -> bool:
	return _time >= player.form.slide_time


## Moving too fast to be hit.
func is_slipping() -> bool:
	return _time < player.form.slide_time * 0.75


func update(delta: float) -> void:
	var form := player.form
	_time += delta
	if _time < form.slide_time:
		# Fast at first, easing down to a walk.
		var ease_out := pow(_time / form.slide_time, 2.0)
		var speed := lerpf(form.slide_speed, form.walk_speed, ease_out)
		player.velocity.x = _direction.x * speed
		player.velocity.z = _direction.z * speed
	else:
		player.steer(player.wish() * form.crawl_speed, form.acceleration, delta)
	if player.is_on_floor():
		_off_floor_for = 0.0
		player.velocity.y = 0.0
	else:
		_off_floor_for += delta
		player.fall(delta)
	player.move(delta)

	if _off_floor_for > form.jump_grace:
		player.change_state(&"air", false)
	elif _time >= form.slide_time and player.try_stand():
		player.animator.play_over(&"slide_exit", 0.3, 1.4)
		player.change_state(&"ground")
