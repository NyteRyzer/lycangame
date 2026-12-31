extends TestCase
## What the game remembers: conditions, effects, and getting it all back from a file.


func test_starts_with_nothing() -> void:
	check(Chronicle.flags.is_empty() and Chronicle.clues.is_empty(), "nothing known")
	near(Chronicle.control, 100.0, 0.01, "control")
	check(Chronicle.infection == 1, "early infection")
	check(Clock.is_night(), "begins at night")
	check(Clock.date_text() == "Thursday, November 2", "date is '%s'" % Clock.date_text())


func test_conditions() -> void:
	Chronicle.set_flag(&"met_dale")
	Chronicle.add_clue(&"claw_marks")
	Chronicle.give(&"rounds", 6)
	Chronicle.set_case(&"hollow_creek", &"open")
	var yes: Array[String] = ["", "met_dale", "!met_ruby", "clue:claw_marks", "item:rounds", "item:rounds>5", "case:hollow_creek=open",
			"met_dale clue:claw_marks night", "met_ruby|met_dale", "!case:hollow_creek=closed", "control>50", "standing.ashford>-1"]
	var no: Array[String] = ["met_ruby", "!met_dale", "clue:fur", "item:rounds>6", "item:salt", "case:hollow_creek=hunt",
			"met_dale met_ruby", "day", "control<50", "infection>1"]
	for words in yes:
		check(Conditions.met(words), "'%s' should hold" % words)
	for words in no:
		check(not Conditions.met(words), "'%s' should not hold" % words)


func test_effects() -> void:
	Effects.apply("met_dale clue:claw_marks item:rounds+6 humanity+5 standing.ashford-3 case:hollow_creek=open point")
	check(Conditions.met("met_dale clue:claw_marks item:rounds>5 humanity>4 standing.ashford<0 case:hollow_creek=open"), "all of it")
	check(Chronicle.points == 1, "a point to spend")
	Effects.apply("!met_dale item:rounds-2 infection=2 hours+3")
	check(not Chronicle.has_flag(&"met_dale"), "flag taken back")
	check(Chronicle.count(&"rounds") == 4, "%d rounds" % Chronicle.count(&"rounds"))
	check(Chronicle.infection == 2, "infection")


func test_a_clue_is_only_news_once() -> void:
	var heard: Array[StringName] = []
	Chronicle.news.clue_found.connect(func(id: StringName) -> void: heard.append(id))
	Chronicle.add_clue(&"claw_marks")
	Chronicle.add_clue(&"claw_marks")
	check(heard.size() == 1 and Chronicle.clues.size() == 1, "heard of it %d times" % heard.size())


func test_everything_comes_back_from_a_file() -> void:
	Effects.apply("met_dale clue:claw_marks item:rounds+6 humanity+5 standing.pack+7 case:hollow_creek=hunt point infection=2 hours+30")
	Chronicle.named[&"hollow_creek"] = &"ghost"
	Chronicle.skills.append(&"steady_hand")
	Chronicle.control = 41.5
	Chronicle.map = "res://scenes/locations/ashford_block.tscn"
	Chronicle.position = Vector3(1.5, 2, -3)
	var before := Chronicle.to_dictionary()
	check(SaveFile.write(), "should write")
	Chronicle.reset()
	check(Chronicle.clues.is_empty(), "forgotten")
	check(SaveFile.exists() and SaveFile.read(), "should read")
	check(JSON.stringify(Chronicle.to_dictionary()) == JSON.stringify(before), "should be the same:\n%s\n%s" % [Chronicle.to_dictionary(), before])
	check(Chronicle.named[&"hollow_creek"] == &"ghost" and Chronicle.position == Vector3(1.5, 2, -3), "with the right kinds")


func test_a_broken_file_falls_back_to_the_last_good_one() -> void:
	Chronicle.set_flag(&"first")
	SaveFile.write()
	Chronicle.set_flag(&"second")
	SaveFile.write()
	var file := FileAccess.open(SaveFile.path, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"flags\": {\"fir")
	file.close()
	Chronicle.reset()
	check(SaveFile.read(), "should still read something")
	check(Chronicle.has_flag(&"first"), "the one before")


func test_a_file_from_a_newer_game_is_left_alone() -> void:
	var file := FileAccess.open(SaveFile.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": Chronicle.VERSION + 1, "flags": {"x": 1}}))
	file.close()
	check(not SaveFile.read(), "should refuse")
	check(Chronicle.flags.is_empty(), "and change nothing")


func test_moon_and_sun() -> void:
	Chronicle.minutes = Clock.at(3, 23)
	check(Clock.is_full_moon(), "November 5 is a full moon")
	Chronicle.minutes = Clock.at(4, 3)
	check(Clock.is_full_moon(), "until morning")
	Chronicle.minutes = Clock.at(6, 23)
	check(not Clock.is_full_moon(), "not three days later")
	Chronicle.minutes = Clock.at(33, 0)
	check(Clock.is_full_moon(), "and again at the start of December")
	check(Clock.date_text() == "Tuesday, December 5", "date is '%s'" % Clock.date_text())
	Clock.sleep_until(9)
	check(Clock.hour() == 9 and Clock.is_day(), "morning")
	Clock.sleep_to_full_moon()
	check(Clock.is_full_moon() and Clock.is_night(), "the next one comes round")


func test_a_case_only_moves_forward() -> void:
	Chronicle.set_case(&"lodger", &"open")
	Chronicle.set_case(&"lodger", &"closed")
	Chronicle.set_case(&"lodger", &"hunt")
	check(Chronicle.stage_of(&"lodger") == &"closed", "went back to %s" % Chronicle.stage_of(&"lodger"))
	Chronicle.set_case(&"lodger", &"open")
	check(Chronicle.stage_of(&"lodger") == &"closed", "went back to %s" % Chronicle.stage_of(&"lodger"))


func test_a_new_game_forgets_everything() -> void:
	var fresh := Chronicle.to_dictionary()
	Chronicle.car_map = "res://scenes/locations/county.tscn"
	Chronicle.car_position = Vector3(1, 2, 3)
	Chronicle.car_turned = 2.0
	Chronicle.set_flag(&"met_dale")
	Chronicle.add_clue(&"tape")
	Chronicle.add_lore(&"silver")
	Chronicle.give(&"rounds", 7)
	Chronicle.set_case(&"lodger", &"closed")
	Chronicle.infection = 3
	Chronicle.humanity = 40
	Chronicle.control = 12
	Chronicle.minutes += 9000
	Chronicle.health = 1.0
	Chronicle.points = 4
	Chronicle.form = 2
	Chronicle.reset()
	var now := Chronicle.to_dictionary()
	for part: Variant in fresh:
		check(str(now[part]) == str(fresh[part]), "%s is still %s" % [part, now[part]])
