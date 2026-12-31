extends TestCase
## Blows: where they land, how often, what they break, and how far the leaping ones carry.

const HYBRID := 1
const WOLF := 2

var _blows: Array[Blow] = []


## Something to hit, half a metre wide, standing at a spot.
func _add_target(at: Vector3) -> Hittable:
	var target := Hittable.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.8, 0.5)
	shape.shape = box
	target.add_child(shape)
	add_child(target)
	target.global_position = at + Vector3.UP * 0.9
	target.struck.connect(func(blow: Blow) -> void: _blows.append(blow))
	return target


func _wearing(index: int) -> Player:
	add_floor()
	var player := await add_player()
	player.apply_form(player.forms[index])
	await seconds(0.3)
	return player


func test_lands_in_front_only_and_once_per_swing() -> void:
	for index in 3:
		_blows.clear()
		var player := await _wearing(index)
		_add_target(Vector3(0, 0, -1.2))
		_add_target(Vector3(0, 0, 1.2))
		await frames(3)
		player.input_source.attack = true
		await seconds(1.2)
		check(_blows.size() == 1, "%s landed %d blows, not 1" % [player.form.display_name, _blows.size()])
		if _blows.size() == 1:
			check(_blows[0].direction.z < -0.9, "should strike forward")
		for child in get_children():
			child.free()


func test_second_press_carries_on() -> void:
	var player := await _wearing(HYBRID)
	var clips: Array[StringName] = []
	for i in 60 * 3:
		if i in [1, 18, 48]:
			player.input_source.attack = true
		await frames(1)
		var role := player.animator.current_role()
		if player.state_name() == &"attack" and (clips.is_empty() or clips[-1] != role):
			clips.append(role)
	check(clips == [&"Claw_R", &"Claw_L", &"Slam"], "played %s" % [clips])


func test_landing_a_blow_gives_instinct_back() -> void:
	var player := await _wearing(HYBRID)
	_add_target(Vector3(0, 0, -1.2))
	player.instinct.amount = 50.0
	await frames(3)
	player.input_source.attack = true
	await seconds(0.7)
	check(player.instinct.amount > 53.0, "Instinct is %.1f" % player.instinct.amount)


func test_lands_on_something_right_up_close() -> void:
	for index in 3:
		_blows.clear()
		var player := await _wearing(index)
		_add_target(Vector3(0, 0, -player.form.radius - 0.3))
		await frames(3)
		player.input_source.attack = true
		await seconds(0.8)
		check(_blows.size() == 1, "%s landed %d blows" % [player.form.display_name, _blows.size()])
		for child in get_children():
			child.free()


func test_does_not_reach_through_a_wall() -> void:
	var player := await _wearing(HYBRID)
	add_box(Vector3(4, 3, 0.1), Vector3(0, 0, -0.75))
	_add_target(Vector3(0, 0, -1.2))
	await frames(3)
	player.input_source.attack = true
	await seconds(1.0)
	check(_blows.is_empty(), "should not land")


func test_turns_toward_something_just_to_the_side() -> void:
	var player := await _wearing(0)
	_add_target(Vector3(0.7, 0, -0.9))
	await frames(3)
	player.input_source.attack = true
	await seconds(0.8)
	check(_blows.size() == 1, "should land")
	check(player.facing_direction().x > 0.4, "should have turned to it")


func test_pounce_and_leaping_slam_carry() -> void:
	for pair: Array in [[WOLF, 6.0], [HYBRID, 2.5]]:
		var player := await _wearing(pair[0])
		player.input_source.move = Vector2(0, 1)
		player.input_source.sprint = true
		await seconds(1.2)
		var from := player.global_position
		player.input_source.attack = true
		await frames(3)
		check(player.state_name() == &"attack", "should be leaping")
		while player.state_name() == &"attack":
			await frames(1)
		var far := from.distance_to(player.global_position)
		check(far > (pair[1] as float), "%s leapt %.1f m" % [player.form.display_name, far])
		for child in get_children():
			child.free()


func test_attacking_off_an_edge_falls() -> void:
	add_box(Vector3(4, 2, 4), Vector3(0, 0, 0))
	add_floor()
	var player := await add_player(Vector3(0, 2.02, -1.9))
	player.input_source.attack = true
	await seconds(1.5)
	near(player.global_position.y, 0.0, 0.05, "should have landed below")
	check(player.is_free(), "should have control")


func test_no_attacks_while_busy_or_choosing() -> void:
	var player := await _wearing(0)
	player.begin_busy(&"read")
	player.input_source.attack = true
	await frames(4)
	check(player.state_name() == &"busy", "should keep reading")
	player.end_busy()
	await seconds(0.6)
	player.choosing = true
	player.input_source.attack = true
	await frames(4)
	check(player.state_name() == &"ground", "a click in the selector is not a punch")


