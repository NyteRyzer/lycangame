class_name Effects
extends RefCounted
## Short texts that change the Chronicle, written like Conditions:
##
##   met_dale  !met_dale     set and clear a flag     clue:claw_marks  lore:silver
##   item:rounds+6           give, or take with -     case:lodger=open
##   humanity+5  standing.ashford-3  control+20       infection=2
##   point                   a skill point            hours+2
##   sleep:7                 until that hour, rested  sleep:full_moon
##   tell:mercer_turns       for the map to act on    today:slept_sound    true until midnight
##   paper:guest_book        one of the twelve papers    tonight:road_fed  true until noon


static func apply(words: String) -> void:
	for word in words.split(" ", false):
		_do(word)


static func _do(word: String) -> void:
	if word == "point":
		Chronicle.earn_point()
		return
	var kind := word.get_slice(":", 0) if ":" in word else ""
	var rest := word.substr(kind.length() + 1) if kind else word
	match kind:
		"clue":
			Chronicle.add_clue(StringName(rest))
			return
		"lore":
			Chronicle.add_lore(StringName(rest))
			return
		"case":
			Chronicle.set_case(StringName(rest.get_slice("=", 0)), StringName(rest.get_slice("=", 1)))
			return
		"today":
			Chronicle.flags[StringName(rest)] = maxi(Clock.day(), 0)
			Chronicle.news.changed.emit()
			return
		"tonight":
			Chronicle.flags[StringName(rest)] = maxi(Clock.night(), 0)
			Chronicle.news.changed.emit()
			return
		"paper":
			Papers.add(StringName(rest))
			return
		"tell":
			Chronicle.news.told.emit(StringName(rest))
			return
		"sleep":
			_sleep(rest)
			return
	if rest.begins_with("infection="):
		Chronicle.infection = maxi(Chronicle.infection, rest.get_slice("=", 1).to_int())
		Chronicle.news.changed.emit()
		return
	var amount := 1
	for sign: String in ["+", "-"]:
		if sign in rest:
			amount = rest.get_slice(sign, 1).to_int() * (1 if sign == "+" else -1)
			rest = rest.get_slice(sign, 0)
			break
	if kind == "item":
		Chronicle.give(StringName(rest), amount)
	elif rest.begins_with("standing."):
		Chronicle.add_standing(StringName(rest.get_slice(".", 1)), amount)
	elif rest == "humanity":
		Chronicle.add_humanity(amount)
	elif rest == "control":
		Chronicle.control += amount
	elif rest == "hours":
		Clock.pass_hours(amount)
	else:
		Chronicle.set_flag(StringName(rest.trim_prefix("!")), not rest.begins_with("!"))


static func _sleep(until: String) -> void:
	if until == "full_moon":
		Clock.sleep_to_full_moon()
	else:
		Clock.sleep_until(until.to_float())
	Chronicle.control = 100.0
	Chronicle.news.slept.emit()
