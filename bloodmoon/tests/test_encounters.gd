extends TestCase
## The fights the story needs: who appears, what beats them, and what is left afterwards.


func _setting(at := Vector3(0, 0, 5)) -> Player:
	Chronicle.reset()
	add_floor()
	add_hud()
	return await add_player(at)


func _person(who: String, at := Vector3.ZERO) -> Resident:
	var person := (load("res://scenes/people/%s.tscn" % who) as PackedScene).instantiate() as Resident
	person.name = "Who"
	person.position = at
	add_child(person)
	return person


func _encounter(who: String, settings: Dictionary) -> Encounter:
	var fight := Encounter.new()
	fight.enemy = load("res://scenes/enemies/%s.tscn" % who)
	for key: String in settings:
		fight.set(key, settings[key])
	add_child(fight)
	return fight


func _beat(foe: Enemy, kind := &"") -> void:
	for i in 40:
		if foe.is_down():
			return
		foe.hittable().struck.emit(Blow.new(6.0, Vector3.FORWARD, null, 1.0, kind))
		await frames(2)


func _joanna() -> Encounter:
	_person("joanna")
	return _encounter("joanna", {"condition": "case:hollow_creek=hunt !joanna_beaten", "settles": Encounter.Settles.ENDING_OR_CALMING,
			"then": "joanna_beaten", "then_ended": "joanna_dead", "brings": NodePath("../Who"), "gives_up_after": 3})


func test_joanna_waits_for_the_hunt() -> void:
	await _setting(Vector3(0, 0, 30))
	var fight := _joanna()
	await frames(5)
	check(not fight.is_on(), "should not be there before the hunt")
	Chronicle.set_case(&"hollow_creek", &"hunt")
	await frames(5)
	check(fight.is_on(), "should be there once it is on")


func test_nobody_turns_up_out_of_thin_air() -> void:
	await _setting(Vector3(0, 0, 30))
	for already_on: bool in [false, true]:
		Chronicle.reset()
		if already_on:
			Chronicle.set_case(&"hollow_creek", &"hunt")
		var fight := _encounter("joanna", {"condition": "case:hollow_creek=hunt", "already": "case:hollow_creek=hunt"})
		await frames(5)
		Chronicle.set_case(&"hollow_creek", &"hunt")
		await frames(5)
		check(fight.is_on() == already_on, "decided %s coming here: she should %sbe about" % ["before" if already_on else "after", "" if already_on else "not "])
		if fight.is_on():
			fight.foe.free()
		fight.free()


func test_wolfsbane_brings_joanna_back() -> void:
	var player := await _setting(Vector3(0, 0, 3))
	Chronicle.set_case(&"hollow_creek", &"hunt")
	var fight := _joanna()
	await frames(5)
	await _beat(fight.foe)
	await seconds(0.5)
	check(not Chronicle.has_flag(&"joanna_beaten"), "down is not enough")
	fight.foe.breathe(&"wolfsbane", player)
	await seconds(2.2)
	check(Chronicle.has_flag(&"joanna_beaten") and not Chronicle.has_flag(&"joanna_dead"), "should be herself again")
	var joanna := get_node("Who") as Resident
	check(joanna.visible and not fight.is_on(), "she should be lying where it fell")


func test_silver_kills_joanna() -> void:
	await _setting(Vector3(0, 0, 9))
	Chronicle.set_case(&"hollow_creek", &"hunt")
	var fight := _joanna()
	await frames(5)
	await _beat(fight.foe, &"silver")
	await seconds(2.2)
	check(Chronicle.has_flag(&"joanna_dead"), "silver should have been the end of it")


func test_nobody_is_stuck_without_silver() -> void:
	await _setting(Vector3(0, 0, 30))
	Chronicle.set_case(&"hollow_creek", &"hunt")
	var fight := _joanna()
	await frames(5)
	for i in 3:
		await _beat(fight.foe)
		if not fight.is_on() or Chronicle.has_flag(&"joanna_beaten"):
			break
		fight.foe._rise()
		await frames(3)
	await seconds(2.0)
	check(Chronicle.has_flag(&"joanna_beaten"), "beaten three times, she should have nothing left")


