extends TestCase
## The hunter's hold on the beast.


func test_it_wears_and_comes_back() -> void:
	add_floor()
	var player := await add_player()
	player.affliction.wear(40.0)
	near(Chronicle.control, 60.0, 0.5, "should wear")
	await seconds(5.0)
	check(Chronicle.control > 66.0, "should come back at rest: %.1f" % Chronicle.control)
	Chronicle.infection = Chronicle.NEARLY_GONE
	Chronicle.control = 100.0
	player.affliction.wear(40.0)
	near(Chronicle.control, 24.0, 0.5, "should wear faster further along")


func test_at_nothing_the_beast_takes_over() -> void:
	add_floor()
	var player := await add_player()
	player.instinct.amount = 5.0  # not even that stops it
	player.affliction.wear(200.0)
	await seconds(2.5)
	check(not player.is_human(), "should have changed by itself")
	check(player.request_form(player.forms[0]) != &"", "and not let go")
	for i in 900:
		await frames(1)
		if not player.affliction.is_lost:
			break
	check(not player.affliction.is_lost and Chronicle.control >= Affliction.CALM_AT, "should calm down in the end")
	await seconds(0.5)
	check(player.request_form(player.forms[0]) == &"", "and then let go")


func test_suppressant() -> void:
	add_floor()
	var player := await add_player()
	Chronicle.give(&"suppressant")
	Chronicle.control = 20.0
	player.toolbelt.pick(&"suppressant")
	check(player.toolbelt.use(), "should take it")
	near(Chronicle.control, 100.0, 0.1, "should steady the hunter")
	check(player.request_form(player.forms[1]) != &"", "and hold the beast down")
	player.affliction.suppressed_for = 0.0
	check(player.request_form(player.forms[1]) == &"", "until it wears off")


func test_a_cure() -> void:
	add_floor()
	var player := await add_player()
	Chronicle.set_flag(&"cured")
	check(player.request_form(player.forms[1]) != &"", "nothing should answer")
	player.affliction.wear(300.0)
	await frames(2)
	check(Chronicle.control == 100.0 and not player.affliction.is_lost, "and nothing can take over")


func test_still_me() -> void:
	add_floor()
	var player := await add_player()
	Chronicle.skills.append(&"still_me")
	player.affliction.wear(300.0)
	await seconds(1.0)
	check(player.is_human() and not player.affliction.is_lost, "should stay in charge")
