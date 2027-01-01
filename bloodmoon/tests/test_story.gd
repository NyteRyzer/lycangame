extends TestCase
## Whether the story holds together on paper: everything it asks about can come true, and
## everything that can be carried can be got.

const SPECIAL: Array[String] = ["night", "day", "full_moon", "guard_change", "in_control"]
## Set by code rather than by a file.
const BY_CODE: Array[String] = ["hunted_now"]

var _asked: Dictionary[String, String] = {}
var _done: Dictionary[String, String] = {}


func _ask(words: String, where: String) -> void:
	for word in words.split(" ", false):
		for one in word.split("|", false):
			one = one.trim_prefix("!")
			if one in SPECIAL or one in BY_CODE or (not ":" in one and (">" in one or "<" in one)):
				continue
			_asked[one.get_slice(">", 0).get_slice("<", 0)] = where


func _do(words: String, where: String) -> void:
	for word in words.split(" ", false):
		if word.begins_with("!") or word == "point":
			continue
		var kind := word.get_slice(":", 0) if ":" in word else ""
		if kind == "item" and "-" in word:
			continue
		if kind == "" and ("+" in word or "-" in word or "=" in word):
			continue
		_done[word.get_slice("+", 0)] = where


func _read_everything() -> void:
	for file in DirAccess.get_files_at("res://data/talk"):
		for section: Array in Talk.from("res://data/talk/" + file).sections.values():
			for step: Talk.Step in section:
				_ask(step.when, file)
				if step.kind == Talk.Step.Kind.EFFECT:
					_do(step.text, file)
	for case in CaseFile.all():
		for goal in case.goals:
			_ask(goal.when, case.id)
			_ask(goal.done, case.id)
		for answer in case.answers:
			_do(answer.effects, case.id)
		_done["case:%s=hunt" % case.id] = case.id
	for section in Sections.of(CountyMap.PLACES):
		_ask(section.field(&"when"), "places")
	for recipe in Goods.recipes() + Goods.works():
		_ask(recipe.when, "recipes")
		_done[recipe.makes if recipe.lasts else "item:" + recipe.makes] = "recipes"
		for part in recipe.from:
			_ask("item:" + part, "recipe for " + recipe.makes)
	for line in FileAccess.get_file_as_string(Ending.WORDS).split("\n"):
		if line.begins_with("{"):
			_ask(line.get_slice("}", 0).substr(1), "endings")
	for thing in Roadside.THINGS:
		_done["road:" + thing] = "the roads"
	for item: String in Chronicle.STARTING_ITEMS:
		_done["item:" + item] = "the start"
	for file in DirAccess.get_files_at("res://scenes/locations"):
		_done["at:" + file.get_basename()] = file
		_read_scene("res://scenes/locations/" + file)
	for file in DirAccess.get_files_at("res://scenes/people"):
		_read_scene("res://scenes/people/" + file)
	for file in DirAccess.get_files_at("res://scenes/enemies"):
		_read_scene("res://scenes/enemies/" + file)


func _read_scene(path: String) -> void:
	if not path.ends_with(".tscn"):
		return
	var state := (load(path) as PackedScene).get_state()
	for i in state.get_node_count():
		for p in state.get_node_property_count(i):
			var value: Variant = state.get_node_property_value(i, p)
			var where := "%s in %s" % [state.get_node_name(i), path.get_file()]
			match state.get_node_property_name(i, p):
				&"condition", &"open_when", &"already", &"only": _ask(str(value), where)
				&"gives", &"effects", &"then", &"then_ended", &"also", &"flag", &"on_reading": _do(str(value), where)
				&"clue": _do("clue:" + str(value), where)
				&"starts_on": _ask("tell:" + str(value), where)


func test_everything_asked_about_can_come_true() -> void:
	_read_everything()
	check(_asked.size() > 60, "only %d things asked about" % _asked.size())
	for thing in _asked:
		check(_done.has(thing), "nothing ever brings about '%s', asked by %s" % [thing, _asked[thing]])


func test_everything_can_be_got() -> void:
	_read_everything()
	for section in Sections.of(Goods.ITEMS):
		if section.kind == &"item":
			check(_done.has("item:" + section.name), "nowhere to get '%s'" % section.name)
	for case in CaseFile.all():
		for clue in case.clues:
			check(_done.has("clue:" + clue.id), "nowhere to find '%s'" % clue.id)
	for section in Sections.of(Journal.LORE):
		if section.kind == &"page":
			check(_done.has("lore:" + section.name), "nowhere to read '%s'" % section.name)


func test_goals_point_at_places_on_the_map() -> void:
	var known: Array[String] = []
	for section in Sections.of(CountyMap.PLACES):
		if section.kind == &"place":
			known.append(section.field(&"map"))
	for case in CaseFile.all():
		for goal in case.goals:
			check(goal.map == "" or goal.map in known, "%s: '%s' is in %s, which the map does not show" % [case.id, goal.text.left(40), goal.map])


func test_the_infection_goes_through_all_its_stages() -> void:
	var stages := {}
	for file in DirAccess.get_files_at("res://data/talk"):
		for section: Array in Talk.from("res://data/talk/" + file).sections.values():
			for step: Talk.Step in section:
				for word in step.text.split(" ", false) if step.kind == Talk.Step.Kind.EFFECT else PackedStringArray():
					if word.begins_with("infection="):
						stages[word.get_slice("=", 1).to_int()] = file
	check(stages.has(2) and stages.has(Chronicle.NEARLY_GONE), "only gets to %s" % stages)


func test_each_stage_has_its_dream_once() -> void:
	Chronicle.reset()
	add_floor()
	var hud := add_hud()
	await add_player()
	var heard: Array[String] = []
	for stage in [1, 1, 2, 3, 3]:
		Chronicle.infection = stage
		var talk := Talk.from("res://data/talk/bed.txt")
		talk.play(hud)
		var last := ""
		for i in 240:
			await frames(1)
			if hud.choices().visible:
				hud.choices().chosen.emit(0)
			elif hud.line_text() != "" and hud.line_text() != last:
				last = hud.line_text()
				if "springs" not in last:
					heard.append(last)
				hud._advance()
	check(heard.size() >= 3, "dreams: %s" % [heard])
	for one in heard:
		check(heard.count(one) == 1, "dreamt twice: %s" % one)
	for stage in [1, 2, 3]:
		check(Chronicle.has_flag(StringName("dreamt_%d" % stage)), "no dream at stage %d" % stage)
