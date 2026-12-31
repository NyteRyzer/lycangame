extends TestCase
## Being hit: how much gets through, what staggers, what heals, and falling.

const HUMAN := 0
const HYBRID := 1


func _hit(player: Player, power: float, weight := 1.0) -> void:
	(player.get_node("Hittable") as Hittable).struck.emit(Blow.new(power, Vector3.BACK, self_as_foe(), weight))


var _foe: Node3D


func self_as_foe() -> Node3D:
	if _foe == null:
		_foe = Node3D.new()
		add_child(_foe)
		_foe.position = Vector3(0, 0, -1)
	return _foe


func _hunter(form := HUMAN) -> Player:
	add_floor()
	var player := await add_player()
	player.apply_form(player.forms[form])
	await seconds(0.2)
	return player


func test_beasts_take_less_than_people() -> void:
	var left: Array[float] = []
	for form in 3:
		var player := await _hunter(form)
		_hit(player, 2.0)
		left.append(player.health.amount)
		for child in get_children():
			child.free()
		_foe = null
	near(left[0], 8.0, 0.01, "a human takes all of it")
	check(left[1] > left[0] + 0.5 and left[2] > left[0] + 0.5, "beasts should take less: %s" % [left])


func test_a_heavy_blow_staggers_and_pushes() -> void:
	var player := await _hunter()
	_hit(player, 2.5)
	await frames(2)
	check(player.state_name() == &"hurt", "should stagger, is %s" % player.state_name())
	await seconds(0.7)
	check(player.is_free(), "should recover")
	check(player.global_position.z > 0.25, "should be pushed away, is at %.2f" % player.global_position.z)


func test_cannot_be_staggered_again_at_once() -> void:
	var player := await _hunter()
	_hit(player, 2.5)
	await seconds(0.7)
	_hit(player, 2.5)
	await frames(2)
	check(player.state_name() != &"hurt", "should have a moment to answer")
	near(player.health.amount, 5.0, 0.2, "but it still hurts")


func test_a_light_blow_does_not_stop_a_beast() -> void:
	var player := await _hunter(HYBRID)
	player.input_source.attack = true
	await frames(3)
	_hit(player, 1.0)
	await frames(2)
	check(player.state_name() == &"attack", "should carry on, is %s" % player.state_name())


func test_sliding_goes_through_a_blow() -> void:
	var player := await _hunter()
	player.input_source.move = Vector2(0, 1)
	player.input_source.dodge = true
	await frames(6)
	check(player.state_name() == &"slide", "should slide")
	_hit(player, 3.0)
	near(player.health.amount, Health.FULL, 0.01, "should miss")


func test_beasts_heal_quickly_and_people_slowly() -> void:
	var back: Array[float] = []
	for form: int in [HUMAN, HYBRID]:
		var player := await _hunter(form)
		player.health.amount = 4.0
		_hit(player, 0.1)
		var start := player.health.amount
		await seconds(1.0)
		near(player.health.amount, start, 0.05, "should not heal while being hit")
		await seconds(7.0)
		back.append(player.health.amount - start)
		for child in get_children():
			child.free()
		_foe = null
	check(back[0] > 0.2, "a human heals a little: %.2f" % back[0])
	check(back[1] > back[0] * 2.0, "a hybrid heals faster: %.2f and %.2f" % [back[1], back[0]])


func test_changing_form_keeps_wounds() -> void:
	var player := await _hunter()
	player.health.amount = 5.0
	player.apply_form(player.forms[HYBRID])
	near(player.health.amount, 5.0, 0.01, "health carries over")


func test_falls_when_health_runs_out_and_stays_down() -> void:
	var player := await _hunter()
	var fell := [0]
	player.fell.connect(func() -> void: fell[0] += 1)
	for i in 5:
		_hit(player, 3.0)
	await seconds(0.3)
	check(player.state_name() == &"down", "should fall, is %s" % player.state_name())
	check(fell[0] == 1, "should fall once, fell %d times" % fell[0])
	player.input_source.jump = true
	player.input_source.form = HYBRID
	await seconds(1.0)
	check(player.state_name() == &"down" and player.is_human(), "should stay down")


func test_a_blow_puts_the_phone_down() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	var phone := add_scene("res://scenes/interactables/flip_phone.tscn", Vector3(0, 0.8, -0.8))
	await frames(5)
	(phone.get_node("Interactable") as Interactable).interact(player)
	await seconds(0.3)
	check(hud.is_open(), "should be listening")
	_hit(player, 3.0)
	await seconds(0.8)
	check(not hud.is_open(), "should stop listening")
	check(player.is_free(), "should be free, is %s" % player.state_name())
