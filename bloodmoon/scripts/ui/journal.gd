class_name Journal
extends Control
## The hunter's notebook: cases and clues, the map, what is known about creatures, what is
## carried and can be made, and what is happening to the hunter.
##
## Every page is a list on the left and one entry of it on the right.

signal shut_again

const PAGES: Array[String] = ["Case", "Map", "Creatures", "Papers", "Bag", "Self"]
const LORE := "res://data/creatures/lore.txt"
const INK := Color(0.93, 0.9, 0.83)

class Entry:
	extends RefCounted
	var label := ""
	var title := ""
	var text := ""
	## Drawn smaller, under the one above it.
	var under := false
	## Button text to what it does.
	var actions: Dictionary[String, Callable] = {}

	func _init(what: String, heading := "", words := "", is_under := false) -> void:
		label = what
		title = heading if heading else what
		text = words
		under = is_under

var page := 0
var _player: Player
## The case being given a name, while choosing one.
var _naming: CaseFile
var _entries: Array[Entry] = []
var _at := 0

var _tabs: HBoxContainer
var _list: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _text: Label
var _actions: VBoxContainer
var _map: CountyMap
var _foot: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dark := ColorRect.new()
	dark.color = Color(0.012, 0.014, 0.022, 0.955)
	dark.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dark)
	var frame := MarginContainer.new()
	frame.set_anchors_preset(PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		frame.add_theme_constant_override("margin_" + side, 150)
	frame.add_theme_constant_override(&"margin_top", 70)
	frame.add_theme_constant_override(&"margin_bottom", 54)
	add_child(frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 34)
	frame.add_child(rows)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override(&"separation", 6)
	rows.add_child(_tabs)
	for i in PAGES.size():
		var tab := Button.new()
		tab.text = PAGES[i]
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(turn_to.bind(i))
		_tabs.add_child(tab)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override(&"separation", 60)
	rows.add_child(columns)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.x = 430
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	columns.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 3)
	_scroll.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 20)
	columns.add_child(right)
	_title = _label(42, 1.0)
	right.add_child(_title)
	_map = CountyMap.new()
	_map.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(_map)
	_text = _label(27, 0.86)
	right.add_child(_text)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override(&"separation", 8)
	right.add_child(_actions)
	_foot = _label(22, 0.5)
	rows.add_child(_foot)


func _label(points: int, strength: float) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", points)
	label.add_theme_color_override(&"font_color", Color(INK, strength))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


# ------------------------------------------------------------------ opening

func open(player: Player) -> void:
	_player = player
	_naming = null
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	turn_to(page)


## At the first thing the workbench has left to make.
func open_at_bench(player: Player) -> void:
	open(player)
	turn_to(PAGES.find("Bag"))
	for i in _entries.size():
		if _entries[i].label.begins_with("At the bench"):
			(_list.get_child(i) as Button).grab_focus()
			return


static func _at_bench() -> bool:
	return Conditions.met("room_bench at:hotel_room")


func shut() -> void:
	if not visible:
		return
	visible = false
	Sounds.here(get_tree(), &"page", -11.0, 0.9)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	shut_again.emit()


func turn_to(which: int) -> void:
	page = posmod(which, PAGES.size())
	Sounds.here(get_tree(), &"page", -9.0)
	_naming = null
	_at = 0
	refresh()


func entries() -> Array[Entry]:
	return _entries


## Picks an entry as if it were clicked.
func show_entry(index: int) -> void:
	_at = clampi(index, 0, maxi(_entries.size() - 1, 0))
	_show_entry()


## Presses one of the buttons of the entry that is showing.
func act(words: String) -> void:
	Sounds.here(get_tree(), &"choose", -4.0)
	_entries[_at].actions[words].call()


