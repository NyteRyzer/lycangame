class_name AttackState
extends PlayerState
## Throws one blow, then the next if attack was pressed again, or leaps and strikes on the way.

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


## Takes the number of the blow in the form's list, or true for the running attack.
func enter(which: Variant) -> void:
	var form := player.form
	if which is bool:
		_attack = form.running_attack
		_next = 0
	else:
		_attack = form.attacks[which]
		_next = (which + 1) % form.attacks.size()
	_time = 0.0
	_pause = 0.0
	_off_floor_for = 0.0
	_again = false
	_struck.clear()
	_direction = _aim()
	player.facing = atan2(_direction.x, _direction.z)
	player.animator.play_clip(_attack.clip, 0.07, player.animator.length_of(_attack.clip) / _attack.time)
	if _attack.leaps():
		player.velocity = _direction * _attack.leap.x + Vector3.UP * _attack.leap.y


func exit() -> void:
	player.animator.set_frozen(false)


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
	elif _time > _attack.hit_until and player.intent.dodge and player.slide_ready_in <= 0.0:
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
		target.struck.emit(Blow.new(_attack.power, _direction, player))
		player.instinct.amount += player.instinct.per_hit
		player.camera.shake(0.05 + 0.03 * _attack.power)
		if not _attack.leaps():
			_pause = HIT_PAUSE


## Everything from the body out to `reach`, so something pressed up close is not missed.
func _ahead(direction: Vector3, reach: float) -> Array[Hittable]:
	var sweep := CapsuleShape3D.new()
	sweep.radius = _attack.width
	sweep.height = reach + _attack.width * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sweep
	var centre := player.global_position + direction * reach * 0.5 + Vector3.UP * _attack.height
	query.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction)), centre)
	query.collision_mask = 8
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var out: Array[Hittable] = []
	for hit in player.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var target := hit.collider as Hittable
		if target and (target.global_position - player.global_position).dot(direction) > 0.0:
			out.append(target)
	return out
