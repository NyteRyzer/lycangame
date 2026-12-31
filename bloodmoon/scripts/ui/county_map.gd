class_name CountyMap
extends Control
## The map in the journal, drawn from data/places.txt. Places appear once heard of.

const PLACES := "res://data/places.txt"
const PAPER := Color(0.72, 0.68, 0.58)
const INK := Color(0.13, 0.12, 0.11)
const RED := Color(0.62, 0.10, 0.07)

class Place:
	extends RefCounted
	var id: StringName
	var title: String
	var text: String
	## In the map's own measure, 0 to 100 across and 0 to 62 down.
	var at: Vector2
	var map: String

var _pointed := ""


static func places() -> Array[Place]:
	var out: Array[Place] = []
	for section in Sections.of(PLACES):
		if section.kind == &"place" and Conditions.met(section.field(&"when")):
			out.append(_place(section))
	return out


static func _place(section: Sections.Section) -> Place:
	var place := Place.new()
	place.id = section.name
	place.title = section.field(&"title")
	place.text = section.text
	place.map = section.field(&"map")
	var at := section.field(&"at").split_floats(" ")
	place.at = Vector2(at[0], at[1])
	return place


func point_at(title: String) -> void:
	_pointed = title
	queue_redraw()


func _draw() -> void:
	var unit := minf(size.x / 100.0, size.y / 62.0)
	var sheet := Vector2(100, 62) * unit
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, sheet), PAPER)
	for i in 5:  # folds
		draw_line(Vector2(sheet.x * i / 4.0, 0), Vector2(sheet.x * i / 4.0, sheet.y), Color(INK, 0.09), 2.0)
	draw_line(Vector2(0, sheet.y * 0.5), Vector2(sheet.x, sheet.y * 0.5), Color(INK, 0.09), 2.0)
	for section in Sections.of(PLACES):
		if section.kind in [&"road", &"water", &"ridge"] and Conditions.met(section.field(&"when")):
			var numbers := section.field(&"line").split_floats(" ", false)
			var points: PackedVector2Array = []
			for i in range(0, numbers.size(), 2):
				points.append(Vector2(numbers[i], numbers[i + 1]) * unit)
			var look := Color(0.30, 0.38, 0.44) if section.kind == &"water" else Color(INK, 0.75 if section.kind == &"road" else 0.3)
			draw_polyline(points, look, unit * (0.8 if section.kind == &"water" else 0.5), true)
	var here := (get_tree().current_scene.scene_file_path if get_tree().current_scene else "").get_file().get_basename()
	var goal := _goal_map()
	var font := get_theme_default_font()
	for place in places():
		var at := place.at * unit
		var on := place.title == _pointed
		draw_circle(at, unit * (0.95 if on else 0.7), RED if place.map == here else INK)
		if place.map == goal and goal:
			draw_arc(at, unit * 1.7, 0, TAU, 28, RED, 2.5, true)
		draw_string(font, at + Vector2(unit * 1.6, unit * 0.7), place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(unit * (2.7 if on else 2.3)), INK)


static func _goal_map() -> String:
	for case in CaseFile.all():
		if case.stage() in [CaseFile.OPEN, CaseFile.HUNT] and case.next_goal():
			return case.next_goal().map
	return ""
