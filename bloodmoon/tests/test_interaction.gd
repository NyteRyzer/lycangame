extends TestCase

const DOOR := "res://scenes/interactables/door.tscn"
const PHONE := "res://scenes/interactables/payphone.tscn"
const NOTICE := "res://scenes/interactables/notice_board.tscn"


func _exit_tree() -> void:
	get_tree().paused = false


func test_picks_what_the_hunter_faces() -> void:
	add_floor()
	add_hud()
	var player := await add_player()
	var ahead := add_scene(NOTICE, Vector3(0, 0, -1.3)) as Notice
	add_scene(PHONE, Vector3(0, 0, 1.3), 180)
	await seconds(0.3)
	check(player.interactor.current == ahead.interactable, "should pick the notice ahead, not the phone behind")
	player.facing = 0.0  # turn around
	await seconds(0.3)
	check(player.interactor.current and player.interactor.current != ahead.interactable, "should pick the phone after turning")


func test_ignores_things_out_of_reach_or_behind_a_wall() -> void:
	add_floor()
	add_hud()
	var player := await add_player()
	add_scene(NOTICE, Vector3(0, 0, -4))
	await seconds(0.2)
	check(player.interactor.current == null, "4 m away is out of reach")
	add_scene(NOTICE, Vector3(0, 0, -1.4))
	add_box(Vector3(3, 3, 0.1), Vector3(0, 0, -0.7))
	await seconds(0.2)
	check(player.interactor.current == null, "should not reach through a wall")


func test_prompt_shows_the_bound_key_and_follows_the_device() -> void:
	add_floor()
	var hud := add_hud()
	await add_player()
	add_scene(NOTICE, Vector3(0, 0, -1.3))
	await seconds(0.3)
	check(hud.prompt_text() == "[E] Read notice", "prompt is '%s'" % hud.prompt_text())
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_STICK
	pad.pressed = true
	Input.parse_input_event(pad)
	await frames(3)
	check(hud.prompt_text() == "[X] Read notice", "controller prompt is '%s'" % hud.prompt_text())
	var old := InputMap.action_get_events(&"interact")
	var rebound := InputEventKey.new()
	rebound.physical_keycode = KEY_F
	InputMap.action_erase_events(&"interact")
	InputMap.action_add_event(&"interact", rebound)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_P
	key.pressed = true
	Input.parse_input_event(key)
	await frames(3)
	check(hud.prompt_text() == "[F] Read notice", "rebound prompt is '%s'" % hud.prompt_text())
	InputMap.action_erase_events(&"interact")
	for event in old:
		InputMap.action_add_event(&"interact", event)


func test_prompt_goes_when_the_thing_disappears() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	var notice := add_scene(NOTICE, Vector3(0, 0, -1.3))
	await seconds(0.3)
	check(hud.prompt_text() != "", "should prompt first")
	notice.free()
	await seconds(0.2)
	check(hud.prompt_text() == "", "should not offer something that is gone")
	check(not player.interactor.use_current(), "nothing left to use")


func test_door_opens_away_and_closes() -> void:
	add_floor()
	add_hud()
	for side: float in [1.0, -1.0]:
		var door := add_scene(DOOR, Vector3.ZERO) as Door
		var player := await add_player(Vector3(0, 0, 1.1 * side))
		player.facing = PI if side > 0 else 0.0
		await seconds(0.2)
		player.input_source.interact = true
		await seconds(1.2)
		check(door.is_open(), "should be open")
		var leaf_edge := door.leaf_edge()
		check(leaf_edge.z * side < -0.6, "should swing away from the hunter, edge at %s" % leaf_edge)
		player.input_source.move = Vector2(0, side)
		await seconds(0.9)
		player.input_source.move = Vector2.ZERO
		check(player.global_position.z * side < -0.4, "should walk through the open door")
		door.queue_free()
		player.queue_free()
		await frames(2)
	var shut := add_scene(DOOR, Vector3.ZERO) as Door
	var user := await add_player(Vector3(0, 0, 1.1))
	await seconds(0.2)
	user.input_source.interact = true
	await seconds(1.2)
	user.input_source.interact = true
	await seconds(1.2)
	check(not shut.is_open(), "should close again")
	user.input_source.move = Vector2(0, 1)
	await seconds(1.0)
	near(user.global_position.z, 0.24, 0.02, "a closed door should be solid; its face is 6 cm inside the frame")


