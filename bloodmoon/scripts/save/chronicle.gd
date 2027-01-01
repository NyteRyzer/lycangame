class_name Chronicle
extends RefCounted
## Everything the game remembers, whichever map it is in. A save file is this and nothing else.
##
## Flags are small facts such as "met_dale". Read them with Conditions and change them with
## Effects, so that talk, cases and maps all say these things the same way.

## Told about changes. Connect to `Chronicle.news`.
class News:
	extends RefCounted
	signal changed
	signal clue_found(id: StringName)
	signal case_changed(id: StringName, stage: StringName)
	signal given(id: StringName, count: int)
	## No room to carry it, so it went in the trunk.
	signal stowed(id: StringName, count: int)
	signal point_earned
	## Something for the map to act on, from `tell:` in a talk file.
	signal told(what: StringName)
	## Time has gone by in bed.
	signal slept

## Raise it when the shape below changes, and teach `from_dictionary` the old shape.
const VERSION := 1

const EARLY := 1
const AWAKENED := 2
const NEARLY_GONE := 3

static var news := News.new()

static var flags: Dictionary[StringName, int] = {}
static var clues: Array[StringName] = []
## Case to where it has got: open, hunt or closed. Not in here means never heard of.
static var cases: Dictionary[StringName, StringName] = {}
## Case to the creature the hunter decided it was.
static var named: Dictionary[StringName, StringName] = {}
static var items: Dictionary[StringName, int] = {}
## What there was no room to carry, in the back of the car.
static var trunk: Dictionary[StringName, int] = {}
static var skills: Array[StringName] = []
static var points := 0
## Pages of folklore and notes read.
static var lore: Array[StringName] = []

## The bible's three stages. Moves only with the story.
static var infection := EARLY
## Moment-to-moment hold on the beast, 0 to 100.
static var control := 100.0:
	set(value):
		control = clampf(value, 0.0, 100.0)
## What the hunter has chosen to be, -100 to 100.
static var humanity := 0
## What each group thinks: ashford, hollow_creek, order, pack.
static var standing: Dictionary[StringName, int] = {}

## Since midnight before Thursday, November 2, 2006. See Clock.
static var minutes := 0.0

## Where the hunter is, for carrying on.
static var map := ""
static var position := Vector3.ZERO
static var turned := 0.0
static var form := 0
static var instinct := 100.0
static var health := 10.0
static var tool := &""

const STAGES: Array[StringName] = [&"", &"open", &"hunt", &"closed"]

## Where the car was left. An empty map is where the sheriff parked it.
static var car_map := ""
static var car_position := Vector3.ZERO
static var car_turned := 0.0
## At the wheel when the game was saved.
static var driving := false


static func _static_init() -> void:
	reset()


## A new game.
static func reset() -> void:
	from_dictionary({"version": VERSION})


static func has_flag(flag: StringName) -> bool:
	return flags.has(flag)


static func set_flag(flag: StringName, on := true) -> void:
	if on == flags.has(flag):
		return
	if on:
		flags[flag] = 1
	else:
		flags.erase(flag)
	news.changed.emit()


static func add_clue(id: StringName) -> void:
	if id in clues:
		return
	clues.append(id)
	news.clue_found.emit(id)
	news.changed.emit()


static func add_lore(id: StringName) -> void:
	if id not in lore:
		lore.append(id)
		news.changed.emit()


static func stage_of(case: StringName) -> StringName:
	return cases.get(case, &"")


static func set_case(case: StringName, stage: StringName) -> void:
	if STAGES.find(stage) <= STAGES.find(stage_of(case)):
		return  # a case never goes back to an earlier stage
	cases[case] = stage
	news.case_changed.emit(case, stage)
	news.changed.emit()


static func count(item: StringName) -> int:
	return items.get(item, 0)


## A negative count takes away. What there is no room for goes in the trunk, once there is one.
static func give(item: StringName, how_many := 1) -> void:
	var had := count(item)
	var most := Goods.most(item)
	var over := 0
	if how_many > 0 and most > 0 and count(&"car_keys") > 0:
		over = clampi(had + how_many - maxi(most, had), 0, how_many)
	_set_count(items, item, had + how_many - over)
	if how_many != over:
		news.given.emit(item, how_many - over)
	if over:
		_set_count(trunk, item, trunk.get(item, 0) + over)
		news.stowed.emit(item, over)
	news.changed.emit()


