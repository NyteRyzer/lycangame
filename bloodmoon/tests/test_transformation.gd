extends TestCase
## The change itself: slow and heavy when there is time, quick in a fight, and nothing left
## over afterwards.

const HUMAN := 0
const HYBRID := 1


func _add_foe(at: Vector3) -> Enemy:
	return add_scene("res://scenes/enemies/watchman.tscn", at) as Enemy


## Seconds from asking to being something else.
func _time_to_change(player: Player, index: int) -> float:
	player.input_source.form = index
	for i in 60 * 4:
		await frames(1)
		if player.form == player.forms[index]:
			return i / 60.0
	return INF


func test_takes_its_time_when_nobody_is_near() -> void:
	add_floor()
	var player := await add_player()
	near(await _time_to_change(player, HYBRID), ChangeState.LONG, 0.15, "time to change")


func test_is_quicker_in_a_fight() -> void:
	add_floor()
	var player := await add_player()
	var foe := _add_foe(Vector3(0, 0, -7))
	await frames(3)
	foe.awareness.alert(player.global_position)
	await frames(10)
	check(foe.is_hunting(), "should be hunted")
	near(await _time_to_change(player, HYBRID), ChangeState.SHORT, 0.15, "time to change")


func test_throws_back_whoever_is_close() -> void:
	add_floor()
	var player := await add_player()
	var close := _add_foe(Vector3(0, 0, -2.0))
	var far := _add_foe(Vector3(9, 0, 0))
	await _time_to_change(player, HYBRID)
	await frames(3)
	check(close.is_staggered() or close.is_down(), "the close one should be thrown back")
	check(not far.is_staggered(), "the far one should not")
	check(close.health.share() > 0.8, "should hardly hurt")


func test_turning_back_is_quiet() -> void:
	add_floor()
	var player := await add_player()
	player.apply_form(player.forms[HYBRID])
	var close := _add_foe(Vector3(0, 0, -2.4))
	close.process_mode = Node.PROCESS_MODE_DISABLED
	await _time_to_change(player, HUMAN)
	await frames(3)
	near(close.health.share(), 1.0, 0.001, "health of somebody near")
	near(Engine.time_scale, 1.0, 0.001, "time")


func test_leaves_nothing_behind() -> void:
	add_floor()
	var player := await add_player()
	var distance := player.camera.reach()
	await _time_to_change(player, HYBRID)
	await seconds(3.0)
	near(Engine.time_scale, 1.0, 0.001, "time")
	near(player.camera.strain, 0.0, 0.001, "camera")
	var body := player.get_node("Model").get_child(0)
	var coat := body as FurCoat
	near(coat.growth, 1.0, 0.001, "fur")
	near(BodyStrain.of(body).amount, 0.0, 0.001, "limbs")
	await _time_to_change(player, HUMAN)
	await seconds(3.0)
	near(player.camera.reach(), distance, 0.2, "camera distance")


func test_being_put_out_of_it_lets_time_go() -> void:
	add_floor()
	var player := await add_player()
	await _time_to_change(player, HYBRID)
	player.queue_free()
	await frames(3)
	near(Engine.time_scale, 1.0, 0.001, "time after the map is left")


func test_clothes_tear_before_the_body_goes() -> void:
	add_floor()
	var player := await add_player()
	player.input_source.form = HYBRID
	await seconds(ChangeState.LONG * 0.8)
	var body := player.get_node("Model").get_child(0)
	check(Tearing.of(body) > 0.3, "torn by %.2f" % Tearing.of(body))
	check(BodyStrain.of(body).amount > 0.4, "strained by %.2f" % BodyStrain.of(body).amount)


func test_two_reasons_to_slow_time_do_not_fight() -> void:
	TimeFlow.slow(&"a", 0.3)
	TimeFlow.slow(&"b", 0.6)
	near(Engine.time_scale, 0.3, 0.001, "the slower one counts")
	TimeFlow.let_go(&"a")
	near(Engine.time_scale, 0.6, 0.001, "the other one still holds")
	TimeFlow.let_go(&"b")
	near(Engine.time_scale, 1.0, 0.001, "back to normal")