func test_door_waits_for_the_hunter_to_clear() -> void:
	add_floor()
	add_hud()
	var door := add_scene(DOOR, Vector3.ZERO) as Door
	var player := await add_player(Vector3(0, 0, 1.1))
	await seconds(0.2)
	player.input_source.interact = true
	await seconds(1.2)
	player.global_position = Vector3(0, 0.01, -0.1)  # standing in the doorway
	await seconds(0.2)
	door.toggle(player)
	await seconds(1.5)
	near(Vector2(player.global_position.x, player.global_position.z + 0.1).length(), 0.0, 0.06, "the door should not shove the hunter")
	near(player.global_position.y, 0.0, 0.03, "the door should not launch the hunter")
	player.global_position = Vector3(0, 0.01, 1.4)
	await seconds(1.2)
	check(door.is_shut(), "should finish closing once the way is clear")


func test_payphone_call_from_start_to_finish() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	player.input_source = player.get_node("Input")
	var phone := add_scene(PHONE, Vector3(0, 0, -1.2)) as Payphone
	await seconds(0.3)
	await press(&"interact")
	check(player.state_name() == &"busy", "should be on the phone")
	check(hud.is_open(), "should show the call")
	check(hud.prompt_text() == "", "should hide the prompt during the call")
	check(not (phone.get_node("Handset") as Node3D).visible, "the handset should leave its hook")
	check(player.animator.hand().get_child_count() == 1, "the handset should be in the hunter's hand")
	var first := hud.line_text()
	check(first == phone.conversation.lines[0].text, "should start with the first line")
	for i in phone.conversation.lines.size() - 1:
		await press(&"interact")
		check(player.state_name() == &"busy", "should stay on the phone until the last line")
	check(hud.line_text() == phone.conversation.lines[-1].text, "should reach the last line")
	await press(&"interact")
	await seconds(0.5)
	check(not hud.is_open(), "the call should be over")
	check((phone.get_node("Handset") as Node3D).visible, "the handset should be back on its hook")
	check(player.animator.hand().get_child_count() == 0, "the hand should be empty")
	check(player.state_name() == &"ground", "should have control back, and the last press should not redial")
	await press(&"interact")
	check(player.state_name() == &"busy", "should be able to call again")


func test_notice_opens_and_every_button_closes_it() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	player.input_source = player.get_node("Input")
	add_scene(NOTICE, Vector3(0, 0, -1.3))
	await seconds(0.3)
	for action: StringName in [&"interact", &"jump", &"dodge", &"pause"]:
		await press(&"interact")
		check(hud.is_open() and player.state_name() == &"busy", "should be reading before pressing " + action)
		var at := player.global_position
		await press(action)
		await seconds(0.4)
		check(not hud.is_open(), action + " should close the notice")
		check(player.state_name() == &"ground", "%s: should have control back, is %s" % [action, player.state_name()])
		check(at.distance_to(player.global_position) < 0.05, action + " should only close it, not move the hunter")
		check(not get_tree().paused, action + " should not pause as well")


func test_pause_stops_the_game_and_resumes() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	player.input_source = player.get_node("Input")
	await press(&"pause")
	check(get_tree().paused and hud.is_paused(), "should be paused")
	await press(&"pause")
	check(not get_tree().paused and not hud.is_paused(), "should resume")
	await seconds(0.2)
	check(player.state_name() == &"ground", "should have control")


func test_cannot_interact_mid_air() -> void:
	add_floor()
	add_hud()
	var player := await add_player()
	add_scene(NOTICE, Vector3(0, 0, -1.3))
	await seconds(0.2)
	player.input_source.jump = true
	await frames(10)
	player.input_source.interact = true
	await frames(3)
	check(player.state_name() == &"air", "should ignore interact in the air")
