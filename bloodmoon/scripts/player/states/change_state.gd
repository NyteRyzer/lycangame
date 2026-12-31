class_name ChangeState
extends PlayerState
## Turning into another form: double over, tear, and get up as something else.

const OUT_TIME := 0.5
const IN_RATE := 1.15
## Walking off can cut the rest of the change short after this share of it.
const FREE_AFTER := 0.6

var _next: FormConfig
var _time := 0.0
var _in_time := 1.0
var _changed := false


func enter(form: Variant) -> void:
	_next = form
	_time = 0.0
	_changed = false
	player.camera.shake(0.03)
	player.animator.play(&"change_out", 0.12, player.animator.clip_length(&"change_out") / OUT_TIME)


func exit() -> void:
	player.set_swell(1.0)


func update(delta: float) -> void:
	_time += delta
	player.steer(Vector3.ZERO, player.form.deceleration, delta)
	player.fall(delta)
	player.move(delta)
	if _changed:
		_get_up()
	elif _time >= OUT_TIME:
		_swap()
	else:
		var strain := smoothstep(0.5, 1.0, _time / OUT_TIME)
		player.set_swell(1.0 + strain * (0.05 + 0.03 * sin(_time * 90.0)))


func _swap() -> void:
	# Something may have moved in since this was asked for.
	var fit := FormFit.find(player, _next)
	if fit == null:
		player.refuse(&"cramped")
		player.change_state(&"ground")
		return
	player.instinct.amount -= _next.instinct_cost
	player.apply_form(_next, fit)
	OneShot.play(player.change_effect, player.get_parent(), player.global_position)
	player.camera.shake(0.12)
	_changed = true
	_in_time = player.animator.clip_length(&"change_in") / IN_RATE
	player.animator.play(&"change_in", 0.0, IN_RATE)


func _get_up() -> void:
	var share := (_time - OUT_TIME) / _in_time
	player.set_swell(lerpf(0.93, 1.0, smoothstep(0.0, 0.25, share)))
	if share >= 1.0 or (share > FREE_AFTER and player.wish().length() > 0.2):
		if player.is_low() and not player.try_stand():
			player.change_state(&"slide", true)
		else:
			player.change_state(&"ground")
