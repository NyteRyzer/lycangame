extends TestCase
## The case files, the journal and what can be made and learned.


func _find_clues(case: CaseFile, how_many: int) -> void:
	for i in how_many:
		Chronicle.add_clue(case.clues[i].id)


func test_every_case_makes_sense() -> void:
	var creatures: Array[StringName] = []
	for section in Sections.of(Journal.LORE):
		if section.kind == &"creature":
			creatures.append(section.name)
	check(creatures.size() >= 6, "the book should have its creatures")
	check(CaseFile.all().size() >= 1, "should find the cases")
	for case in CaseFile.all():
		check(case.title != "" and case.summary != "" and case.goals.size() > 0, "%s should be filled in" % case.id)
		check(case.creature == &"" or case.creature in creatures, "%s is a %s, which isn't in the book" % [case.id, case.creature])
		check(case.creature == &"" or case.clues.size() >= case.needs, "%s needs more clues than it has" % case.id)
		for clue in case.clues:
			check(clue.title != "" and clue.text != "", "%s should be filled in" % clue.id)
			for each in clue.points_to:
				check(each in creatures, "%s points to %s, which isn't in the book" % [clue.id, each])


func test_enough_clues_let_it_be_named() -> void:
	var case := CaseFile.named(&"hollow_creek")
	Chronicle.set_case(case.id, CaseFile.OPEN)
	_find_clues(case, case.needs - 1)
	check(not case.can_be_named(), "one short")
	_find_clues(case, case.needs)
	check(case.can_be_named(), "should be able to name it")
	var said := case.name_it(&"werewolf")
	check(case.stage() == CaseFile.HUNT and Chronicle.named[case.id] == &"werewolf", "should be hunting it")
	check(said != null and "Silver" in said.text and &"silver" in Chronicle.lore, "being right should teach something")


func test_a_wrong_name_is_allowed() -> void:
	var case := CaseFile.named(&"hollow_creek")
	Chronicle.set_case(case.id, CaseFile.OPEN)
	_find_clues(case, case.needs)
	var said := case.name_it(&"vampire")
	check(case.stage() == CaseFile.HUNT and said != null, "should go on all the same")
	check(&"silver" not in Chronicle.lore, "but teach nothing")


func test_goals_follow_one_another() -> void:
	var case := CaseFile.named(&"hollow_creek")
	Chronicle.set_case(case.id, CaseFile.OPEN)
	var first := case.next_goal()
	check(first != null, "should have something to do")
	Effects.apply(first.done)
	check(case.next_goal() != first, "should move on once it is done")


func test_the_journal_from_the_keyboard() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	await frames(2)
	Chronicle.set_case(&"hollow_creek", CaseFile.OPEN)
	var case := CaseFile.named(&"hollow_creek")
	_find_clues(case, case.needs)
	Papers.add(Papers.all()[0].name)
	await press(&"journal")
	check(hud.journal.visible and get_tree().paused, "should open and stop time")
	check(hud.journal.entries().size() == 1 + case.needs, "should show the case and its clues")
	hud.journal.show_entry(0)
	hud.journal.act("Decide what it is")
	check(hud.journal.entries().size() >= 6, "should list what it could be")
	var werewolf := hud.journal.entries().find_custom(func(each: Journal.Entry) -> bool: return each.title == "Werewolf")
	check("Marks in fours" in hud.journal.entries()[werewolf].text, "should say which clues fit")
	hud.journal.show_entry(werewolf)
	hud.journal.act("This is what it is")
	check(Chronicle.named.get(&"hollow_creek") == &"werewolf", "should have named it")
	for i in Journal.PAGES.size():
		hud.journal.turn_to(i)
		check(hud.journal.entries().size() > 0, "%s should not be empty" % Journal.PAGES[i])
	await press(&"journal")
	check(not hud.journal.visible and not get_tree().paused and player.is_free(), "should close again")


func test_making_things() -> void:
	Chronicle.give(&"rounds", 3)
	Chronicle.give(&"silver")
	var recipe: Goods.Recipe = Goods.recipes().filter(func(each: Goods.Recipe) -> bool: return each.makes == &"silver_rounds")[0]
	check(not Goods.make(recipe), "has to be known first")
	Chronicle.add_lore(&"silver")
	check(Goods.make(recipe), "should make them")
	check(Chronicle.count(&"silver_rounds") == 3 and Chronicle.count(&"rounds") == 0 and Chronicle.count(&"silver") == 0, "should use up what they are made of")
	for each in Goods.recipes():
		check(Goods.item(each.makes) != null, "%s is not a thing" % each.makes)
		for part in each.from:
			check(Goods.item(part) != null, "%s is not a thing" % part)


func test_learning() -> void:
	check(Goods.skills().size() == 12, "should have twelve")
	check(not Goods.learn(&"quick_change"), "nothing to spend")
	Chronicle.earn_point()
	check(Goods.learn(&"quick_change") and Chronicle.knows(&"quick_change") and Chronicle.points == 0, "should learn it")
	Chronicle.earn_point()
	check(not Goods.learn(&"quick_change") and Chronicle.points == 1, "only once")
