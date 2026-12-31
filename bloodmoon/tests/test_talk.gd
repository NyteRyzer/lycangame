extends TestCase
## Conversations with choices, and the things said at the edge of the screen.

const FILE := "res://tests/data/talk.txt"

var _heard_out := false
var _over := false


func _start(hud: Hud) -> void:
	_over = false
	_heard_out = await Talk.from(FILE).play(hud)
	_over = true


func test_lines_then_a_choice_then_its_answer() -> void:
	var hud := add_hud()
	_start(hud)
	await frames(2)
	check(hud.line_text() == "First line.", "said '%s'" % hud.line_text())
	await press(&"interact")
	check(hud.line_text() == "A pause.", "then '%s'" % hud.line_text())
	await press(&"interact")
	check(hud.choices().words() == ["Ask about the road", "Leave"], "should offer what is known: %s" % str(hud.choices().words()))
	check(Chronicle.has_flag(&"heard_it") and Chronicle.count(&"cloth") == 2, "effects should have happened")
	await press(&"interact")
	check(hud.line_text() == "It goes to the mill.", "answered '%s'" % hud.line_text())
	await press(&"interact")
	check(hud.line_text() == "Anything else?", "carried on with '%s'" % hud.line_text())
	await press(&"interact")
	await press(&"interact")
	check(_over and _heard_out and not hud.is_open(), "should be over")


func test_choices_are_offered_when_something_is_known() -> void:
	Chronicle.add_clue(&"claw_marks")
	var hud := add_hud()
	_start(hud)
	await press(&"interact")
	await press(&"interact")
	check(hud.choices().words().size() == 3, "should offer the third")
	await press(&"move_back")
	check(hud.choices().picked == 1, "down should pick the next")
	await press(&"move_forward")
	await press(&"move_forward")
	check(hud.choices().picked == 2, "up from the top should pick the last")
	await press(&"interact")
	check(_over, "leaving should end it")


func test_a_second_talk_starts_elsewhere() -> void:
	Chronicle.set_flag(&"heard_it")
	var hud := add_hud()
	_start(hud)
	await frames(2)
	check(hud.line_text() == "You again.", "said '%s'" % hud.line_text())


func test_something_urgent_cuts_it_short() -> void:
	var hud := add_hud()
	_start(hud)
	await press(&"interact")
	await press(&"interact")
	hud.interrupt()
	await frames(2)
	check(_over and not _heard_out and not hud.is_open(), "should be over, and not heard out")
	_start(hud)
	await frames(2)
	check(hud.is_open(), "should be able to start again")


func test_news_of_clues_and_things() -> void:
	var hud := add_hud()
	Chronicle.add_clue(&"claw_marks")
	Chronicle.give(&"rounds", 6)
	Chronicle.set_case(&"hollow_creek", &"open")
	await frames(2)
	var said := hud.news().said()
	check("Clue: Marks in fours" in said and "Rounds x6" in said and "The Hollow Creek Murders" in said, "said: " + said)
	check(hud.goal_text() != "", "should say what to do next")


## Every file in the game must lead somewhere: no choice or jump to a section that isn't there.
func test_every_talk_file_leads_somewhere() -> void:
	for file in DirAccess.get_files_at("res://data/talk"):
		var talk := Talk.from("res://data/talk/" + file)
		check(talk.sections.has(Talk.START), file + " has no start")
		for section in talk.sections:
			for step: Talk.Step in talk.sections[section]:
				if step.kind in [Talk.Step.Kind.CHOICE, Talk.Step.Kind.JUMP]:
					check(step.to == Talk.END or talk.sections.has(step.to), "%s: nothing called '%s'" % [file, step.to])
				Conditions.met(step.when)
				if step.kind == Talk.Step.Kind.LINE:
					check(step.text.length() > 0 and step.text.length() < 190, "%s: line of %d: %s" % [file, step.text.length(), step.text.left(40)])
