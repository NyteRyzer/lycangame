extends TestCase
## The car: getting in with the keys, driving, steering, stopping at walls, and getting out.

var _player: Player
var _car: Car


func _set_up(keys := true) -> void:
	Chronicle.reset()
	add_box(Vector3(400, 1, 400), Vector3(0, -1, 0))
	add_hud()
	if keys:
		Chronicle.give(&"car_keys")
	_car = add_scene("res://scenes/world/car.tscn", Vector3.ZERO) as Car
	_player = await add_player(Vector3(2.0, 0, 0))
	_player.camera.yaw = PI * 0.5
	_player.facing = -PI * 0.5
	await seconds(0.2)


func _get_in() -> void:
	_player.input_source.interact = true
	await seconds(0.6)


func test_needs_the_keys() -> void:
	await _set_up(false)
	await _get_in()
	check(_player.state_name() == &"ground", "should not open without keys")


func test_drives_steers_and_lets_out() -> void:
	await _set_up()
	await _get_in()
	check(_player.state_name() == &"drive", "should be at the wheel")
	_player.input_source.move = Vector2(0, 1)
	await seconds(4.0)
	check(_car.global_position.z > 20.0, "should have gone forward, z is %.1f" % _car.global_position.z)
	check(_car.speed > 10.0 and _car.speed < Car.TOP, "should be up to speed, is %.1f" % _car.speed)
	_player.input_source.move = Vector2(1, 1)
	await seconds(1.5)
	check(_car.global_position.x < -1.0, "right on the stick should be to its right, x is %.1f" % _car.global_position.x)
	check(_player.global_position.distance_to(_car.global_position) < 1.5, "the hunter should be along for the ride")
	_player.input_source.move = Vector2(0, -1)
	await seconds(1.5)
	_player.input_source.move = Vector2.ZERO
	for i in 100:
		if absf(_car.speed) < 0.5:
			break
		await frames(3)
	_player.input_source.interact = true
	await seconds(0.5)
	check(_player.state_name() == &"ground", "should be out")
	var away := _player.global_position.distance_to(_car.global_position)
	check(away > 1.2 and away < 3.0, "should stand beside it, %.1f away" % away)


func test_stops_at_a_wall() -> void:
	await _set_up()
	add_box(Vector3(20, 4, 1), Vector3(0, 0, 25))
	await _get_in()
	_player.input_source.move = Vector2(0, 1)
	await seconds(5.0)
	check(_car.global_position.z < 23.0, "should not be through it")
	check(absf(_car.speed) < 4.0, "should have lost its speed, has %.1f" % _car.speed)


func test_climbs_a_slope() -> void:
	await _set_up()
	var ramp := add_box(Vector3(12, 1, 60), Vector3(0, -1, 40))
	ramp.rotation.x = -0.18
	ramp.position.y += 4.9
	await _get_in()
	_player.input_source.move = Vector2(0, 1)
	await seconds(5.0)
	check(_car.global_position.y > 3.0, "should have climbed, y is %.1f at z %.1f" % [_car.global_position.y, _car.global_position.z])
