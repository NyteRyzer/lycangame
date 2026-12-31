extends TestCase
## Changing form: what it costs, where it is possible, and what each form may use.

const HUMAN := 0
const HYBRID := 1
const WOLF := 2
## Long enough for a whole change.
const CHANGE_TIME := 3.0


func _change(player: Player, index: int) -> void:
	player.input_source.form = index
	await seconds(CHANGE_TIME)


func _is(player: Player, index: int) -> bool:
	return player.form == player.forms[index]


func test_each_form_has_its_own_body_and_pace() -> void:
	add_floor()
	var player := await add_player()
	var sprints: Array[float] = []
	for index: int in [HUMAN, HYBRID, WOLF]:
		if index != HUMAN:
			await _change(player, index)
		check(_is(player, index), "should be form %d" % index)
		var form := player.forms[index]
		near((player.get_node("Shape").shape as CylinderShape3D).height, form.stand_height, 0.01, form.display_name + " height")
		player.input_source.move = Vector2(0, 1)
		player.input_source.sprint = true
		await seconds(1.2)
		near(player.horizontal_speed(), form.sprint_speed, 0.1, form.display_name + " sprint")
		sprints.append(player.horizontal_speed())
		player.input_source.move = Vector2.ZERO
		await seconds(0.8)
	check(sprints[HUMAN] < sprints[HYBRID] and sprints[HYBRID] < sprints[WOLF], "each form should be faster than the last")


func test_every_role_has_a_clip_in_every_form() -> void:
	add_floor()
	var player := await add_player()
	var shared: Array[StringName] = [&"idle", &"walk", &"sprint", &"jump", &"air", &"land", &"slide_start", &"slide", &"slide_exit",
			&"climb", &"change_out", &"change_in"]
	for form in player.forms:
		player.apply_form(form)
		for role in shared:
			check(player.animator.has_role(role), "%s has no %s" % [form.display_name, role])
		for attack: AttackConfig in form.attacks + ([form.running_attack] if form.running_attack else []):
			check(player.animator.length_of(attack.clip) > 0.0, "%s has no clip %s" % [form.display_name, attack.clip])


func test_changing_costs_once_and_only_when_it_happens() -> void:
	add_floor()
	var player := await add_player()
	var cost := player.forms[HYBRID].instinct_cost
	player.input_source.form = HYBRID
	await seconds(0.3)
	check(_is(player, HUMAN) and player.state_name() == &"change", "should be on the way")
	near(player.instinct.amount, 100.0, 0.01, "nothing should be paid yet")
	await seconds(ChangeState.LONG - 0.1)
	check(_is(player, HYBRID), "should have changed")
	near(player.instinct.amount, 100.0 - cost, 1.0, "Instinct after changing")
	await seconds(0.9)  # still getting up; the next press waits its turn
	await _change(player, HUMAN)
	check(_is(player, HUMAN), "should be human again")
	check(player.instinct.amount > 100.0 - cost - 3.0, "turning back should be free")


func test_human_rest_brings_instinct_back() -> void:
	add_floor()
	var player := await add_player()
	player.instinct.amount = 40.0
	await seconds(2.0)
	near(player.instinct.amount, 40.0 - player.form.instinct_drain * 2.0, 0.5, "Instinct after resting")


func test_turns_back_when_instinct_runs_out() -> void:
	add_floor()
	var player := await add_player()
	await _change(player, WOLF)
	player.instinct.amount = 0.5
	await seconds(3.5)
	check(_is(player, HUMAN), "should be human again")
	check(player.is_free(), "should have control")


func test_running_out_in_the_air_waits_for_the_ground() -> void:
	add_floor()
	var player := await add_player()
	await _change(player, HYBRID)
	player.input_source.jump = true
	await seconds(0.2)
	player.instinct.amount = 0.0
	await frames(5)
	check(player.state_name() == &"air", "should still be jumping")
	await seconds(3.0)
	check(_is(player, HUMAN), "should turn back after landing")


func test_asked_for_in_the_middle_of_a_blow_it_happens_after() -> void:
	add_floor()
	var player := await add_player()
	await _change(player, WOLF)
	player.input_source.attack = true
	await seconds(0.1)
	check(player.state_name() == &"attack", "should be in the middle of a blow, is in %s" % player.state_name())
	player.input_source.form = HUMAN
	for i in 180:
		if player.state_name() == &"change":
			break
		await frames(1)
	check(player.state_name() == &"change", "should turn human once the blow is over")
	await seconds(CHANGE_TIME)
	check(_is(player, HUMAN), "should be human")


func test_too_tired_to_change() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	player.instinct.amount = 5.0
	player.input_source.form = WOLF
	await seconds(0.3)
	check(hud.note_text() == "Not enough Instinct", "should say why, said '%s'" % hud.note_text())
	await seconds(1.0)
	check(_is(player, HUMAN), "should not change")


func test_steps_away_from_a_wall_to_make_room() -> void:
	add_floor()
	add_box(Vector3(6, 4, 0.3), Vector3(0, 0, -0.5))  # face at z = -0.35, tight against the hunter
	var player := await add_player()
	await _change(player, HYBRID)
	check(_is(player, HYBRID), "should have changed")
	check(player.global_position.z > 0.05, "should have shifted off the wall, at %s" % player.global_position)
	check(player.global_position.length() < 0.7, "should not have gone far")


