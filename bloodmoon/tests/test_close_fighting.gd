extends TestCase
## Guarding, slamming, grabbing and striking from behind, and what the human hits with.

const WATCHMAN := "res://scenes/enemies/watchman.tscn"
const WEREWOLF := "res://scenes/enemies/werewolf.tscn"
const HYBRID := 1
const WOLF := 2


func _hunter(as_form := 0) -> Player:
	add_floor()
	var player := await add_player()
	if as_form:
		player.apply_form(player.forms[as_form])
	await frames(3)
	return player


## Somebody who stands there and takes no notice.
func _foe(path: String, at: Vector3, turn := 180.0) -> Enemy:
	var foe := add_scene(path, at, turn) as Enemy
	foe.awareness.process_mode = Node.PROCESS_MODE_DISABLED
	foe.awareness.set_script(load("res://tests/helpers/unaware.gd"))
	return foe


func _blow(power: float, way: Vector3, from: Node3D = null) -> Blow:
	return Blow.new(power, way, from)


# ------------------------------------------------------------------- guard

func test_a_beast_guards_where_a_person_aims() -> void:
	for which: int in [HYBRID, WOLF]:
		var player := await _hunter(which)
		player.input_source.aim = true
		await frames(4)
		check(player.state_name() == &"guard", "holding aim as form %d should guard, is in %s" % [which, player.state_name()])
		player.input_source.aim = false
		await frames(3)
		check(player.state_name() == &"ground", "letting go should end it")
		player.free()


func test_guarding_stops_most_of_a_blow_from_the_front() -> void:
	var player := await _hunter(HYBRID)
	var open := 0.0
	for guarding: bool in [false, true]:
		player.health.amount = 10.0
		player.instinct.amount = 80.0
		player.input_source.aim = guarding
		await frames(6)
		var instinct := player.instinct.amount
		player.hittable().struck.emit(_blow(4.0, -player.facing_direction()))
		await frames(1)
		var took := 10.0 - player.health.amount
		if guarding:
			check(took < open * 0.45 and took > 0.0, "most should be stopped: %.2f against %.2f" % [took, open])
			check(player.state_name() == &"guard", "should hold its ground, is in " + player.state_name())
			check(player.instinct.amount < instinct - 3.0, "should cost Instinct")
		else:
			open = took
			await seconds(1.0)


func test_guarding_does_nothing_for_the_back() -> void:
	var player := await _hunter(HYBRID)
	player.input_source.aim = true
	await frames(6)
	player.hittable().struck.emit(_blow(4.0, player.facing_direction()))
	await frames(1)
	near(10.0 - player.health.amount, 4.0 * player.form.softness, 0.05, "from behind it should all get through")


func test_no_guard_without_instinct() -> void:
	var player := await _hunter(HYBRID)
	player.input_source.aim = true
	await frames(4)
	player.instinct.amount = 2.0
	player.hittable().struck.emit(_blow(4.0, -player.facing_direction()))
	await frames(3)
	check(player.state_name() != &"guard", "should be broken through")


# -------------------------------------------------------------------- slam

func test_a_slam_reaches_all_around() -> void:
	for which: int in [HYBRID, WOLF]:
		var player := await _hunter(which)
		var foes: Array[Enemy] = []
		for at: Vector3 in [Vector3(0, 0, -1.7), Vector3(1.7, 0, 0), Vector3(0, 0, 1.7)]:
			foes.append(_foe(WATCHMAN, at))
		var far := _foe(WATCHMAN, Vector3(-6, 0, 0))
		await frames(3)
		var instinct := player.instinct.amount
		player.input_source.use_tool = true
		await seconds(1.2)
		for foe in foes:
			check(foe.health.share() < 1.0, "form %d should hit the one at %s" % [which, foe.home])
		check(far.health.share() == 1.0, "but not one 6 m off")
		check(player.instinct.amount < instinct - 8.0, "it should cost Instinct")
		for child in get_children():
			child.free()


func test_no_slam_when_tired() -> void:
	var player := await _hunter(HYBRID)
	player.instinct.amount = 5.0
	var said: Array[StringName] = []
	player.refused.connect(func(why: StringName) -> void: said.append(why))
	player.input_source.use_tool = true
	await frames(4)
	check(player.state_name() == &"ground", "should not start")
	check(&"tired" in said, "and should say why")


func test_a_howl_sends_people_running() -> void:
	var player := await _hunter(WOLF)
	var foe := add_scene(WATCHMAN, Vector3(0, 0, -5)) as Enemy
	await frames(3)
	foe.awareness.alert(player.global_position)
	await frames(5)
	player.input_source.use_tool = true
	await seconds(0.9)
	check(foe.mood == Enemy.FLEEING, "should run, is " + foe.mood)


# -------------------------------------------------------------------- grab

