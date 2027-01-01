class_name Goods
extends RefCounted
## What every item is, and what can be made from what. Read from data/items/.

const ITEMS := "res://data/items/items.txt"
const SKILLS := "res://data/items/skills.txt"

class Recipe:
	extends RefCounted
	var makes: StringName
	var count := 1
	var from: Dictionary[StringName, int] = {}
	## Unknown until this holds.
	var when := ""
	## Made once at the workbench, and lasting: a flag, not something to carry.
	var lasts := false
	var title := ""
	var text := ""

class Skill:
	extends RefCounted
	var id: StringName
	var title: String
	var branch: StringName
	var text: String


static func item(id: StringName) -> Sections.Section:
	for section in Sections.of(ITEMS):
		if section.kind == &"item" and section.name == id:
			return section
	return null


## The most of it that can be carried. 0 for as much as there is.
static func most(id: StringName) -> int:
	var known := item(id)
	return known.field(&"most", "0").to_int() if known else 0


static func title(id: StringName) -> String:
	var known := item(id)
	return known.field(&"title") if known else String(id)


## Carried things that the use button works on, in the order of the file.
static func tools() -> Array[StringName]:
	var out: Array[StringName] = []
	for section in Sections.of(ITEMS):
		if section.kind == &"item" and section.field(&"tool") == "yes" and Chronicle.count(section.name) > 0:
			out.append(section.name)
	return out


static func recipes() -> Array[Recipe]:
	return _recipes(&"recipe")


## What the workbench makes.
static func works() -> Array[Recipe]:
	return _recipes(&"work")


static func work(id: StringName) -> Recipe:
	for each in works():
		if each.makes == id:
			return each
	return null


static func _recipes(kind: StringName) -> Array[Recipe]:
	var out: Array[Recipe] = []
	for section in Sections.of(ITEMS):
		if section.kind != kind:
			continue
		var recipe := Recipe.new()
		recipe.makes = section.name
		recipe.lasts = kind == &"work"
		recipe.title = section.field(&"title")
		recipe.text = section.text
		recipe.count = section.field(&"count", "1").to_int()
		recipe.when = section.field(&"when")
		for part in section.field(&"from").split(" ", false):
			recipe.from[StringName(part.get_slice("+", 0))] = part.get_slice("+", 1).to_int() if "+" in part else 1
		out.append(recipe)
	return out


static func can_make(recipe: Recipe) -> bool:
	if recipe.lasts and Chronicle.has_flag(recipe.makes):
		return false
	for part in recipe.from:
		if Chronicle.count(part) < recipe.from[part]:
			return false
	return Conditions.met(recipe.when)


static func make(recipe: Recipe) -> bool:
	if not can_make(recipe):
		return false
	for part in recipe.from:
		Chronicle.give(part, -recipe.from[part])
	if recipe.lasts:
		Chronicle.set_flag(recipe.makes)
	else:
		Chronicle.give(recipe.makes, recipe.count)
	return true


static func skills() -> Array[Skill]:
	var out: Array[Skill] = []
	for section in Sections.of(SKILLS):
		var skill := Skill.new()
		skill.id = section.name
		skill.title = section.field(&"title")
		skill.branch = section.field(&"branch")
		skill.text = section.text
		out.append(skill)
	return out


static func learn(id: StringName) -> bool:
	if Chronicle.points <= 0 or Chronicle.knows(id):
		return false
	Chronicle.points -= 1
	Chronicle.skills.append(id)
	Chronicle.news.changed.emit()
	return true
