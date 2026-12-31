extends TestCase

const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"sprint", &"jump", &"dodge", &"interact", &"pause",
]


func test_sits_behind_the_hunter() -> void:
	add_floor()
	var player := await add_player()
	var view := player.camera
	await seconds(1.0)
	var offset := view.camera.global_position - player.global_position
	check(offset.z > 2.0, "camera should be behind, got %s" % offset)
	check(offset.y > 1.0, "camera should be above the waist")
	check(view.camera.current, "camera should be the active one")


func test_does_not_go_through_walls() -> void:
	add_floor()
	add_box(Vector3(20, 4, 0.2), Vector3(0, 0, 0.9))
	var player := await add_player()
	for degrees: int in range(-60, 61, 20):
		player.camera.yaw = deg_to_rad(degrees)
		await seconds(0.3)
		var at := player.camera.camera.global_position
		check(at.z < 0.78, "camera is in or behind the wall at %d degrees (z %.2f)" % [degrees, at.z])


func test_shoulder_stays_out_of_side_walls() -> void:
	add_floor()
	add_box(Vector3(0.2, 4, 20), Vector3(0.45, 0, 0))
	var player := await add_player()
	await seconds(0.5)
	check(player.camera.camera.global_position.x < 0.33, "camera is inside the wall beside the hunter")


func test_stays_above_the_floor_when_looking_up() -> void:
	add_floor()
	var player := await add_player()
	player.camera.apply_look(Vector2(0, 100))
	await seconds(0.5)
	check(player.camera.camera.global_position.y > 0.1, "camera is under the floor")


func test_pitch_is_limited() -> void:
	add_floor()
	var player := await add_player()
	player.camera.apply_look(Vector2(0, 100))
	check(player.camera.pitch < PI / 2 - 0.1, "should not flip over the top")
	player.camera.apply_look(Vector2(0, -200))
	check(player.camera.pitch > -PI / 2 + 0.1, "should not flip underneath")


func test_turning_the_camera_turns_movement() -> void:
	add_floor()
	var player := await add_player()
	player.camera.apply_look(Vector2(PI / 2, 0))  # look right
	await frames(2)
	player.input_source.move = Vector2(0, 1)
	await seconds(0.8)
	check(player.global_position.x > 0.8 and absf(player.global_position.z) < 0.3,
			"forward should follow the view, went to %s" % player.global_position)


func test_lowers_with_a_slide() -> void:
	add_floor()
	add_box(Vector3(30, 1, 30), Vector3(0, 1.05, -16.5))
	var player := await add_player()
	await seconds(0.5)
	player.input_source.dodge = true
	await seconds(1.2)
	check(player.is_low(), "should be under the slab")
	check(player.camera.camera.global_position.y < 1.05, "camera should duck under too")


func test_every_action_works_on_keyboard_and_controller() -> void:
	for action in ACTIONS:
		check(InputMap.has_action(action), "missing action " + action)
		if not InputMap.has_action(action):
			continue
		var desk := false
		var pad := false
		for event in InputMap.action_get_events(action):
			desk = desk or event is InputEventKey or event is InputEventMouseButton
			pad = pad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		check(desk, action + " has no key or mouse button")
		check(pad, action + " has no controller button")
	for action: StringName in [&"look_left", &"look_right", &"look_up", &"look_down"]:
		check(InputMap.has_action(action), "missing action " + action)


func test_real_key_presses_move_the_hunter() -> void:
	add_floor()
	var player := await add_player()
	player.input_source = player.get_node("Input")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	await seconds(0.8)
	var released := key.duplicate() as InputEventKey
	released.pressed = false
	Input.parse_input_event(released)
	check(player.global_position.z < -0.8, "W should walk forward")
	await seconds(0.6)
	near(player.horizontal_speed(), 0.0, 0.01, "should stop when W is released")
