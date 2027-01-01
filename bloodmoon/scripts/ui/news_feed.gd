class_name NewsFeed
extends VBoxContainer
## Tells of clues, cases and things picked up, at the edge of the view, for a few seconds.

const STAYS := 5.0
const AT_ONCE := 4


func _ready() -> void:
	Chronicle.news.clue_found.connect(_on_clue)
	Chronicle.news.case_changed.connect(_on_case)
	Chronicle.news.given.connect(_on_given)
	Chronicle.news.stowed.connect(func(id: StringName, count: int) -> void: tell(Goods.title(id) + ("   %d" % count if count > 1 else ""), "In the trunk"))
	Chronicle.news.point_earned.connect(func() -> void: tell("A skill to learn", "In the journal, under Self"))
	Chronicle.news.slept.connect(func() -> void: Sounds.here(get_tree(), &"sleep", -7.0))


func tell(title: String, more := "") -> void:
	var row := Label.new()
	row.text = title + ("\n" + more if more else "")
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_theme_font_size_override(&"font_size", 23)
	row.add_theme_constant_override(&"line_spacing", 0)
	row.modulate.a = 0.0
	add_child(row)
	move_child(row, 0)
	while get_child_count() > AT_ONCE:
		var oldest := get_child(-1)
		remove_child(oldest)
		oldest.queue_free()
	var tween := row.create_tween()
	tween.tween_property(row, "modulate:a", 1.0, 0.25)
	tween.tween_interval(STAYS)
	tween.tween_property(row, "modulate:a", 0.0, 0.8)
	tween.tween_callback(row.queue_free)


func said() -> String:
	var out: PackedStringArray = []
	for row: Label in get_children():
		out.append(row.text)
	return "\n".join(out)


func _on_clue(id: StringName) -> void:
	var clue := CaseFile.clue_named(id)
	if clue:
		tell("Clue: " + clue.title)
		Sounds.here(get_tree(), &"clue", -7.0)


func _on_case(id: StringName, stage: StringName) -> void:
	var case := CaseFile.named(id)
	if case == null:
		return
	match stage:
		CaseFile.OPEN:
			tell("New case", case.title)
			Sounds.here(get_tree(), &"clue", -7.0, 0.8)
		CaseFile.CLOSED:
			tell("Case closed", case.title)
			Sounds.here(get_tree(), &"closed_case", -6.0)


func _on_given(id: StringName, count: int) -> void:
	if count > 0:
		tell(Goods.title(id) + (" x%d" % count if count > 1 else ""))
