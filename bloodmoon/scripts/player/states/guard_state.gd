class_name GuardState
extends PlayerState
## A beast braced behind its forearms, or its teeth, for as long as the button is held. Most
## of what comes from the front is stopped, and paid for with Instinct. A guard put up just in
## time throws whoever struck off balance.

const PACE := 0.5
## Share of a stopped blow that is felt anyway.
const THROUGH := 0.25
const COST := 4.0
const COST_OF_POWER := 2.0
const JUST_IN_TIME := 0.25
const OFF_BALANCE := 1.5

var _time := 0.0


func enter(_data: Variant) -> void:
	_time = 0.0
	player.animator.play(&"guard", 0.09)


func update(delta: float) -> void:
	_time += delta
	player.steer(player.wish() * player.form.walk_speed * PACE, player.form.deceleration, delta)
	player.facing = lerp_angle(player.facing, player.view_yaw + PI, 1.0 - exp(-14.0 * delta))
	if not player.is_on_floor():
		player.fall(delta)
	player.move(delta)
	if player.take_dodge():
		player.change_state(&"slide")
	elif player.intent.attack:
		player.change_state(&"attack", 0)
	elif not player.intent.aim:
		player.change_state(&"ground")


## Takes the blow if it can. False if it gets through.
func stops(blow: Blow) -> bool:
	if blow.direction.dot(player.facing_direction()) > -0.2 or blow.kind == &"silver":
		return false
	var cost := COST + COST_OF_POWER * blow.power
	if not player.instinct.covers(cost):
		player.change_state(&"hurt", blow)
		return false
	player.instinct.amount -= cost
	player.health.take(Blow.new(blow.power * THROUGH, blow.direction, blow.from, 0.1, blow.kind))
	player.velocity += blow.direction * blow.push() * 0.5
	var who := blow.from as Enemy
	if who and _time < JUST_IN_TIME and who.global_position.distance_to(player.global_position) < 4.0:
		who.lose_balance(OFF_BALANCE, blow.direction * -2.0)
		player.camera.shake(0.12)
		player.turned_aside.emit()
	return true
