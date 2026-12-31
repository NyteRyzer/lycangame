class_name ChangeState
extends PlayerState
## Turning into another form. The body gives way in jerks, breaks open, and gets up as
## something else. Becoming a beast is loud and throws back whoever is close. Turning human
## again is short and quiet.

## Seconds before the body goes: with time to spare, in a fight, and turning back.
const LONG := 1.1
const SHORT := 0.55
const BACK := 0.6
const IN_RATE := 1.15
## Walking off can cut the rest of the change short after this share of it.
const FREE_AFTER := 0.6
## Shares of the way at which something breaks.
const JERKS: Array[float] = [0.06, 0.26, 0.44, 0.62, 0.78, 0.91]
## The world holds its breath at the moment itself: this long in the game, which is five
## times longer to whoever is watching.
const HELD := 0.055
const HELD_SPEED := 0.22
const RING_REACH := 2.9
## Some cloth holds to the end.
const TORN := 0.64

var _next: FormConfig
var _time := 0.0
var _out_time := LONG
var _in_time := 1.0
var _changed := false
var _to_beast := true
var _strain := 0.0
## Overshoots at each jerk and settles.
var _kick := 0.0
var _jerked := 0
var _held_for := 0.0


func enter(form: Variant) -> void:
	_next = form
	_time = 0.0
	_changed = false
	_strain = 0.0
	_kick = 0.0
	_jerked = 0
	_to_beast = _next != player.forms[0]
	_out_time = BACK if not _to_beast else (SHORT if player.is_hunted() else LONG)
	player.animator.play(&"change_out", 0.12, player.animator.clip_length(&"change_out") / _out_time)
	BodyStrain.of(player.body()).growth = player.form.strain


func exit() -> void:
	player.set_swell(1.0)
	player.camera.strain = 0.0
	TimeFlow.let_go(&"changing")
	_show(0.0)
	if player.body() is FurCoat:
		(player.body() as FurCoat).growth = 1.0


func update(delta: float) -> void:
	_time += delta
	player.steer(Vector3.ZERO, player.form.deceleration, delta)
	player.fall(delta)
	player.move(delta)
	_kick = move_toward(_kick, 0.0, delta * 5.0)
	if _held_for > 0.0:
		_held_for -= delta
		if _held_for <= 0.0:
			TimeFlow.let_go(&"changing")
	if _changed:
		_get_up()
	elif _time >= _out_time:
		_swap()
	else:
		_give_way(delta)


func _give_way(delta: float) -> void:
	var share := _time / _out_time
	while _jerked < JERKS.size() and share >= JERKS[_jerked]:
		_jerked += 1
		_break(_jerked)
	_strain = move_toward(_strain, float(_jerked) / JERKS.size(), delta * 7.0)
	player.camera.strain = smoothstep(0.0, 0.5, share) if _to_beast else 0.0
	_show(_strain)
	player.set_swell(1.0 + _kick * 0.03)


## One more thing in the body gives.
func _break(which: int) -> void:
	_kick = 1.0
	if not _to_beast:
		player.camera.shake(0.02)
		return
	player.camera.shake(0.03 + 0.012 * which)
	player.wrenched.emit(which)
	var hud := Hud.of(player)
	if hud:
		hud.pulse(0.18 + 0.08 * which)


func _show(strain: float) -> void:
	var body := player.body()
	BodyStrain.of(body).amount = clampf(strain + _kick * 0.35 * signf(strain), 0.0, 1.35)
	if not _changed:
		Tearing.set_on(body, strain * TORN)


func _swap() -> void:
	# Something may have moved in since this was asked for.
	var fit := FormFit.find(player, _next)
	if fit == null:
		player.refuse(&"cramped")
		player.change_state(&"ground")
		return
	_show(0.0)
	if not player.affliction.is_lost:
		player.instinct.amount -= player.cost_of(_next)
	player.apply_form(_next, fit)
	_changed = true
	_kick = 0.0
	BodyStrain.of(player.body()).growth = _next.unready
	_show(1.0)
	player.camera.strain = 0.0
	OneShot.play(player.change_effect, player.get_parent(), player.global_position)
	_in_time = player.animator.clip_length(&"change_in") / IN_RATE
	player.animator.play(&"change_in", 0.0, IN_RATE)
	if _to_beast:
		_burst()
	else:
		player.camera.shake(0.05)


func _burst() -> void:
	(player.body() as FurCoat).growth = 0.0
	OneShot.play(player.burst_effect, player.get_parent(), player.global_position)
	player.camera.shake(0.2)
	player.camera.throw_back(1.5)
	TimeFlow.slow(&"changing", HELD_SPEED)
	_held_for = HELD
	for enemy: Enemy in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var to := enemy.global_position - player.global_position
		if enemy.is_down() or absf(to.y) > 1.6:
			continue
		to.y = 0.0
		if to.length() < RING_REACH:
			enemy.hittable().struck.emit(Blow.new(0.5, to.normalized() if to.length() > 0.05 else Vector3.BACK, player, 12.0))


func _get_up() -> void:
	var share := (_time - _out_time) / _in_time
	# Grows into its shape in jerks as well, the last of them with the roar.
	var steps := 4.0
	var along := clampf(share / 0.7, 0.0, 1.0) * steps
	var settled := (floorf(along) + smoothstep(0.0, 0.35, fposmod(along, 1.0))) / steps
	_show(1.0 - minf(settled, 1.0))
	if player.body() is FurCoat:
		(player.body() as FurCoat).growth = smoothstep(0.05, 0.6, share)
	player.set_swell(lerpf(0.93, 1.0, smoothstep(0.0, 0.25, share)))
	if share >= 1.0 or (share > FREE_AFTER and player.wish().length() > 0.2):
		if player.is_low() and not player.try_stand():
			player.change_state(&"slide", true)
		else:
			player.change_state(&"ground")
