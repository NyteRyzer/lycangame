class_name Ending
extends Control
## What became of everybody, a page at a time, then the credits, then the menu.

const WORDS := "res://data/endings.txt"
const MENU := "res://scenes/ui/main_menu.tscn"
const FADE := 1.1

var _page := -1
var _pages: Array[String] = []
var _moving := false

@onready var _text: Label = %Text
@onready var _more: Label = %More


func _ready() -> void:
	_pages = pages()
	Score.want(get_tree(), &"music_menu" if Conditions.met("ending_pack|ending_lead") else &"music_morning", -8.0, 4.0)
	_text.modulate.a = 0.0
	_more.text = "[%s]" % InputPrompt.label_for(&"interact", false)
	_next()


## Every page as it reads with how things went.
static func pages() -> Array[String]:
	var out: Array[String] = []
	var page: Array[String] = []
	for line in FileAccess.get_file_as_string(WORDS).split("\n"):
		line = line.strip_edges()
		if line.begins_with("#"):
			continue
		if line == "[page]":
			if page:
				out.append("\n\n".join(page))
			page = []
		elif line.begins_with("{"):
			if Conditions.met(line.get_slice("}", 0).substr(1)):
				page.append(line.get_slice("}", 1).strip_edges())
		elif line:
			page.append(line)
	if page:
		out.append("\n\n".join(page))
	return out


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept"):
		_next()


func _next() -> void:
	if _moving:
		return
	_moving = true
	var tween := create_tween()
	if _page >= 0:
		tween.tween_property(_text, "modulate:a", 0.0, FADE * 0.5)
		await tween.finished
		tween = create_tween()
	_page += 1
	if _page >= _pages.size():
		get_tree().change_scene_to_file(MENU)
		return
	_text.text = _pages[_page]
	Sounds.here(get_tree(), &"page", -18.0, 0.8)
	tween.tween_property(_text, "modulate:a", 1.0, FADE)
	await tween.finished
	_moving = false


func page() -> int:
	return _page
