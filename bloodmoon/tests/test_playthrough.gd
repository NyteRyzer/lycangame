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
const TO_THE_FARM: Array[Vector2] = [Vector2(42, 44), Vector2(56, 64), Vector2(88, 88), Vector2(120, 104), Vector2(138, 120)]
const ROUND_THE_NORTH: Array[Vector2] = [Vector2(61, 28), Vector2(65, 2), Vector2(56, -38), Vector2(22, -72), Vector2(-24, -94), Vector2(-74, -106), Vector2(-124, -96), Vector2(-172, -74), Vector2(-198, -34)]
const TO_THE_CABIN: Array[Vector2] = [Vector2(-196, 10), Vector2(-180, 4), Vector2(-166, 2), Vector2(-158, 3)]
const BACK_TO_ASHFORD: Array[Vector2] = [Vector2(-196, 14), Vector2(-181, 54), Vector2(-160, 100), Vector2(-122, 134), Vector2(-80, 146), Vector2(-60, 145), Vector2(-46, 144), Vector2(-50, 154), Vector2(-54, 165), Vector2(-57, 175)]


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
	for i in 4:
		if not bot.lost and bot.player().global_position.y > -2.0:
			await bot.go_to(Vector3(-1 + i, 0, -12.2), 0.4)
			await bot.run_at(Vector3(-1 + i, 0, -8), 99, &"jump", false)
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
	bot.climb_back = _over_the_ravine.bind(bot)
	while not bot.lost and not Chronicle.has_flag(&"joanna_beaten"):
		await _over_the_ravine(bot)
		await bot.go_to(Vector3(-13, 0, -22), 3.0)
		await bot.fight(150.0, func() -> bool: return Chronicle.has_flag(&"joanna_beaten"))
	bot.climb_back = Callable()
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


## The man at the farm who isn't, and the one in the cave who is.
func _the_lodger(bot: Bot) -> void:
	await bot.leave_by("Farm/DoorToFarmhouse", "Farmhouse")
	await bot.talk_to("Nell", ["Which three?", "What have you noticed?", "What's in the barn?", "Stay in the kitchen"])
	await bot.talk_to("Ames", ["Good night"])
	await bot.leave_by("WayOut", "County")
	await bot.leave_by("Farm/DoorToBarn", "Barn")
	if await bot.use("ShedSkin"):
		await bot.talk()
	if await bot.use("Rope"):
		await bot.talk()
	_has("clue:the_dog clue:shed_skin clue:rope")
	await bot.decide(&"lodger", "Shapeshifter")
	await bot.leave_by("WayOut", "County")
	await bot.photograph("Story/Carl")
	_has("lodger_photographed")
	for i in 4:
		if bot.lost or Chronicle.has_flag(&"shifter_dead"):
			break
		await bot.recover()
		await bot.talk_to("Story/Carl", ["Where is he?"])
		await bot.fight(120.0, func() -> bool: return Chronicle.has_flag(&"shifter_dead"))
	_has("shifter_dead")
	await bot.leave_by("Cave/DoorToCave", "Cave")
	await bot.talk_to("Carl")
	_has("carl_home case:lodger=closed")
	await bot.leave_by("WayOut", "County")
	await bot.leave_by("Farm/DoorToFarmhouse", "Farmhouse")
	await bot.talk_to("Nell")
	_has("item:station_key")
	await bot.leave_by("WayOut", "County")


func test_the_lodger() -> void:
	seed(4)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, COUNTY, Vector3(140, 2, 117), 0.0, 24 * 60.0 + 14 * 60)
	await _the_lodger(bot)
	await bot.leave_and_carry_on()
	bot.done()
	await _finish()