func test_crate_breaks_and_clears_the_way() -> void:
	add_floor()
	var crate := add_scene("res://scenes/world/breakable_crate.tscn", Vector3(0, 0, -1.3)) as Breakable
	var player := await add_player()
	for i in 2:
		check(not crate.is_broken(), "should take two punches")
		player.input_source.attack = true
		await seconds(0.8)
	check(crate.is_broken(), "should be broken")
	player.input_source.move = Vector2(0, 1)
	await seconds(2.0)
	check(player.global_position.z < -2.5, "should walk through where it stood, at %s" % player.global_position)


func test_debris_goes_away() -> void:
	add_floor()
	var crate := add_scene("res://scenes/world/breakable_crate.tscn", Vector3(0, 0, -1.3)) as Breakable
	var player := await add_player()
	crate.get_node("Hittable").struck.emit(Blow.new(5.0, Vector3.FORWARD, player))
	await seconds(0.5)
	check(find_children("*", "RigidBody3D", true, false).size() > 8, "should fly apart")
	await seconds(9.0)
	check(find_children("*", "RigidBody3D", true, false).is_empty(), "should be cleared up")


func test_boards_need_claws() -> void:
	add_floor()
	var hud := add_hud()
	for side: float in [-3, 3]:
		add_box(Vector3(4, 4, 0.3), Vector3(side, 0, -1.5))
	var boards := add_scene("res://scenes/world/breakable_boards.tscn", Vector3(0, 0, -1.5)) as Breakable
	var player := await add_player()
	for index: int in [0, WOLF]:
		player.apply_form(player.forms[index])
		player.global_position = Vector3(0, 0.02, -0.4 if index == 0 else 0.2)
		await seconds(0.3)
		for i in 5:
			player.input_source.attack = true
			await seconds(0.7)
		check(not boards.is_broken(), "should hold against the " + player.form.display_name)
		check(hud.note_text() == boards.too_tough, "should say so, said '%s'" % hud.note_text())
	player.apply_form(player.forms[HYBRID])
	player.global_position = Vector3(0, 0.02, -0.3)
	await seconds(0.3)
	for i in 2:
		player.input_source.attack = true
		await seconds(0.7)
	check(boards.is_broken(), "claws should tear it down")
	player.input_source.move = Vector2(0, 1)
	await seconds(1.5)
	check(player.global_position.z < -2.2, "the hybrid should fit through, at %s" % player.global_position)


## A press of dodge is never lost: before the blow it calls the swing off, and while the
## blow lands it waits a moment.
func test_dodging_out_of_a_swing() -> void:
	for index: int in [0, HYBRID, WOLF]:
		for target: bool in [false, true]:
			for after: float in [0.05, 0.15, 0.2, 0.25, 0.3, 0.38]:
				var player := await _wearing(index)
				if target:
					_add_target(Vector3(0, 0, -1.2))
				await frames(3)
				player.input_source.attack = true
				await seconds(after)
				if player.state_name() == &"attack":
					player.input_source.dodge = true
				else:
					after = -1.0
				var slid := false
				for i in 24:
					await frames(1)
					slid = slid or player.state_name() == &"slide"
				check(slid or after < 0.0, "%s, %.2f s into a swing%s: the dodge was lost" % [player.form.display_name, after, " that landed" if target else ""])
				for child in get_children():
					child.free()


func test_dodging_as_soon_as_the_feet_are_found_again() -> void:
	var player := await _wearing(HYBRID)
	player.change_state(&"hurt", Blow.new(3.0, Vector3.BACK, null))
	await seconds(0.25)
	player.input_source.dodge = true
	await seconds(0.3)
	check(player.state_name() == &"slide", "the dodge was lost, now %s" % player.state_name())


## Clues can be looked at in any form, but only people have hands to hold a page with.
func test_every_form_can_look_closely() -> void:
	add_floor()
	var player := await add_player()
	for form in player.forms:
		player.apply_form(form)
		player.input_source.move = Vector2(0, 1)
		await seconds(0.5)
		player.input_source.move = Vector2.ZERO
		player.begin_busy(&"read", player.global_position + Vector3(0, 0, 2))
		await seconds(0.5)
		check(player.animator.current_role() == (&"read" if form == player.forms[0] else &"idle"), "%s should stand still to look, is in %s" % [form.display_name, player.animator.current_role()])
		player.end_busy()
		await seconds(0.3)