func test_a_man_is_thrown_and_hits_the_next() -> void:
	var player := await _hunter(HYBRID)
	var foe := _foe(WATCHMAN, Vector3(0, 0, -1.3))
	var other := _foe(WATCHMAN, Vector3(0, 0, -5.0))
	await frames(3)
	player.input_source.next_tool = true
	await frames(6)
	check(player.state_name() == &"grab", "should have hold of him, is in " + player.state_name())
	await seconds(2.0)
	check(foe.health.share() < 1.0, "should be hurt")
	check(foe.global_position.z < -3.0, "should have been thrown, is at %.1f" % foe.global_position.z)
	check(other.health.share() < 1.0, "and should have hit the other")
	check(player.state_name() == &"ground", "then the hunter is free again")


func test_the_wolf_shakes_what_it_holds() -> void:
	var player := await _hunter(WOLF)
	var foe := _foe(WATCHMAN, Vector3(0, 0, -1.6))
	await frames(3)
	var blows := [0]
	foe.health.struck.connect(func(_b: Blow, _s: bool) -> void: blows[0] += 1)
	player.input_source.next_tool = true
	await seconds(1.6)
	check(blows[0] >= 3 or foe.is_down(), "should be hurt again and again, was %d times" % blows[0])


func _thrown_at_a_wall(as_form: int, gap: float) -> void:
	var player := await _hunter(as_form)
	var foe := _foe(WATCHMAN, Vector3(0, 0, -1.1))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(8, 4, 0.1)
	wall.add_child(shape)
	add_child(wall)
	wall.global_position = Vector3(0, 2, -1.1 - gap)
	await frames(3)
	player.input_source.next_tool = true
	await frames(12)
	check(player.state_name() == &"grab", "should have hold of him, is in " + player.state_name())
	var farthest := 0.0
	for i in 150:
		await frames(1)
		farthest = minf(farthest, foe.global_position.z)
	check(farthest > wall.global_position.z, "%.2f from the wall: should stay on this side, got to %.2f of %.2f" % [gap, farthest, wall.global_position.z])


func test_nobody_is_thrown_through_a_wall_close_behind() -> void:
	await _thrown_at_a_wall(HYBRID, 0.45)


func test_nobody_is_thrown_through_a_wall_farther_behind() -> void:
	await _thrown_at_a_wall(HYBRID, 0.8)


func test_nobody_is_shaken_through_a_wall() -> void:
	await _thrown_at_a_wall(WOLF, 0.45)


func test_nobody_is_swung_through_a_wall() -> void:
	await _swung_at_a_wall(HYBRID)


func test_nobody_is_dragged_through_a_wall() -> void:
	await _swung_at_a_wall(WOLF)


func _swung_at_a_wall(as_form: int) -> void:
	var player := await _hunter(as_form)
	var foe := _foe(WATCHMAN, Vector3(0, 0, -1.1))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.1, 4, 8)
	wall.add_child(shape)
	add_child(wall)
	wall.global_position = Vector3(0.6, 2, 0)
	await frames(3)
	player.input_source.next_tool = true
	await frames(12)
	check(player.state_name() == &"grab", "should have hold of him, is in " + player.state_name())
	player.input_source.move = Vector2(1, 0)
	var farthest := 0.0
	for i in 150:
		await frames(1)
		farthest = maxf(farthest, foe.global_position.x)
	check(farthest < 0.6, "should stay on this side, got to %.2f of 0.6" % farthest)


func test_something_strong_has_to_be_worn_down_first() -> void:
	var player := await _hunter(HYBRID)
	var foe := _foe(WEREWOLF, Vector3(0, 0, -1.4))
	await frames(3)
	player.input_source.next_tool = true
	await seconds(1.0)
	near(foe.health.share(), 1.0, 0.001, "should shrug it off")
	foe.health.amount = foe.health.full * 0.4
	player.input_source.next_tool = true
	await seconds(2.0)
	check(foe.health.share() < 0.4, "worn down, it can be thrown")


func test_grabbing_at_nothing_is_soon_over() -> void:
	var player := await _hunter(HYBRID)
	player.input_source.next_tool = true
	await seconds(0.9)
	check(player.state_name() == &"ground", "is in " + player.state_name())


func test_a_guard_put_up_just_in_time_throws_them_off() -> void:
	var player := await _hunter(HYBRID)
	var foe := _foe(WEREWOLF, Vector3(0, 0, -1.6), 0.0)
	await frames(3)
	player.input_source.aim = true
	await frames(4)
	player.hittable().struck.emit(_blow(2.0, -player.facing_direction(), foe))
	await frames(2)
	check(foe.is_staggered(), "should be off balance")
	check(foe.can_be_held(), "and there for the taking")


func test_beaten_while_holding_somebody_lets_them_go() -> void:
	var player := await _hunter(HYBRID)
	var foe := _foe(WATCHMAN, Vector3(0, 0, -1.3))
	await frames(3)
	player.input_source.next_tool = true
	await frames(16)
	check(foe.is_held(), "should have hold")
	player.hittable().struck.emit(_blow(80.0, Vector3.BACK))
	await seconds(1.5)
	check(not foe.is_held() and foe.is_on_floor(), "should be let go")