## Wade Tully first, then the station, by its door or by its roof, and back to Wade.
func _north_ridge(bot: Bot, with_a_card: bool, says: Array[String] = ["I read Elias's file as well", "Then stop counting for them"]) -> void:
	await bot.leave_by("Cabin/DoorToCabin", "Cabin")
	await bot.talk_to("Wade", ["You can see what I am", "What did you read?", "Who's Elias?", "How do I get into North Ridge?", "Got anything to trade?", "Later"])
	_has("met_wade item:suppressant")
	await bot.leave_by("WayOut", "County")
	while not bot.lost and not Conditions.met("has_files read_mercer read_tracker"):
		if bot.map().name != &"Station":
			await bot.recover()
			if not await bot.go_to(Vector3(-104, 0, -128), 2.0):
				continue
			await bot.fight(150.0)
			await bot.recover()
			if with_a_card:
				await bot.leave_by("NorthRidge/DoorToStation", "Station")
			elif await bot.be(1):
				if bot.map().has_node("NorthRidge/Grille"):
					await bot.break_open("NorthRidge/Grille")
				await bot.leave_by("NorthRidge/Vent", "Station")
			await bot.fight(60.0)
			await bot.recover()
		for file: String in {"FileCure": "has_files", "FileMercer": "read_mercer", "FileTracker": "read_tracker"}:
			if not bot.lost and bot.map().has_node(file) and await bot.use(file):
				await bot.talk()
	_has("has_files lore:cure lore:mercer")
	await _north_ridge_home(bot, says)


## Out past the Order's director, one way or another, and back to Wade.
func _north_ridge_home(bot: Bot, says: Array[String]) -> void:
	while not bot.lost and bot.map().name != &"Cabin":
		if bot.map().name == &"Station":
			if says.is_empty():  # by the vent, past her back
				await bot.leave_by("Vent", "County")
				continue
			if not Chronicle.has_flag(&"stroud_done"):
				await bot.talk_to("More/Stroud", says.duplicate())
				if says[-1] == "Get out of my way":
					await bot.fight(90.0, func() -> bool: return Chronicle.has_flag(&"stroud_beaten"))
				if bot.map() == null or not Chronicle.has_flag(&"stroud_done"):
					await bot.recover()
					continue
			await bot.leave_by("WayOut", "County")
		await bot.leave_by("Cabin/DoorToCabin", "Cabin")
	await bot.talk_to("Wade", ["What would you do?"])
	_has("heard_plan")


func test_north_ridge_with_a_card() -> void:
	seed(5)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " item:station_key", COUNTY, Vector3(-154, 6, 3), 0.0, 24 * 60.0 + 14 * 60)
	await _north_ridge(bot, true)
	bot.done()
	await _finish()


func test_north_ridge_past_the_director_by_force() -> void:
	seed(9)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_wade has_files files_done read_mercer read_tracker item:bandage+3", "res://scenes/locations/station.tscn", Vector3(2.6, 0.1, -9), 0.0, 24 * 60.0 + 14 * 60)
	await _north_ridge_home(bot, ["Get out of my way"])
	_has("stroud_beaten heard_plan")
	bot.done()
	await _finish()


func test_north_ridge_past_the_director_by_the_vent() -> void:
	seed(10)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_wade has_files files_done", "res://scenes/locations/station.tscn", Vector3(-3, 0.1, -11), 0.0, 24 * 60.0 + 14 * 60)
	await _north_ridge_home(bot, [])
	_has("!met_stroud heard_plan")
	bot.done()
	await _finish()


func test_north_ridge_through_the_roof() -> void:
	seed(6)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, COUNTY, Vector3(-154, 6, 3), 0.0, 24 * 60.0 + 22 * 60)
	await _north_ridge(bot, false)
	bot.done()
	await _finish()


const BANK := "res://scenes/locations/bank.tscn"
const ASHFORD := "res://scenes/locations/ashford_block.tscn"


## From Dale's desk to knowing what Gus Pike is. Ends in the ice house, by day.
func _the_night_shift(bot: Bot) -> void:
	await bot.talk_to("Story/Dale", ["What's keeping you up?", "Good night"])
	await bot.leave_by("More/WayToMillRow", "MillRow")
	await bot.talk_to("Benny", ["Who stands there?", "Show me your neck", "Here, take this", "Take care"])
	await bot.leave_by("DoorToIceHouse", "IceHouse")
	for clue: String in ["TimeCard", "PaintedMirror", "BloodLedger"]:
		if await bot.use(clue):
			await bot.talk()
	_has("clue:time_card clue:painted_mirror clue:blood_ledger clue:two_marks")
	await bot.decide(&"night_shift", "Vampire")