func refresh() -> void:
	_entries = _gather()
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for i in PAGES.size():
		(_tabs.get_child(i) as Button).modulate.a = 1.0 if i == page else 0.45
	for i in _entries.size():
		var row := Button.new()
		row.text = ("    " if _entries[i].under else "") + _entries[i].label
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.focus_entered.connect(show_entry.bind(i))
		row.mouse_entered.connect(row.grab_focus)
		row.pressed.connect(_enter_entry)
		_list.add_child(row)
	_at = clampi(_at, 0, maxi(_entries.size() - 1, 0))
	_foot.text = "%s, 2006    %s" % [Clock.date_text(), Clock.time_text()]
	if _entries:
		(_list.get_child(_at) as Button).grab_focus()
	_show_entry()


func _show_entry() -> void:
	for old in _actions.get_children():
		_actions.remove_child(old)
		old.queue_free()
	_map.visible = page == 1
	_title.visible = page != 1
	if _entries.is_empty():
		_title.text = "Nothing yet"
		_text.text = ""
		return
	var entry := _entries[_at]
	_title.text = entry.title
	_text.text = entry.text
	if page == 1:
		_map.point_at(entry.label)
	for words in entry.actions:
		var button := Button.new()
		button.text = words
		button.size_flags_horizontal = SIZE_SHRINK_BEGIN
		button.pressed.connect(entry.actions[words])
		_actions.add_child(button)


