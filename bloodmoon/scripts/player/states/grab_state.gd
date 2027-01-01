class_name GrabState
extends PlayerState
## Takes hold of somebody and throws them, or shakes them, depending on the body. Anything
## strong has to be worn down or off balance first.

## When, in reaching out, the hands or the teeth can close on something.
const CLOSES_FROM := 0.12
const CLOSES_UNTIL := 0.34
const LIFTED := 0.62
const LETS_GO := 0.22
const THROWN := 0.95
const THROW := Vector2(12.5, 3.6)
const SHAKES := 5
const SHAKE_EVERY := 0.17
const SHAKE_POWER := 1.1
const DROPPED := 0.35

var _time := 0.0
var _held: Enemy
var _throwing := false
var _shaken := 0


func enter(_data: Variant) -> void:
	_time = 0.0
	_held = null
	_throwing = false
	_shaken = 0
	player.animator.play(&"grab", 0.07)


func exit() -> void:
	_let_go(Vector3.ZERO)


func holds() -> Enemy:
	return _held if is_instance_valid(_held) else null


func update(delta: float) -> void:
	_time += delta
	var wish := player.wish()
	var reaching := not _throwing and _held == null and _time < CLOSES_UNTIL
	player.steer(player.facing_direction() * 4.0 if reaching else Vector3.ZERO, player.form.deceleration, delta)
	if _held and wish.length() > 0.2:
		player.turn_toward(wish, delta * 0.7)
	player.fall(delta)
	player.move(delta)
	if _throwing:
		_throw() if player.form.throws else _shake()
	elif _held:
		if _time >= (LIFTED if player.form.throws else CLOSES_UNTIL + 0.08):
			_throwing = true
			_time = 0.0
			player.animator.play(&"throw", 0.05)
	elif _time >= CLOSES_FROM and _time < CLOSES_UNTIL:
		_reach()
	elif _time > 0.5:
		player.change_state(&"ground")
	if _held:
		_held.be_carried(_this_side(_grip()), player.facing + PI, delta)


func _reach() -> void:
	var hands := AttackConfig.new()
	hands.width = 0.6
	hands.height = 0.9
	var nearest := INF
	var found: Enemy = null
	for target in Sweep.ahead(player, &"hunter", hands, player.facing_direction(), player.form.grasp):
		var enemy := target.owner as Enemy
		if enemy and enemy.global_position.distance_to(player.global_position) < nearest and player.can_see(target):
			nearest = enemy.global_position.distance_to(player.global_position)
			found = enemy
	if found == null:
		return
	if not found.can_be_held():
		found.awareness.alert(player.global_position)
		player.velocity = -player.facing_direction() * 3.0
		_time = CLOSES_UNTIL
		player.refuse(&"strong" if found.creature.held_below > 0.0 else &"nothing")
		return
	_held = found
	_held.be_held()
	player.affliction.has_struck()
	player.instinct.amount += player.instinct.per_hit
	player.camera.shake(0.07)


func _throw() -> void:
	if _held and _time >= LETS_GO:
		player.camera.shake(0.1)
		_let_go(player.facing_direction() * THROW.x + Vector3.UP * THROW.y)
	if _time >= THROWN:
		player.change_state(&"ground")


func _shake() -> void:
	if _held and _shaken < SHAKES and _time >= 0.06 + SHAKE_EVERY * _shaken:
		_shaken += 1
		var side := Vector3.UP.cross(player.facing_direction()) * (1.0 if _shaken % 2 else -1.0)
		_held.hittable().struck.emit(Blow.new(SHAKE_POWER, side, player, 0.0))
		player.camera.shake(0.06)
		if _held.is_down():
			_held = null
	if _held and _shaken == SHAKES:
		_let_go(player.facing_direction() * 5.0 + Vector3.UP * 2.2)
	if _shaken == SHAKES or _held == null:
		_time = maxf(_time, 0.06)
		if _time > SHAKE_EVERY * SHAKES + DROPPED or _held == null and _shaken < SHAKES:
			player.change_state(&"ground")


func _let_go(speed: Vector3) -> void:
	if is_instance_valid(_held):
		_held.be_thrown(speed, player)
	_held = null


## Where the feet of whoever is held go: off the ground at arm's length, or dragged by the jaw.
func _grip() -> Vector3:
	if player.form.throws:
		var lifted := 0.75 if _throwing else 0.75 * smoothstep(0.25, LIFTED, _time)
		return player.global_position + player.facing_direction() * (player.form.radius + 0.72) + Vector3.UP * (0.02 + lifted)
	var jaw := player.animator.hand().global_position
	var feet := jaw + player.facing_direction() * 0.3
	return Vector3(feet.x, maxf(jaw.y - _held.form.stand_height * 0.62, player.global_position.y + 0.02), feet.z)


## No farther out than the next wall, or whoever is held would be swung through it.
func _this_side(feet: Vector3) -> Vector3:
	var from := player.global_position + Vector3.UP * player.form.stand_height * 0.5
	var out := Vector3(feet.x - from.x, 0.0, feet.z - from.z)
	if out.length() < 0.01:
		return feet
	var room := _held.form.radius + 0.03
	var query := PhysicsRayQueryParameters3D.create(from, from + out + out.normalized() * room, Sweep.WORLD, [player.get_rid(), _held.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return feet
	var far := maxf(from.distance_to(hit.position) - room, 0.0)
	return Vector3(from.x, feet.y, from.z) + out.normalized() * far