## What Conrad Ash asks for, and Gus Pike going home at six.
func _on_terms(bot: Bot) -> void:
	await bot.leave_by("WayOut", "MillRow")
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("Story/HotelDoor", "HotelRoom")
	await bot.talk_to("BedTalk", ["Sleep until evening"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("More/WayToMillRow", "MillRow")
	await bot.leave_by("DoorToIceHouse", "IceHouse")
	await bot.talk_to("Ash", ["No", "Who's Gus Pike?", "I know what you are", "What do you want?", "I'll see to Gus"])
	_has("ash_terms item:stake")
	await bot.leave_by("WayOut", "MillRow")
	await bot.talk_to("Pike", ["It's six, Gus"])
	_has("pike_clocked_out day")
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("Story/HotelDoor", "HotelRoom")
	await bot.talk_to("BedTalk", ["Sleep until evening"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("More/WayToMillRow", "MillRow")
	await bot.leave_by("DoorToIceHouse", "IceHouse")
	await bot.talk_to("Ash")
	_has("case:night_shift=closed !ash_dead")
	await bot.leave_and_carry_on()


func test_the_night_shift_on_terms() -> void:
	seed(40)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, ASHFORD, Vector3(20, 0, 1), 0.0, 24 * 60.0 + 14 * 60)
	await _the_night_shift(bot)
	await _on_terms(bot)
	bot.done()
	await _finish()


func test_the_night_shift_with_stakes() -> void:
	seed(41)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " heard_gus case:night_shift=open clue:time_card clue:two_marks clue:blood_ledger point item:bandage+4", "res://scenes/locations/mill_row.tscn", Vector3(-3, 0, 2), 0.0, 24 * 60.0 + 21 * 60)
	await bot.decide(&"night_shift", "Vampire")
	await bot.in_journal("Self", "Sharp claws")
	await bot.in_journal("Self", "Thick hide")
	await bot.use("Siding/HawthornSiding")
	await bot.in_journal("Bag", "Hawthorn stake")
	_has("item:stake>1")
	await bot.talk_to("Pike", ["Gus. You fell", "Get away from him"])
	await bot.stake(func() -> bool: return Chronicle.has_flag(&"pike_ended"))
	_has("pike_ended")
	await bot.recover()
	await bot.leave_by("DoorToIceHouse", "IceHouse")
	for i in 5:
		if bot.lost or Chronicle.has_flag(&"ash_dead"):
			break
		await bot.recover()
		await bot.talk_to("Ash", ["You're done here"])
		await bot.stake(func() -> bool: return Chronicle.has_flag(&"ash_dead"), 3)
	_has("ash_dead")
	await bot.wait(3.0)
	_has("case:night_shift=closed")
	bot.done()
	await _finish()


## The three on the cots, the wool, the register, and who bought it. Ends at the hatch.
func _the_long_sleep(bot: Bot) -> void:
	await bot.leave_by("Village/Doors/DoorToChurch", "Church")
	await bot.talk_to("Moss", ["Who are they", "Good night"])
	if await bot.use("More/Sleepers"):
		await bot.talk()
	await bot.leave_by("WayOut", "County")
	if await bot.use("More/School/SchoolRegister"):
		await bot.talk()
	await bot.leave_by("Village/Doors/DoorToStore", "Store")
	await bot.talk_to("Mabel", ["Sold any red wool?", "Nothing"])
	await bot.leave_by("WayOut", "County")
	for clue: String in ["NineKnots", "WitchBottle"]:
		if await bot.use("More/School/" + clue):
			await bot.talk()
	_has("clue:sleepers clue:school_register clue:red_wool clue:nine_knots clue:witch_bottle")
	await bot.decide(&"long_sleep", "Witch")
	await bot.leave_by("More/School/DoorToCellar", "RootCellar")


func _undone(bot: Bot) -> void:
	await bot.talk_to("Edith", ["What's the wool for?", "They aren't waking up", "Look at my shoulder", "I could have come through", "Then let's undo them"])
	_has("sleepers_awake red_thread")
	await bot.leave_and_carry_on()
	await bot.leave_by("WayOut", "County")
	await bot.leave_by("Village/Doors/DoorToChurch", "Church")
	await bot.talk_to("Moss", ["Good night"])
	_has("case:long_sleep=closed")


func test_the_long_sleep_undone() -> void:
	seed(50)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, COUNTY, Vector3(72, 6, 12), 0.0, 24 * 60.0 + 10 * 60)
	await _the_long_sleep(bot)
	await _undone(bot)
	bot.done()
	await _finish()


func test_the_long_sleep_by_force() -> void:
	seed(51)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_moss case:long_sleep=open case:long_sleep=hunt point item:bandage+4", "res://scenes/locations/root_cellar.tscn", Vector3(0, 0.1, -2), 0.0, 24 * 60.0 + 14 * 60)
	await bot.in_journal("Self", "Thick hide")
	for i in 4:
		if bot.lost or Chronicle.has_flag(&"edith_beaten"):
			break
		await bot.recover()
		await bot.talk_to("Edith", ["I'm going to cut the wool"])
		for bottle: Breakable in get_tree().get_nodes_in_group(Breakable.WARDS):
			if is_instance_valid(bottle) and not bottle.is_broken():
				await bot.break_open(String(get_tree().current_scene.get_path_to(bottle)))
		await bot.fight(90.0, func() -> bool: return Chronicle.has_flag(&"edith_beaten"))
	_has("edith_beaten sleepers_awake")
	await bot.talk_to("Edith")
	bot.done()
	await _finish()


## Four people who can't sign, a door, a diary and a deed. Ends at Mr. Vane's desk.
func _easy_terms(bot: Bot, vault: bool) -> void:
	await bot.talk_to("Story/Ruby", ["What's the matter with Walt?", "Just the coffee"])
	await bot.leave_by("More/DoorToBank", "Bank")
	for clue: String in ["PriceDiary", "HotDoor"]:
		if await bot.use(clue):
			await bot.talk()
	if vault:
		await bot.use("VaultKey")
		if await bot.use("Grille/VaultGate"):
			await bot.talk()
		if await bot.use("Loan1946"):
			await bot.talk()
		_has("clue:loan_1946")
	_has("clue:lost_names clue:hot_door clue:price_diary")
	await bot.decide(&"easy_terms", "Demon")


func _by_name(bot: Bot) -> void:
	await bot.in_journal("Self", "Thick hide")
	for i in 4:
		if bot.lost or Chronicle.has_flag(&"sallow_gone"):
			break
		await bot.recover()
		await bot.talk_to("Vane", ["Your name is Orrin Sallow", "Get out of him"])
		await bot.fight(90.0, func() -> bool: return Chronicle.has_flag(&"sallow_gone"))
	_has("sallow_gone whitcomb_saved")
	await bot.recover()
	await bot.talk_to("Whitcomb", ["Open them"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.talk_to("Story/Ruby", ["Just the coffee"])
	_has("case:easy_terms=closed names_read")


func test_easy_terms_by_name() -> void:
	seed(60)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_ruby point item:salt+6 item:bandage+4", ASHFORD, Vector3(22, 0.1, -3), 0.0, 24 * 60.0 + 10 * 60)
	await _easy_terms(bot, true)
	await _by_name(bot)
	bot.done()
	await _finish()


func test_easy_terms_called_in() -> void:
	seed(63)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST, ASHFORD, Vector3(22, 0.1, -3), 0.0, 24 * 60.0 + 10 * 60)
	await _easy_terms(bot, true)
	await bot.talk_to("Vane", ["What do you do with the names?", "Your name is Orrin Sallow", "You signed it too. It's due", "Paid in full"])
	_has("sallow_gone sallow_paid whitcomb_saved")
	await bot.talk_to("Whitcomb", ["Open them"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.talk_to("Story/Ruby", ["Just the coffee"])
	_has("case:easy_terms=closed")
	bot.done()
	await _finish()


func test_easy_terms_unnamed() -> void:
	seed(61)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_vane case:easy_terms=open case:easy_terms=hunt point point item:bandage+4", BANK, Vector3(3.6, 0.1, -11), 0.0, 24 * 60.0 + 14 * 60)
	await bot.in_journal("Self", "Thick hide")
	for i in 4:
		if bot.lost or Chronicle.has_flag(&"sallow_gone"):
			break
		await bot.recover()
		await bot.talk_to("Vane", ["I'm closing your account"])
		await bot.fight(100.0, func() -> bool: return Chronicle.has_flag(&"sallow_gone"))
	_has("sallow_gone whitcomb_dead")
	bot.done()
	await _finish()


func test_ending_paid_in_full() -> void:
	seed(62)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_vane case:easy_terms=open", BANK, Vector3(3.6, 0.1, -11), 0.0, 24 * 60.0 + 14 * 60)
	await bot.talk_to("Vane", ["What would you give me for mine?", "Sign it", "Write your name"])
	await _the_end(bot, "You slept till ten")
	_has("ending_paid")
	bot.done()
	await _finish()


## Everything up to the night under the mill.
const BEFORE_THE_END := AFTER_THE_FIRST + " met_wade has_files heard_plan item:wolfsbane item:trap item:bandage+2"
const FULL_MOON := 3 * 24 * 60.0 + 20.5 * 60


## Down the ravine, through the flume, and what the hunter does about Mercer.
func _under_the_mill(bot: Bot, choice: String) -> void:
	await bot.leave_by("Interactables/WayOut", "BlackwoodYard")
	for i in 5:
		if bot.lost or bot.map().name != &"BlackwoodYard":
			break
		await bot.go_to(Vector3(-1, 0, 4.5), 0.5)
		await bot.recover()
		await bot.run_at(Vector3(-1, 0, -5), 99, &"jump", false)
		await bot.wait(0.5)
		await bot.leave_by("Story/FlumeDoor", "FlumeTunnels")
	for i in 6:
		if bot.lost or Chronicle.has_flag(&"mercer_beaten"):
			break
		var before := bot.deaths
		await bot.go_to(Vector3(2, 0, -66), 2.0)
		await bot.recover()
		if bot.deaths != before:
			continue
		await bot.talk_to("Mercer", ["I never opened it", "You killed Dorsey and Oakes", "I need that blood, Elias"])
		await bot.fight(150.0, func() -> bool: return Chronicle.has_flag(&"mercer_beaten"))
	_has("mercer_beaten")
	await bot.wait(2.0)
	await bot.talk_to("Mercer", ["Will it hurt you?", choice])


## Reads the last pages through to the menu.
func _the_end(bot: Bot, first_words: String) -> void:
	if bot.lost:
		return
	var ending: Ending = null
	for i in 60 * 12:
		await get_tree().physics_frame
		var found := get_tree().root.find_children("*", "Ending", true, false)
		if found:
			ending = found[0]
			break
	check(ending != null, "the ending should come up")
	if ending == null:
		return
	await bot.wait(1.5)
	check(Ending.pages()[0].begins_with(first_words), "the first page reads: " + Ending.pages()[0].left(80))
	for i in 12:
		if get_tree().current_scene and get_tree().current_scene.name == &"MainMenu":
			break
		await bot.press(&"interact")
		await bot.wait(2.0)
	check(get_tree().current_scene and get_tree().current_scene.name == &"MainMenu", "should be back at the menu")


func test_ending_cured() -> void:
	seed(7)
	var bot := Bot.new(self)
	await bot.carry_on_with(BEFORE_THE_END, "res://scenes/locations/ashford_block.tscn", Vector3(-20, 0, 4), 0.0, FULL_MOON)
	await _under_the_mill(bot, "Take the blood")
	await _the_end(bot, "It took a minute")
	bot.done()
	await _finish()


func test_ending_in_control() -> void:
	seed(8)
	var bot := Bot.new(self)
	await bot.carry_on_with(BEFORE_THE_END + " humanity+25", "res://scenes/locations/ashford_block.tscn", Vector3(-20, 0, 4), 0.0, FULL_MOON)
	await _under_the_mill(bot, "Leave it. I can carry this")
	await _the_end(bot, "You left the needle")
	bot.done()
	await _finish()


func test_ending_leading_them() -> void:
	seed(12)
	var bot := Bot.new(self)
	await bot.carry_on_with(BEFORE_THE_END + " humanity+25 standing.pack+10", "res://scenes/locations/ashford_block.tscn", Vector3(-20, 0, 4), 0.0, FULL_MOON)
	await _under_the_mill(bot, "Get up. From now on they follow me")
	await _the_end(bot, "You didn't put your hand out")
	bot.done()
	await _finish()


func test_ending_with_the_pack() -> void:
	seed(9)
	var bot := Bot.new(self)
	await bot.carry_on_with(BEFORE_THE_END, "res://scenes/locations/ashford_block.tscn", Vector3(-20, 0, 4), 0.0, FULL_MOON)
	await _under_the_mill(bot, "Get up, Elias")
	await _the_end(bot, "You put your hand out")
	bot.done()
	await _finish()


func test_the_first_case() -> void:
	seed(1)
	var bot := Bot.new(self)
	await _first_case(bot, "I'm letting you go")
	check(bot.deaths <= 2, "beaten %d times" % bot.deaths)
	bot.done()
	await _finish()


## All of it, from the menu to the last page, without starting over.
func test_the_whole_story() -> void:
	seed(20)
	var bot := Bot.new(self)
	await _first_case(bot, "I'm letting you go")
	await bot.in_journal("Self", "Sharp claws")
	await bot.in_journal("Self", "Thick hide")
	_has("skill:sharp_claws skill:thick_hide")
	await _into_the_county(bot)
	await bot.drive(FROM_ASHFORD + TO_THE_VILLAGE + TO_THE_MAST)
	await bot.get_out()
	await _dead_air(bot, true)
	await bot.leave_and_carry_on()
	await bot.get_in("Car")
	await bot.drive(_back(TO_THE_MAST) + _back(TO_THE_VILLAGE) + TO_THE_FARM)
	await bot.get_out()
	await _the_lodger(bot)
	await bot.in_journal("Self", "Blood up")
	await bot.get_in("Car")
	await bot.drive(_back(TO_THE_FARM) + ROUND_THE_NORTH + TO_THE_CABIN)
	await bot.get_out()
	await _north_ridge(bot, true)
	await bot.talk_to("BedTalk", ["Sleep until the full moon"])
	_has("full_moon")
	await bot.leave_and_carry_on()
	await bot.leave_by("WayOut", "County")
	await bot.get_in("Car")
	await bot.drive(_back(TO_THE_CABIN) + BACK_TO_ASHFORD, "AshfordBlock")
	await bot.get_out()
	await _under_the_mill(bot, "Leave it. I can carry this")
	await _the_end(bot, "You left the needle")
	_has("ending_both joanna_spared ada_rest_len carl_home case:north_ridge=closed case:dead_air=closed case:lodger=closed case:hollow_creek=closed")
	bot.done()
	await _finish()


## The three cases of version 1.0 one after another, with everything between them walked,
## slept and driven.
func test_the_other_three_cases_in_one_go() -> void:
	seed(21)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " point point item:bandage+2", ASHFORD, Vector3(22, 0.1, -3), 0.0, 24 * 60.0 + 9 * 60)
	await _easy_terms(bot, true)
	await _by_name(bot)
	await _the_night_shift(bot)
	await _on_terms(bot)
	await bot.leave_by("WayOut", "MillRow")
	await bot.leave_by("WayOut", "AshfordBlock")
	await bot.leave_by("Story/HotelDoor", "HotelRoom")
	await bot.talk_to("BedTalk", ["Sleep until morning"])
	await bot.leave_by("WayOut", "AshfordBlock")
	await _into_the_county(bot)
	await bot.drive(FROM_ASHFORD + TO_THE_VILLAGE)
	await bot.get_out()
	await _the_long_sleep(bot)
	await _undone(bot)
	_has("case:easy_terms=closed case:night_shift=closed case:long_sleep=closed whitcomb_saved pike_clocked_out red_thread")
	bot.done()
	await _finish()


func test_the_long_way_round() -> void:
	seed(31)
	var bot := Bot.new(self)
	await bot.carry_on_with(AFTER_THE_FIRST + " met_wade has_files heard_plan item:car_keys", "res://scenes/locations/ashford_block.tscn", Vector3(18, 0, 4), 0.0, FULL_MOON)
	await _into_the_county(bot)
	await bot.drive(FROM_ASHFORD + TO_THE_FARM)
	await bot.drive(_back(TO_THE_FARM) + ROUND_THE_NORTH + TO_THE_CABIN)
	await bot.drive(_back(TO_THE_CABIN) + BACK_TO_ASHFORD, "AshfordBlock")
	check(bot.map().name == &"AshfordBlock", "should be back in Ashford")
	bot.done()
	await _finish()
