class_name Conditions
extends RefCounted
## Short texts that ask about the Chronicle, for dialogue, cases and maps:
##
##   met_dale            a flag                 clue:claw_marks     a clue found
##   item:rounds>5       more than five         skill:steady_hand   a skill learned
##   case:lodger=open    where a case is        named:lodger=ghost  what it was called
##   night  day  full_moon                      control<30  infection>1  humanity>0
##   hour>7 hour<18       the time of day, in hours
##   standing.ashford>10                        lore:silver
##   guard_change        ten, two and six, and half an hour after
##   in_control          enough of the beast learned to live with it
##   today:slept_sound   marked today, see Effects  tonight:fed         marked this night
##   at:hotel_room        the map the hunter is in  road:driver         what the road has tonight
##
## Several with spaces between must all hold. `a|b` is either one. `!` turns one round.


static func met(words: String) -> bool:
	for word in words.split(" ", false):
		var either := false
		for one in word.split("|", false):
			either = either or _holds(one)
		if not either:
			return false
	return true


static func _holds(word: String) -> bool:
	if word.begins_with("!"):
		return not _holds(word.substr(1))
	match word:
		"night": return Clock.is_night()
		"day": return Clock.is_day()
		"guard_change": return Clock.hour() % 4 == 2 and fmod(Clock.hours(), 1.0) < 0.5
		"full_moon": return Clock.is_full_moon()
		"in_control": return Chronicle.is_in_control()
	var kind := word.get_slice(":", 0) if ":" in word else ""
	var rest := word.substr(kind.length() + 1) if kind else word
	match kind:
		"clue": return StringName(rest) in Chronicle.clues
		"skill": return Chronicle.knows(StringName(rest))
		"lore": return StringName(rest) in Chronicle.lore
		"case": return Chronicle.stage_of(StringName(rest.get_slice("=", 0))) == StringName(rest.get_slice("=", 1))
		"today": return Chronicle.flags.get(StringName(rest), -1) == maxi(Clock.day(), 0)
		"tonight": return Chronicle.flags.get(StringName(rest), -1) == maxi(Clock.night(), 0)
		"road": return Roadside.tonight() == StringName(rest)
		"at": return Travel.here() == rest
		"named": return Chronicle.named.get(StringName(rest.get_slice("=", 0)), &"") == StringName(rest.get_slice("=", 1))
	for sign: String in [">", "<"]:
		if sign in rest:
			var amount := _amount(kind, rest.get_slice(sign, 0))
			var than := rest.get_slice(sign, 1).to_float()
			return amount > than if sign == ">" else amount < than
	return Chronicle.count(StringName(rest)) > 0 if kind == "item" else Chronicle.has_flag(StringName(rest))


static func _amount(kind: String, what: String) -> float:
	if kind == "item":
		return Chronicle.count(StringName(what))
	if what.begins_with("standing."):
		return Chronicle.standing.get(StringName(what.get_slice(".", 1)), 0)
	match what:
		"control": return Chronicle.control
		"infection": return Chronicle.infection
		"humanity": return Chronicle.humanity
		"hour": return Clock.hours()
		"skills": return Chronicle.skills.size()
	push_error("Conditions: nothing called '%s'" % what)
	return 0.0
