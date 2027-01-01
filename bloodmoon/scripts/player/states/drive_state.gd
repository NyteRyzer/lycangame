class_name DriveState
extends PlayerState
## At the wheel. The body is out of sight and goes along with the car.

const FARTHER := 3.6
## Seconds without looking around before the view swings back behind the car.
const SETTLES := 1.4

var _car: Car
var _since := 0.0
var _looked := 0.0
var _last_yaw := 0.0


func enter(car: Variant) -> void:
	_car = car
	_since = 0.0
	_looked = SETTLES
	_car.take(player)
	(player.get_node("Shape") as CollisionShape3D).disabled = true
	(player.get_node("Hittable/Shape") as CollisionShape3D).set_deferred(&"disabled", true)
	player.velocity = Vector3.ZERO
	player.camera.farther = FARTHER
	player.set_body_visible(false)


func exit() -> void:
	(player.get_node("Shape") as CollisionShape3D).disabled = false
	(player.get_node("Hittable/Shape") as CollisionShape3D).set_deferred(&"disabled", false)
	player.camera.farther = 0.0
	player.set_body_visible(true)
	var hud := Hud.of(player)
	if hud:
		hud.watch(null)


func update(delta: float) -> void:
	_since += delta
	var hud := Hud.of(player)
	var held := hud != null and (hud.is_open() or hud.is_paused())
	_car.drive(0.0 if held else player.intent.move.y, 0.0 if held else player.intent.move.x, player.intent.dodge or player.intent.sprint and player.intent.move.y <= 0.0, delta)
	player.global_position = _car.global_position + Vector3.UP * 0.1
	player.facing = _car.heading()
	_swing_view(delta)
	if hud and _since > 0.1 and hud.watching() != _car.way_out and absf(_car.speed) < 6.0:
		hud.watch(_car.way_out)
	elif hud and absf(_car.speed) >= 6.0 and hud.watching() == _car.way_out:
		hud.watch(null)
	if player.intent.sense and not held:
		_car.radio.switch()
	if player.intent.interact and _since > 0.4 and absf(_car.speed) < 6.0:
		if _car.let_out():
			player.change_state(&"ground")
			var took := Chronicle.fill_up()
			if Travel.keep(player) and hud:
				hud.say("Saved")
			if took and hud:
				hud.news().tell("From the trunk", "\n".join(took.keys().map(func(item: StringName) -> String: return "%s   %d" % [Goods.title(item), took[item]])))
		elif hud:
			hud.say("No room to get out here")


func _swing_view(delta: float) -> void:
	if absf(angle_difference(player.camera.yaw, _last_yaw)) > 0.0005:
		_looked = 0.0
	_looked += delta
	if _looked > SETTLES and absf(_car.speed) > 2.0:
		var behind := _car.heading() + PI
		player.camera.yaw = lerp_angle(player.camera.yaw, behind, 1.0 - exp(-2.2 * delta))
		player.view_yaw = player.camera.yaw
	_last_yaw = player.camera.yaw