# ------------------------------------------------------------- from behind

func test_a_blow_from_behind_counts_for_more() -> void:
	var hurt: Array[float] = []
	for unseen: bool in [false, true]:
		var player := await _hunter(HYBRID)
		var foe := add_scene(WEREWOLF, Vector3(0, 0, -1.6), 180.0) as Enemy
		await frames(1)
		if not unseen:
			foe.awareness.alert(player.global_position)
		player.input_source.attack = true
		await seconds(0.5)
		hurt.append(foe.health.full - foe.health.amount)
		for child in get_children():
			child.free()
	check(hurt[1] > hurt[0] * 2.5, "unseen it should count for far more: %.1f against %.1f" % [hurt[1], hurt[0]])


func test_a_person_can_take_a_guard_down_quietly() -> void:
	var player := await _hunter()
	var foe := add_scene("res://scenes/enemies/agent.tscn", Vector3(0, 0, -1.1), 180.0) as Enemy
	var far := add_scene("res://scenes/enemies/agent.tscn", Vector3(0, 0, -10), 180.0) as Enemy
	await frames(2)
	player.input_source.attack = true
	await seconds(0.6)
	check(foe.is_down(), "should go down at once")
	check(far.mood == Enemy.CALM, "and the other should not hear")


# ----------------------------------------------------------- human weapons

func _with(tool: StringName, more: Dictionary[StringName, int] = {}) -> Player:
	var player := await _hunter()
	Chronicle.give(tool)
	for item in more:
		Chronicle.give(item, more[item])
	player.toolbelt.pick(tool)
	await frames(3)
	return player


func test_the_hatchet_is_iron_and_hits_harder_than_a_fist() -> void:
	var player := await _with(&"hatchet")
	var foe := _foe(WEREWOLF, Vector3(0, 0, -1.3), 0.0)
	await frames(2)
	foe.awareness.level = 1.0
	var kinds: Array[StringName] = []
	foe.hittable().struck.connect(func(blow: Blow) -> void: kinds.append(blow.kind))
	player.input_source.attack = true
	await seconds(1.1)
	check(kinds == ([&"iron"] as Array[StringName]), "should land once, as iron: %s" % str(kinds))
	check(foe.health.full - foe.health.amount > 1.8 * foe.health.softness, "should be harder than a punch")


func test_the_shotgun_is_for_close_by() -> void:
	var took: Array[float] = []
	for away: float in [3.0, 14.0]:
		var player := await _with(&"shotgun", {&"shells": 2})
		var foe := _foe(WEREWOLF, Vector3(0, 0, -away), 0.0)
		foe.awareness.level = 1.0
		await frames(3)
		player.input_source.aim = true
		await seconds(0.6)
		for i in 3:
			var to := foe.chest() - player.camera.camera.global_position
			player.camera.yaw = atan2(-to.x, -to.z)
			player.camera.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			await seconds(0.25)
		player.input_source.attack = true
		await frames(4)
		took.append(foe.health.full - foe.health.amount)
		check(Chronicle.count(&"shells") == 1, "should use one shell")
		for child in get_children():
			child.free()
		Chronicle.reset()
	check(took[0] > 5.0, "close by it should do a lot: %.1f" % took[0])
	check(took[1] < took[0] * 0.5, "and far off much less: %.1f" % took[1])


func test_a_stake_ends_what_lies_there() -> void:
	var player := await _with(&"stake", {&"stake": 1})
	var foe := _foe("res://scenes/enemies/night_worker.tscn", Vector3(0, 0, -1.2), 0.0)
	await frames(3)
	foe.hittable().struck.emit(Blow.new(60.0, Vector3.FORWARD, player))
	await frames(3)
	check(foe.is_down() and not foe.ended, "should be down, for now")
	player.input_source.attack = true
	await seconds(1.0)
	check(foe.ended, "the stake should end it")
	check(Chronicle.count(&"stake") == 1, "and stay there: %d left" % Chronicle.count(&"stake"))


func test_without_a_stake_it_gets_up_again() -> void:
	await _hunter()
	var foe := _foe("res://scenes/enemies/night_worker.tscn", Vector3(0, 0, -8), 0.0)
	await frames(3)
	foe.hittable().struck.emit(Blow.new(60.0, Vector3.FORWARD, null, 1.0, &"silver"))
	await seconds(foe.creature.rises_after + 1.0)
	check(not foe.is_down(), "silver does not keep it down")


func test_it_heals_with_what_it_takes() -> void:
	var player := await _hunter()
	var foe := add_scene("res://scenes/enemies/night_worker.tscn", Vector3(0, 0, -2.0)) as Enemy
	await frames(3)
	foe.health.amount = 4.0
	foe.awareness.alert(player.global_position)
	for i in 600:
		if player.health.amount < Health.FULL:
			break
		await frames(1)
	check(player.health.amount < Health.FULL, "should land a blow")
	await frames(2)
	check(foe.health.amount > 4.0, "and be the better for it: %.1f" % foe.health.amount)
