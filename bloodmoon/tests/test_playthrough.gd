extends TestCase
## The story from the first night to each ending, through the real menus and maps, by
## pressing the buttons a person would. See helpers/bot.gd.

const Bot := preload("res://tests/helpers/bot.gd")
const COUNTY := "res://scenes/locations/county.tscn"
## What is true once the first case is closed.
const AFTER_THE_FIRST := "heard_opening met_dale met_ruby hotel_open joanna_beaten joanna_down joanna_spared bridge_open order_called case:hollow_creek=closed case:north_ridge=open item:car_keys item:revolver item:rounds+12 item:bandage+2 lore:silver lore:wolfsbane point"

# Along the roads of the county.
const FROM_ASHFORD: Array[Vector2] = [Vector2(-46, 140), Vector2(-30, 118), Vector2(-14, 88), Vector2(12, 66), Vector2(42, 44)]
const TO_THE_VILLAGE: Array[Vector2] = [Vector2(61, 28), Vector2(65, 6)]
const TO_THE_MAST: Array[Vector2] = [Vector2(65, -10), Vector2(56, -38), Vector2(84, -52), Vector2(112, -62), Vector2(122, -66)]
const TO_THE_FARM: Array[Vector2] = [Vector2(56, 64), Vector2(88, 88), Vector2(120, 104), Vector2(138, 120)]


static func _back(places: Array[Vector2]) -> Array[Vector2]:
	var out := places.duplicate()
	out.reverse()
	return out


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


## The car across the new bridge.
func _into_the_county(bot: Bot) -> void:
	await bot.get_in("Story/Car")
	await bot.drive([Vector2(28, 1.5), Vector2(40, 1.5)], "County")


## Ada Marsh, who waits. Either the man she waits for, or the fire again.
func _dead_air(bot: Bot, put_right: bool) -> void:
	await bot.leave_by("Radio/DoorToRadioBooth", "RadioBooth")
	await bot.talk_to("Marcy", ["Heard who?", "Do you have a recording?", "What's with the clocks?", "Who worked here in 1957?", "I'll look around"])
	if await bot.use("Frost2"):
		await bot.talk()
	_has("clue:tape clue:stopped_clock clue:frost")
	await bot.decide(&"dead_air", "Ghost")
	await bot.talk_to("Marcy", ["She's waiting for somebody"])
	_has("heard_len item:salt")
	await bot.leave_by("WayOut", "County")
	await bot.use("Radio/FoundLetters")
	await bot.wait(0.3)
	_has("found_letters item:letters")
	if put_right:
		await bot.get_in("Car")
		await bot.drive(_back(TO_THE_MAST) + ([Vector2(65, 6)] as Array[Vector2]))
		await bot.get_out()
		await bot.leave_by("Village/Doors/DoorToChurch", "Church")
		await bot.talk_to("Moss", ["Do you have the old newspapers?", "Could I have some candles", "Good night, Father"])
		await bot.talk_to("Len", ["Who was she?", "Where were you that Friday?", "Ada is still waiting", "I found these"])
		_has("len_ready clue:ledger_1957 !item:letters")
		await bot.leave_by("WayOut", "County")
		await bot.get_in("Car")
		await bot.drive(TO_THE_MAST)
		await bot.get_out()
		await bot.talk_to("Story/Ada")
		_has("ada_rest_len case:dead_air=closed")
	else:
		await bot.talk_to("Story/Ada", ["It's 2006, Ada"])
		await bot.fight(60.0)
		await bot.wait(30.0)
		await bot.talk_to("Story/Ada", ["I have your letters", "Burn them"])
		_has("ada_burned item:ashes case:dead_air=closed !item:letters")
	await bot.leave_by("Radio/DoorToRadioBooth", "RadioBooth")
	await bot.talk_to("Marcy")
	_has("marcy_code item:station_key")
	await bot.leave_by("WayOut", "County")


func test_dead_air_put_right() -> void:
	seed(2)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, "res://scenes/locations/ashford_block.tscn", Vector3(17, 0, 3))
	await _into_the_county(bot)
	await bot.drive(FROM_ASHFORD + TO_THE_VILLAGE + TO_THE_MAST)
	await bot.get_out()
	await _dead_air(bot, true)
	await bot.leave_and_carry_on()
	bot.done()
	await _finish()


func test_dead_air_burned() -> void:
	seed(3)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, COUNTY, Vector3(122, 1, -64))
	await _dead_air(bot, false)
	bot.done()
	await _finish()


func test_the_first_case() -> void:
	seed(1)
	var bot := Bot.new(self)
	await _first_case(bot, "I'm letting you go")
	check(bot.deaths <= 2, "beaten %d times" % bot.deaths)
	bot.done()
	await _finish()