## Fills the pockets again from the trunk. Returns what was taken out.
static func fill_up() -> Dictionary[StringName, int]:
	var took: Dictionary[StringName, int] = {}
	for item: StringName in trunk.keys():
		var most := Goods.most(item)
		var room := mini(trunk[item], most - count(item)) if most > 0 else trunk[item]
		if room <= 0:
			continue
		took[item] = room
		_set_count(items, item, count(item) + room)
		_set_count(trunk, item, trunk[item] - room)
	if took:
		news.changed.emit()
	return took


static func _set_count(where: Dictionary[StringName, int], item: StringName, how_many: int) -> void:
	if how_many > 0:
		where[item] = how_many
	else:
		where.erase(item)


static func add_standing(who: StringName, much: int) -> void:
	standing[who] = clampi(standing.get(who, 0) + much, -100, 100)
	news.changed.emit()


static func add_humanity(much: int) -> void:
	humanity = clampi(humanity + much, -100, 100)
	news.changed.emit()


static func earn_point() -> void:
	points += 1
	news.point_earned.emit()
	news.changed.emit()


## Whether the hunter could live with it: two of the beast's own skills learned, or a life
## lived gently enough.
static func is_in_control() -> bool:
	var learned := Goods.skills().filter(func(each: Goods.Skill) -> bool: return each.branch != &"hunter" and each.id in skills)
	return learned.size() >= 2 or humanity >= 20


static func knows(skill: StringName) -> bool:
	return skill in skills


# ------------------------------------------------------------- to and from a file

static func to_dictionary() -> Dictionary:
	return {
		"version": VERSION,
		"flags": _plain(flags), "clues": Array(clues).map(_text), "cases": _plain(cases), "named": _plain(named),
		"items": _plain(items), "trunk": _plain(trunk), "skills": Array(skills).map(_text), "points": points, "lore": Array(lore).map(_text),
		"infection": infection, "control": control, "humanity": humanity, "standing": _plain(standing),
		"minutes": minutes, "map": map, "position": [position.x, position.y, position.z], "turned": turned,
		"form": form, "instinct": instinct, "health": health, "tool": String(tool),
		"car_map": car_map, "car_position": [car_position.x, car_position.y, car_position.z], "car_turned": car_turned,
		"driving": driving,
	}


## Anything missing is as in a new game, so older files still open.
static func from_dictionary(data: Dictionary) -> void:
	flags.assign(_numbers(data.get("flags", {})))
	clues.assign(_names(data.get("clues", [])))
	cases.assign(_names_by_name(data.get("cases", {})))
	named.assign(_names_by_name(data.get("named", {})))
	items.assign(_numbers(data.get("items", STARTING_ITEMS)))
	trunk.assign(_numbers(data.get("trunk", {})))
	skills.assign(_names(data.get("skills", [])))
	points = int(data.get("points", 0))
	lore.assign(_names(data.get("lore", [])))
	infection = int(data.get("infection", EARLY))
	control = float(data.get("control", 100.0))
	humanity = int(data.get("humanity", 0))
	standing.assign(_numbers(data.get("standing", {})))
	minutes = float(data.get("minutes", Clock.START))
	map = String(data.get("map", ""))
	var at: Array = data.get("position", [0, 0, 0])
	position = Vector3(at[0], at[1], at[2])
	turned = float(data.get("turned", 0.0))
	form = int(data.get("form", 0))
	instinct = float(data.get("instinct", Instinct.FULL))
	health = float(data.get("health", Health.FULL))
	tool = StringName(String(data.get("tool", "")))
	car_map = String(data.get("car_map", ""))
	at = data.get("car_position", [0, 0, 0])
	car_position = Vector3(at[0], at[1], at[2])
	car_turned = float(data.get("car_turned", 0.0))
	driving = bool(data.get("driving", false))
	news.changed.emit()


const STARTING_ITEMS := {"camera": 1, "bandage": 1}


static func _text(name: StringName) -> String:
	return String(name)


static func _plain(from: Dictionary) -> Dictionary:
	var out := {}
	for key: StringName in from:
		out[String(key)] = String(from[key]) if from[key] is StringName else from[key]
	return out


static func _names(from: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for each: String in from:
		out.append(StringName(each))
	return out


static func _numbers(from: Dictionary) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for key: String in from:
		out[StringName(key)] = int(from[key])
	return out


static func _names_by_name(from: Dictionary) -> Dictionary[StringName, StringName]:
	var out: Dictionary[StringName, StringName] = {}
	for key: String in from:
		out[StringName(key)] = StringName(String(from[key]))
	return out
