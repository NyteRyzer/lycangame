class_name AttackState
extends PlayerState
## Throws one blow, then the next if attack was pressed again, or leaps and strikes on the way.
## A dodge calls a blow off, except while it is landing.

## A blow that lands holds still this long, so it is felt.
const HIT_PAUSE := 0.06
## Attacks turn toward something to hit within this much of straight ahead.
const AIM_ANGLE := deg_to_rad(55.0)

var _attack: AttackConfig
var _next := 0
var _time := 0.0
var _pause := 0.0
var _again := false
var _direction := Vector3.ZERO
var _off_floor_for := 0.0
var _struck: Array[Hittable] = []
var _quiet := false
## Who had no idea when the blow began.
var _unaware: Array[Hittable] = []

## What a blow counts for against somebody who doesn't know it is coming.
const UNSEEN := 4.0


## Takes the number of the blow in the form's list, or true for the running attack.
func enter(which: Variant) -> void:
	var form := player.form
	if which is bool:
		_attack = form.running_attack
		_next = 0
	else:
		var blows := player.blows()
		_attack = blows[which % blows.size()]
		_next = (which + 1) % blows.size()
	_time = 0.0
	_pause = 0.0
	_off_floor_for = 0.0
	_again = false
	_struck.clear()
	_direction = _aim()
	_unaware = _ahead(_direction, 9.0 if _attack.leaps() else _attack.reach + _attack.step + 0.6).filter(func(target: Hittable) -> bool:
		return target.owner is Enemy and (target.owner as Enemy).is_off_guard(player.global_position))
	_quiet = player.is_human() and not _unaware.is_empty()
	if player.is_human() and player.toolbelt.is_swung():
		player.show_tool(player.toolbelt.current())
	player.facing = atan2(_direction.x, _direction.z)
	player.animator.play_clip(_attack.clip, 0.07, player.animator.length_of(_attack.clip) / _attack.time)
	if _attack.leaps():
		player.velocity = _direction * _attack.leap.x + Vector3.UP * _attack.leap.y


func exit() -> void:
	player.animator.set_frozen(false)
	if player.is_human():
		player.show_tool(&"")


## A person who hasn't noticed, struck by a person, goes down without a sound.
func is_quiet() -> bool:
	return _quiet


func update(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		player.animator.set_frozen(_pause > 0.0)
		return
	_time += delta
	_again = _again or (player.intent.attack and _time > 0.08)
	if _attack.leaps():
		_leap(delta)
	else:
		_step(delta)
	if player.state_name() == &"attack" and _time >= _attack.hit_from and (_time <= _attack.hit_until or _attack.leaps()):
		_strike()


func _step(delta: float) -> void:
	var form := player.form
	var moving := _time < _attack.hit_until
	var speed := _attack.step / _attack.hit_until if moving else 0.0
	var flat := Vector3(player.velocity.x, 0, player.velocity.z).move_toward(_direction * speed, form.acceleration * 3.0 * delta)
	player.velocity = Vector3(flat.x, player.velocity.y, flat.z)
	_off_floor_for = 0.0 if player.is_on_floor() else _off_floor_for + delta
	if player.is_on_floor():
		player.velocity.y = 0.0
	else:
		player.fall(delta)
	player.move(delta)
	if _off_floor_for > form.jump_grace:
		player.change_state(&"air", false)
	elif (_time < _attack.hit_from or _time > _attack.hit_until) and player.take_dodge():
		player.change_state(&"slide")
	elif _again and _time > _attack.hit_until + 0.06:
		player.change_state(&"attack", _next)
	elif _time >= _attack.time:
		player.change_state(&"ground")


func _leap(delta: float) -> void:
	if player.velocity.y < 0.0:
		var ledge := player.ledges.find(_direction, AirState.LEDGE_REACH)
		if ledge:
			player.change_state(&"climb", ledge)
			return
	player.fall(delta)
	player.move(delta)
	if _time > 0.1 and player.is_on_floor():
		player.animator.play_over(&"land", 0.25)
		player.change_state(&"ground")


## Straight ahead, or toward the nearest thing worth hitting.
func _aim() -> Vector3:
	var wish := player.wish()
	var ahead := wish.normalized() if wish.length() > 0.2 else player.facing_direction()
	var best := ahead
	var nearest := INF
	for target in _ahead(ahead, _attack.reach + _attack.step + 0.6):
		var to := target.global_position - player.global_position
		to.y = 0.0
		if to.length() > 0.05 and to.length() < nearest and ahead.angle_to(to) < AIM_ANGLE:
			nearest = to.length()
			best = to.normalized()
	return best


func _strike() -> void:
	for target in _ahead(_direction, _attack.reach):
		if target in _struck or not player.can_see(target):
			continue
		_struck.append(target)
		var sharp := 1.25 if player.form == player.forms[1] and Chronicle.knows(&"sharp_claws") else 1.0
		target.struck.emit(Blow.new(_attack.power * sharp * _surprise(target), _direction, player, _attack.weight, _attack.kind))
		player.instinct.amount += player.instinct.per_hit * (2.0 if Chronicle.knows(&"blood_up") else 1.0)
		player.affliction.has_struck()
		player.camera.shake(0.05 + 0.03 * _attack.power)
		if not _attack.leaps():
			_pause = HIT_PAUSE


## A blow nobody sees coming counts for more, and ends it if it is one person and another.
func _surprise(target: Hittable) -> float:
	var enemy := target.owner as Enemy
	if target not in _unaware:
		return 1.0
	if player.is_human() and enemy.creature.throat == &"man" and enemy.creature.rises_after <= 0.0:
		return enemy.health.full * 2.0 / _attack.power
	return UNSEEN


func _ahead(direction: Vector3, reach: float) -> Array[Hittable]:
	return Sweep.ahead(player, &"hunter", _attack, direction, reach)
