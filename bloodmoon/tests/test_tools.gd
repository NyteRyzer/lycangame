extends TestCase
## What the hunter carries, and what it does to things.

const WEREWOLF := "res://scenes/enemies/werewolf.tscn"


func _input_of(player: Player) -> ScriptedInput:
	return player.input_source as ScriptedInput


func _give(items: Dictionary[StringName, int]) -> void:
	for item in items:
		Chronicle.give(item, items[item])


func _aim_at(player: Player, at: Vector3) -> void:
	_input_of(player).aim = true
	await seconds(0.6)
	for i in 3:  # the view moves as it turns
		var to := at - player.camera.camera.global_position
		player.camera.yaw = atan2(-to.x, -to.z)
		player.camera.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await seconds(0.25)


func test_the_revolver() -> void:
	add_floor()
	var player := await add_player()
	_give({&"revolver": 1, &"rounds": 2})
	player.toolbelt.pick(&"revolver")
	var wolf := add_scene(WEREWOLF, Vector3(0, 0, -9), 180) as Enemy
	wolf.awareness.process_mode = Node.PROCESS_MODE_DISABLED
	await frames(3)
	await _aim_at(player, wolf.chest())
	check(player.state_name() == &"aim", "should be aiming, is in " + player.state_name())
	var before := wolf.health.amount
	_input_of(player).attack = true
	await frames(4)
	check(wolf.health.amount < before, "should hit what it points at")
	check(Chronicle.count(&"rounds") == 1, "should use a round")
	check(wolf.awareness.level > 0.0, "should be heard")
	_input_of(player).aim = false
	await frames(4)
	check(player.state_name() == &"ground", "letting go should end it")


func test_silver_goes_first_and_ends_it() -> void:
	add_floor()
	var player := await add_player()
	_give({&"revolver": 1, &"rounds": 2, &"silver_rounds": 9})
	player.toolbelt.pick(&"revolver")
	var wolf := add_scene(WEREWOLF, Vector3(0, 0, -30), 180) as Enemy
	await frames(3)
	for i in 6:
		wolf.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, player, 0.5, &"silver"))
	await frames(2)
	check(wolf.is_down() and wolf.ended, "silver should end it")
	await _aim_at(player, Vector3(0, 1, -20))
	_input_of(player).attack = true
	await frames(3)
	check(Chronicle.count(&"silver_rounds") == 8 and Chronicle.count(&"rounds") == 2, "silver should be loaded first")


func test_lead_does_not_keep_a_werewolf_down() -> void:
	add_floor()
	var player := await add_player(Vector3(0, 0, 30))
	var wolf := add_scene(WEREWOLF, Vector3.ZERO) as Enemy
	await frames(3)
	for i in 12:
		wolf.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, player, 0.5, &"lead"))
	await frames(2)
	check(wolf.is_down() and not wolf.ended, "should go down")
	await seconds(wolf.creature.rises_after + 2.5)
	check(not wolf.is_down(), "and get up again")


func test_wolfsbane_and_salt() -> void:
	add_floor()
	var player := await add_player()
	_give({&"wolfsbane": 1, &"salt": 1})
	var wolf := add_scene(WEREWOLF, Vector3(0, 0, -2.5)) as Enemy
	await frames(3)
	player.toolbelt.pick(&"salt")
	var full := wolf.health.amount
	check(player.toolbelt.use(), "should throw it")
	await frames(2)
	check(is_equal_approx(wolf.health.amount, full), "salt means nothing to a wolf")
	player.toolbelt.pick(&"wolfsbane")
	check(player.toolbelt.use(), "should light it")
	await frames(2)
	check(wolf.health.amount < full * 0.8 and wolf.is_staggered(), "but wolfsbane does")
	check(Chronicle.count(&"wolfsbane") == 0 and Chronicle.count(&"salt") == 0, "should be used up")


func test_a_trap_holds_it() -> void:
	add_floor()
	var player := await add_player(Vector3(0, 0, 6))
	_give({&"trap": 1})
	player.toolbelt.pick(&"trap")
	check(player.toolbelt.use(), "should set it down")
	var wolf := add_scene(WEREWOLF, Vector3(0, 0, -6), 0) as Enemy
	await seconds(1.0)
	wolf.awareness.alert(player.global_position)
	var spot := Vector3.INF
	for i in 400:
		await frames(1)
		if wolf.is_staggered():
			spot = wolf.global_position
			break
	check(spot != Vector3.INF, "should step in it")
	await seconds(3.0)
	check(wolf.is_staggered() and wolf.global_position.distance_to(spot) < 0.7, "should still be held")
	await seconds(4.0)
	check(not wolf.is_staggered() or wolf.global_position.distance_to(spot) > 0.7, "and get loose again")


func test_first_aid_and_beast_hands() -> void:
	add_floor()
	var player := await add_player()
	player.toolbelt.pick(&"bandage")
	check(not player.toolbelt.use(), "nothing to patch up")
	player.health.amount = 3.0
	check(player.toolbelt.use() and player.health.amount >= 7.9, "should help")
	Chronicle.give(&"bandage")
	player.apply_form(player.forms[1])
	player.health.amount = 3.0
	check(not player.toolbelt.use() and Chronicle.count(&"bandage") == 1, "claws can't")


func test_picking_the_next_tool() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	await frames(2)
	check(player.toolbelt.current() == &"camera", "starts with the camera")
	_input_of(player).next_tool = true
	await frames(3)
	check(player.toolbelt.current() == &"bandage", "then first aid, not " + player.toolbelt.current())
	check("First aid" in (hud.get_node("%Tool") as Label).text, "should say so on screen")


func test_a_photograph() -> void:
	add_floor()
	var player := await add_player()
	var subject := Photograph.new()
	subject.clue = &"claw_marks"
	subject.position = Vector3(1, 1.2, -4)
	add_child(subject)
	player.toolbelt.pick(&"camera")
	await _aim_at(player, Vector3(-6, 1.2, -3))
	_input_of(player).attack = true
	await frames(4)
	check(&"claw_marks" not in Chronicle.clues, "should not catch what is out of the frame")
	await seconds(1.2)
	await _aim_at(player, subject.global_position)
	_input_of(player).attack = true
	await frames(4)
	check(&"claw_marks" in Chronicle.clues, "should catch what is in it")