## Enter on a list entry goes to its first button.
func _enter_entry() -> void:
	if _actions.get_child_count() > 0:
		(_actions.get_child(0) as Button).grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	if pad and pad.pressed and pad.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		turn_to(page + (1 if pad.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif key and key.pressed and key.physical_keycode in [KEY_Q, KEY_E]:
		turn_to(page + (1 if key.physical_keycode == KEY_E else -1))
	else:
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ pages

func _gather() -> Array[Entry]:
	match PAGES[page]:
		"Case": return _names() if _naming else _cases()
		"Map": return _places()
		"Creatures": return _creatures()
		"Papers": return _papers()
		"Bag": return _bag()
	return _self()


func _cases() -> Array[Entry]:
	var out: Array[Entry] = []
	for case in CaseFile.all():
		if case.stage() == &"":
			continue
		var words := case.summary + "\n"
		for goal in case.goals_now():
			var done := goal.done != "" and Conditions.met(goal.done)
			words += "\n%s  %s" % ["✓" if done else "–", goal.text]
		if case.stage() == CaseFile.CLOSED:
			words += "\n\nClosed."
		var entry := Entry.new(case.title, "", words)
		if case.can_be_named():
			entry.actions["Decide what it is"] = func() -> void:
				_naming = case
				_at = 0
				refresh()
		out.append(entry)
		for clue in case.found():
			out.append(Entry.new(clue.title, "", clue.text, true))
	if Chronicle.has_flag(Bounties.READ):
		out.append(Entry.new("The sheriff's list", "", Bounties.in_words()))
	return out


## Every creature in the book, with the clues that fit it.
func _names() -> Array[Entry]:
	var out: Array[Entry] = []
	for section in Sections.of(LORE):
		if section.kind != &"creature":
			continue
		var fits: PackedStringArray = []
		for clue in _naming.found():
			if section.name in clue.points_to:
				fits.append("–  " + clue.title)
		var words := section.field(&"signs") + "\n\n" + ("Fits:\n" + "\n".join(fits) if fits else "Nothing found so far fits.")
		var entry := Entry.new(section.field(&"title"), "", words)
		entry.actions["This is what it is"] = _name_it.bind(section.name)
		out.append(entry)
	return out


func _name_it(creature: StringName) -> void:
	var case := _naming
	var answer := case.name_it(creature)
	_naming = null
	_at = 0
	refresh()
	if answer:
		_text.text = answer.text + "\n\n" + _text.text


func _creatures() -> Array[Entry]:
	var out: Array[Entry] = []
	for section in Sections.of(LORE):
		if section.kind == &"creature":
			out.append(Entry.new(section.field(&"title"), "", section.text))
		elif section.kind == &"page" and section.name in Chronicle.lore:
			out.append(Entry.new(section.field(&"title"), "", section.text, true))
	return out


func _papers() -> Array[Entry]:
	var out: Array[Entry] = []
	for paper in Papers.found():
		out.append(Entry.new(paper.field(&"title"), "", paper.text))
	return out


func _bag() -> Array[Entry]:
	var out: Array[Entry] = []
	for section in Sections.of(Goods.ITEMS):
		var many := Chronicle.count(section.name)
		if section.kind != &"item" or many == 0:
			continue
		var entry := Entry.new(section.field(&"title") + ("   %d" % many if many > 1 else ""), section.field(&"title"), section.text)
		if section.field(&"tool") == "yes" and _player.toolbelt.current() != section.name:
			entry.actions["Have it ready"] = func() -> void:
				_player.toolbelt.pick(section.name)
				refresh()
		out.append(entry)
	for recipe in Goods.recipes() + Goods.works():
		if not Conditions.met(recipe.when) or recipe.lasts and (not _at_bench() or Chronicle.has_flag(recipe.makes)):
			continue
		var parts: PackedStringArray = []
		for part in recipe.from:
			parts.append("%s   %d of %d" % [Goods.title(part), Chronicle.count(part), recipe.from[part]])
		var title := recipe.title if recipe.lasts else Goods.title(recipe.makes) + (" x%d" % recipe.count if recipe.count > 1 else "")
		var entry := Entry.new(("At the bench: " if recipe.lasts else "Make: ") + title, title, (recipe.text + "\n\n" if recipe.lasts else "") + "\n".join(parts), true)
		if Goods.can_make(recipe):
			entry.actions["Make it"] = func() -> void:
				Goods.make(recipe)
				refresh()
		out.append(entry)
	if Chronicle.trunk:
		out.append(Entry.new("In the trunk", "", "\n".join(Chronicle.trunk.keys().map(func(item: StringName) -> String: return "%s   %d" % [Goods.title(item), Chronicle.trunk[item]]))))
	return out


const STAGES: Array[String] = ["",
	"The scratch has closed. It shouldn't have, not this fast. Smells arrive before the things they come from. Three forms answer when called, and so far they go away again when told.",
	"Stronger now, all of it. The beast has opinions. People stand a little farther off without knowing why.",
	"There is very little between the two of you any more. Hold on.",
]


func _self() -> Array[Entry]:
	var out: Array[Entry] = []
	var state := "The infection is gone. So is everything that came with it." if _player.affliction.is_cured() else STAGES[Chronicle.infection]
	state += "\n\nControl: %d of 100\nHumanity: %s" % [roundi(Chronicle.control), _in_words(Chronicle.humanity, ["lost", "slipping", "holding", "strong"])]
	out.append(Entry.new("Condition", "", state))
	var views: PackedStringArray = []
	for who: Array in [[&"ashford", "Ashford"], [&"hollow_creek", "Hollow Creek"], [&"order", "The Order"], [&"pack", "The pack"]]:
		views.append("%s   %s" % [who[1], _in_words(Chronicle.standing.get(who[0], 0), ["wants you gone", "wary", "undecided", "friendly"])])
	out.append(Entry.new("What people think", "", "\n".join(views)))
	var branch := &""
	for skill in Goods.skills():
		if skill.branch != branch:
			branch = skill.branch
			out.append(Entry.new(String(branch).capitalize(), "", "%d to spend." % Chronicle.points if Chronicle.points else "Closing cases and finding things out teaches more."))
		var known := Chronicle.knows(skill.id)
		var entry := Entry.new(skill.title + ("   ✓" if known else ""), skill.title, skill.text, true)
		if not known and Chronicle.points > 0:
			entry.actions["Learn it"] = func() -> void:
				Goods.learn(skill.id)
				Sounds.here(get_tree(), &"learned", -4.0)
				refresh()
		out.append(entry)
	return out


static func _in_words(amount: int, words: Array[String]) -> String:
	return words[0] if amount <= -25 else words[1] if amount < -4 else words[2] if amount < 20 else words[3]


func _places() -> Array[Entry]:
	var out: Array[Entry] = []
	for place in CountyMap.places():
		out.append(Entry.new(place.title, "", place.text))
	return out