func test_does_not_shift_through_a_thin_wall() -> void:
	add_floor()
	add_box(Vector3(6, 4, 0.04), Vector3(0, 0, -0.33))
	add_box(Vector3(6, 4, 0.3), Vector3(0, 0, 0.5))  # pinned from behind too
	var player := await add_player()
	await _change(player, HYBRID)
	check(_is(player, HUMAN), "a gap 0.65 m wide should be too tight for the hybrid")
	check(player.global_position.z > -0.3, "should be on the same side of the wall")


func test_no_change_under_a_low_ceiling() -> void:
	add_floor()
	add_box(Vector3(6, 1, 6), Vector3(0, 1.9, 0))
	var hud := add_hud()
	var player := await add_player()
	player.input_source.form = HYBRID
	await seconds(0.5)
	check(hud.note_text() == "Not enough room to change", "should say why, said '%s'" % hud.note_text())
	await seconds(1.0)
	check(_is(player, HUMAN), "the hybrid should not fit under 1.9 m")
	await _change(player, WOLF)
	check(_is(player, WOLF), "the wolf should")


func test_turned_back_somewhere_low_ends_up_crawling() -> void:
	add_floor()
	add_box(Vector3(8, 1, 8), Vector3(0, 1.5, 0))
	var player := await add_player(Vector3(0, 0, 6))
	await _change(player, WOLF)
	player.global_position = Vector3(0, 0.02, 0)
	await seconds(0.3)
	player.instinct.amount = 0.0
	await seconds(3.0)
	check(_is(player, HUMAN), "should be human")
	check(player.is_low(), "should be down low, 1.5 m is too low to stand")
	check(player.state_name() == &"slide", "should be crawling, is %s" % player.state_name())
	player.input_source.move = Vector2(0, -1)
	await seconds(6.0)
	check(not player.is_low(), "should stand once out from under it")


func test_no_change_while_reading() -> void:
	add_floor()
	add_hud()
	var player := await add_player()
	player.begin_busy(&"read")
	await _change(player, WOLF)
	check(_is(player, HUMAN), "should not change")
	player.end_busy()
	await seconds(1.0)
	check(_is(player, HUMAN), "should not change afterwards either")


func test_who_can_use_what() -> void:
	add_floor()
	var hud := add_hud()
	add_scene("res://scenes/interactables/notice_board.tscn", Vector3(0, 0, -1.3))
	var door := add_scene("res://scenes/interactables/door.tscn", Vector3(20, 0, -1.3)) as Door
	var player := await add_player()
	await seconds(0.3)
	check(hud.prompt_text() == "[E] Read notice", "human prompt is '%s'" % hud.prompt_text())
	for index: int in [HYBRID, WOLF]:
		player.instinct.amount = 100.0
		await _change(player, index)
		player.global_position = Vector3(0, 0.02, 0.1)
		player.facing = PI
		await seconds(0.3)
		check(hud.prompt_text() == "Read notice: needs human hands", "prompt is '%s'" % hud.prompt_text())
		player.input_source.interact = true
		await frames(4)
		check(not hud.is_open(), "should not be able to read it")
	player.global_position = Vector3(20, 0.02, 0.1)
	player.input_source.interact = true
	await seconds(1.0)
	check(door.is_shut(), "a paw should not open a door")
	player.instinct.amount = 100.0
	await _change(player, HYBRID)
	player.global_position = Vector3(20, 0.02, 0.1)
	player.facing = PI
	await seconds(0.3)
	player.input_source.interact = true
	await seconds(1.0)
	check(not door.is_shut(), "claws should")


func test_selector_slows_time_and_changes_on_release() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	await _hold(&"form_wheel", true)
	check(hud.wheel().is_open(), "should open")
	check(Engine.time_scale < 0.5, "should slow the world")
	var yaw := player.camera.yaw
	_nudge(Vector2(200, 0))
	await frames(2)
	check(hud.wheel().picked() == WOLF, "right should pick the wolf, picked %d" % hud.wheel().picked())
	near(player.camera.yaw, yaw, 0.0001, "the view should hold still")
	await _hold(&"form_wheel", false)
	check(is_equal_approx(Engine.time_scale, 1.0), "time should run again")
	await seconds(CHANGE_TIME)
	check(_is(player, WOLF), "should have changed")


func test_selector_let_go_without_choosing() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	await _hold(&"form_wheel", true)
	await _hold(&"form_wheel", false)
	await seconds(1.0)
	check(_is(player, HUMAN) and not hud.wheel().is_open(), "nothing should happen")
	await _hold(&"form_wheel", true)
	hud.set_paused(true)
	check(is_equal_approx(Engine.time_scale, 1.0), "pausing should close it")
	hud.set_paused(false)


func test_wolf_keeps_its_nose_out_of_walls() -> void:
	add_floor()
	add_box(Vector3(6, 4, 0.3), Vector3(0, 0, -4))
	var player := await add_player()
	await _change(player, WOLF)
	player.input_source.move = Vector2(0, 1)
	await seconds(3.0)
	var nose := player.global_position + (player.get_node("Model") as Node3D).position + player.facing_direction() * player.form.nose
	check(nose.z > -3.9, "nose should stop near the wall face at -3.85, is at %.2f" % nose.z)


func _hold(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)


func _nudge(motion: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = motion
	event.screen_relative = motion
	Input.parse_input_event(event)
