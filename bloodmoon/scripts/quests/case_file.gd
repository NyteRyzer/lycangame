class_name CaseFile
extends RefCounted
## One investigation, read from data/cases/: its clues, what to do next, and what each answer
## to "what is it?" leads to. How far the hunter has got is in the Chronicle.

const FOLDER := "res://data/cases/"
const OPEN := &"open"
const HUNT := &"hunt"
const CLOSED := &"closed"

class Clue:
	extends RefCounted
	var id: StringName
	var title: String
	var text: String
	## Creatures this fits.
	var points_to: Array[StringName] = []

class Goal:
	extends RefCounted
	var text: String
	## Shown while this holds, and struck out once `done` does.
	var when: String
	var done: String
	## Where to go: a map's file name, and optionally a node in it.
	var map: String
	var at: String

class Answer:
	extends RefCounted
	var creature: StringName
	var text: String
	var effects: String

static var _all: Array[CaseFile] = []

var id: StringName
var title: String
var summary: String
## What it really is.
var creature: StringName
## Clues needed before it can be named.
var needs := 3
var clues: Array[Clue] = []
var goals: Array[Goal] = []
var answers: Array[Answer] = []


static func all() -> Array[CaseFile]:
	if _all.is_empty():
		for file in DirAccess.get_files_at(FOLDER):
			if file.ends_with(".txt"):
				_all.append(_load(FOLDER + file))
		_all.sort_custom(func(a: CaseFile, b: CaseFile) -> bool: return a._order < b._order)
	return _all


static func named(case: StringName) -> CaseFile:
	for each in all():
		if each.id == case:
			return each
	return null


## Whichever case a clue belongs to.
static func clue_named(clue: StringName) -> Clue:
	for each in all():
		for one in each.clues:
			if one.id == clue:
				return one
	return null


var _order := 0


static func _load(path: String) -> CaseFile:
	var case := CaseFile.new()
	for section in Sections.of(path):
		match section.kind:
			&"case":
				case.id = section.name
				case.title = section.field(&"title")
				case.creature = section.field(&"creature")
				case.needs = section.field(&"needs", "3").to_int()
				case._order = section.field(&"order", "0").to_int()
				case.summary = section.text
			&"clue":
				var clue := Clue.new()
				clue.id = section.name
				clue.title = section.field(&"title")
				clue.text = section.text
				for each in section.field(&"points").split(" ", false):
					clue.points_to.append(StringName(each))
				case.clues.append(clue)
			&"goal":
				var goal := Goal.new()
				goal.text = section.text
				goal.when = section.field(&"when")
				goal.done = section.field(&"done")
				goal.map = section.field(&"map")
				goal.at = section.field(&"at")
				case.goals.append(goal)
			&"answer":
				var answer := Answer.new()
				answer.creature = section.name
				answer.text = section.text
				answer.effects = section.field(&"do")
				case.answers.append(answer)
	return case


func stage() -> StringName:
	return Chronicle.stage_of(id)


func found() -> Array[Clue]:
	return clues.filter(func(clue: Clue) -> bool: return clue.id in Chronicle.clues)


func can_be_named() -> bool:
	return creature != &"" and stage() == OPEN and found().size() >= needs


## Decides what it is. Wrong is allowed, and has to be lived with.
func name_it(what: StringName) -> Answer:
	Chronicle.named[id] = what
	Chronicle.set_case(id, HUNT)
	var said: Answer = null
	for answer in answers:
		if answer.creature == what or (answer.creature == &"other" and said == null):
			said = answer
	if said:
		Effects.apply(said.effects)
	return said


## What there is to do now, done or not, oldest first.
func goals_now() -> Array[Goal]:
	return goals.filter(func(goal: Goal) -> bool: return Conditions.met(goal.when))


func next_goal() -> Goal:
	for goal in goals_now():
		if not Conditions.met(goal.done) or goal.done == "":
			return goal
	return null