func test_the_lodger_turns_where_he_stood() -> void:
	await _setting()
	_person("carl", Vector3(3, 0, -2))
	var fight := _encounter("shifter", {"starts_on": &"carl_turns", "stands_for": NodePath("../Who"), "settles": Encounter.Settles.ENDING, "then": "shifter_dead", "gives_up_after": 3})
	await frames(5)
	check(not fight.is_on(), "should be a man until told")
	Chronicle.news.told.emit(&"carl_turns")
	await frames(3)
	check(fight.is_on() and fight.foe.global_position.distance_to(Vector3(3, 0, -2)) < 0.6, "should turn where he stood")
	check(not (get_node("Who") as Node3D).visible, "the man should be gone")
	await _beat(fight.foe, &"silver")
	await seconds(2.0)
	check(Chronicle.has_flag(&"shifter_dead"), "silver should finish it")


func test_salt_breaks_ada_up_for_a_while() -> void:
	var player := await _setting(Vector3(0, 0, 2.5))
	_person("ada")
	var fight := _encounter("ada", {"starts_on": &"ada_angry", "stands_for": NodePath("../Who"), "then": "", "returns_after": 1.0})
	await frames(5)
	Chronicle.news.told.emit(&"ada_angry")
	await frames(5)
	await _strike_with(fight.foe, &"")
	await _strike_with(fight.foe, &"silver")
	check(not fight.foe.is_down() and fight.foe.health.share() == 1.0, "fists and silver should go through her")
	fight.foe.breathe(&"salt", player)
	fight.foe.breathe(&"salt", player)
	fight.foe.breathe(&"salt", player)
	await seconds(2.0)
	check(not fight.is_on(), "salt should break her up")
	await seconds(1.4)
	check((get_node("Who") as Node3D).visible, "she should be back at the mast")


func _strike_with(foe: Enemy, kind: StringName) -> void:
	for i in 4:
		foe.hittable().struck.emit(Blow.new(5.0, Vector3.FORWARD, null, 1.0, kind))
		await frames(2)


func test_a_patrol_shoots_and_can_be_dodged() -> void:
	var player := await _setting(Vector3(0, 0, 9))
	var agent := add_scene("res://scenes/enemies/agent.tscn", Vector3.ZERO) as Enemy
	var shots := [0]
	agent.shot.connect(func(_at: Vector3) -> void: shots[0] += 1)
	await seconds(6.0)
	check(shots[0] > 0, "should have fired")
	check(player.health.amount < Health.FULL, "standing still should hurt")
	player.health.amount = Health.FULL
	for i in 60 * 6:  # and running across the line of fire
		player.input_source.move = Vector2(1 if i / 90 % 2 == 0 else -1, 0)
		player.input_source.sprint = true
		await frames(1)
	check(player.health.amount > 0.0, "running should be survivable, left with %.1f" % player.health.amount)


func test_mercer_goes_down_on_his_knees() -> void:
	await _setting(Vector3(0, 0, 12))
	_person("mercer")
	var fight := _encounter("mercer", {"starts_on": &"mercer_turns", "stands_for": NodePath("../Who"), "then": "mercer_beaten", "brings": NodePath("../Who")})
	Chronicle.news.told.emit(&"mercer_turns")
	await frames(5)
	check(fight.is_on(), "should have turned")
	await _beat(fight.foe)
	await seconds(2.2)
	var mercer := get_node("Who") as Resident
	check(Chronicle.has_flag(&"mercer_beaten") and mercer.visible, "should be a man again, and there to talk to")
	check(mercer.get("_playing") == &"Kneel", "should be kneeling, is %s" % mercer.get("_playing"))
