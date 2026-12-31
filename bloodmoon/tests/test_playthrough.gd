extends TestCase
## The story from the first night to each ending, through the real menus and maps, by
## pressing the buttons a person would. See helpers/bot.gd.

const Bot := preload("res://tests/helpers/bot.gd")


func _finish() -> void:
	var scene := get_tree().current_scene
	get_tree().current_scene = null
	if scene:
		scene.queue_free()
	get_tree().paused = false
	await frames(2)


func _has(flag: String) -> void:
	check(Conditions.met(flag), "should hold by now: " + flag)


## The wolf's way over: a run and a leap.
func _over_the_ravine(bot: Bot) -> void:
	await bot.go_to(Vector3(-1, 0, 10.5), 0.4)
	await bot.be(2)
	for i in 3:
		await bot.run_at(Vector3(-1, 0, -13), 9.0, &"attack")
		if bot.lost or bot.player().global_position.z < -10.3 and bot.player().global_position.y > -0.1:
			return
		await bot.go_to(Vector3(-1, 0, 10.5), 0.4)
	bot.fail("could not cross the ravine")


## The hybrid's way up, through the boards, and the phone for human hands.
func _to_the_phone(bot: Bot) -> void:
	await bot.go_to(Vector3(0, 0, -18.2), 0.4)
	await bot.be(1)
	for i in 4:
		if not bot.lost and bot.player().global_position.y < 3.0:
			await bot.go_to(Vector3(0, 0, -17.6 - 0.4 * i), 0.3)
			await bot.run_at(Vector3(0, 0, -22.5), 0.2 + 0.4 * i, &"jump", i > 1, 3.0)
	await bot.break_open("Mill/OfficeBoards")
	if await bot.use("Interactables/FlipPhone"):
		await bot.talk()


## Down through the ravine and up the near side, which anybody can do.
func _back_to_the_yard(bot: Bot) -> void:
	if bot.player() and bot.player().global_position.y > 2.0:
		await bot.go_to(Vector3(0, 3.9, -22))
		await bot.run_at(Vector3(0, 0, -17.5), 99, &"jump", false)
	await bot.run_at(Vector3(-1, 0, -8), 99, &"jump", false)
	await bot.wait(1.0)
	await bot.be(0)  # town is no place for a beast


## Ashford, the yard, and Joanna Price.
func _first_case(bot: Bot, what_becomes_of_her: String) -> void:
	await bot.open_menu()
	await bot.choose_in_menu("Play")
	await bot.talk()
	await bot.talk_to("Story/Dale", ["Some kind, yes", "Tell me about the missing", "What do you think did it?", "What about Joanna Price?", "I'll look around"])
	if await bot.use("Interactables/NoticeBoard"):
		await bot.talk()
	if await bot.use("Story/ClawMarks"):
		await bot.talk()
	await bot.use("Story/DinerDoor")
	await bot.talk_to("Story/Ruby", ["Did you know Joanna", "The scratches", "Anything strange", "Could I get some food"])
	await bot.leave_by("Interactables/WayOut", "BlackwoodYard")
	if await bot.use("Story/TornJacket"):
		await bot.talk()
	if await bot.use("Story/TrampledFlowers"):
		await bot.talk()
	await bot.use("Story/WolfsbaneYard")
	await _over_the_ravine(bot)
	await _to_the_phone(bot)
	await _back_to_the_yard(bot)
	_has("clue:torn_jacket clue:memo")
	await bot.decide(&"hollow_creek", "Werewolf")
	await bot.leave_by("Interactables/WayOut", "AshfordBlock")
	await bot.leave_and_carry_on()
	await bot.talk_to("Story/Kessler", ["I need supplies"])
	await bot.leave_by("Story/HotelDoor", "HotelRoom")
	await bot.talk_to("Computer2", ["Search: wolfsbane"])
	await bot.talk_to("BedTalk", ["Sleep until evening"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("Interactables/WayOut", "BlackwoodYard")
	while not bot.lost and not Chronicle.has_flag(&"joanna_beaten"):
		await _over_the_ravine(bot)
		await bot.go_to(Vector3(-13, 0, -22), 3.0)
		await bot.fight(150.0, func() -> bool: return Chronicle.has_flag(&"joanna_beaten"))
	await bot.wait(3.0)
	await bot.talk_to("Story/Joanna", ["What other one?", what_becomes_of_her])
	_has("joanna_down")
	await _back_to_the_yard(bot)
	await bot.leave_by("Interactables/WayOut", "AshfordBlock")
	await bot.talk_to("Story/Dale")
	_has("bridge_open case:hollow_creek=closed item:car_keys")
	await bot.talk_to("Interactables/Payphone", ["Then what do you want?", "And if I don't?"])
	_has("case:north_ridge=open")


func test_the_first_case() -> void:
	seed(1)
	var bot := Bot.new(self)
	await _first_case(bot, "I'm letting you go")
	check(bot.deaths <= 2, "beaten %d times" % bot.deaths)
	await _finish()
