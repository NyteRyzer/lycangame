class_name FormWheel
extends Control
## The form selector. Held open, it slows the world down; letting go changes into the form
## pointed at.

const SLOWED := 0.2
const LEAF_OFF := Color(0.03, 0.033, 0.045, 0.86)
const LEAF_ON := Color(0.93, 0.9, 0.83)
const INK := Color(0.93, 0.9, 0.83)
const DARK_INK := Color(0.05, 0.05, 0.07)
const FAINT := Color(0.93, 0.9, 0.83, 0.32)
const RADIUS := 290.0
const INNER := 96.0
## Where each form sits: left, up, right. The same way as the D-pad.
const ANGLES: Array[float] = [PI * 0.86, PI * 0.5, PI * 0.14]
const HALF := PI * 0.17

@export var font: Font
@export var title_font: Font

var _player: Player
var _picked := -1
var _aim := Vector2.ZERO
var _labels: Array[String] = ["1", "2", "3"]


func is_open() -> bool:
	return visible


func picked() -> int:
	return _picked


func open(player: Player, labels: Array[String]) -> void:
	_player = player
	_labels = labels
	_picked = -1
	_aim = Vector2.ZERO
	visible = true
	player.choosing = true
	TimeFlow.slow(&"choosing", SLOWED)
	queue_redraw()


## Closes and returns the number of the form pointed at, or -1.
func close() -> int:
	if visible:
		visible = false
		TimeFlow.let_go(&"choosing")
		if is_instance_valid(_player):
			_player.choosing = false
	return _picked


func _exit_tree() -> void:
	close()


func point(motion: Vector2) -> void:
	_aim = (_aim + motion).limit_length(120.0)
	if _aim.length() > 30.0:
		_pick(_aim)


func _process(_delta: float) -> void:
	if not visible:
		return
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length() > 0.5:
		_pick(stick)


func _pick(way: Vector2) -> void:
	var angle := Vector2(way.x, -way.y).angle()
	var best := -1
	var nearest := INF
	for i in ANGLES.size():
		var off := absf(angle_difference(angle, ANGLES[i]))
		if off < nearest and off < PI * 0.5:
			nearest = off
			best = i
	if best != _picked:
		_picked = best
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.02, 0.45))
	var centre := Vector2(size.x * 0.5, size.y * 0.62)
	for i in mini(ANGLES.size(), _player.forms.size()):
		_draw_leaf(centre, i)


func _draw_leaf(centre: Vector2, index: int) -> void:
	var form := _player.forms[index]
	var on := index == _picked
	var worn := form == _player.form
	var able := worn or _player.instinct.covers(form.instinct_cost)
	var push := 16.0 if on else 0.0
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 25:
		var angle := ANGLES[index] + lerpf(HALF, -HALF, i / 24.0)
		var way := Vector2(cos(angle), -sin(angle))
		outer.append(centre + way * (RADIUS + push))
		inner.append(centre + way * (INNER + push))
	inner.reverse()
	outer.append_array(inner)
	draw_colored_polygon(outer, LEAF_ON if on else LEAF_OFF)
	var ink := DARK_INK if on else INK if able else FAINT
	var out := Vector2(cos(ANGLES[index]), -sin(ANGLES[index]))
	var middle := centre + out * ((INNER + RADIUS) * 0.5 + push) + Vector2(out.x * 8.0, -10.0 - absf(out.x) * 11.0)
	if form.icon:
		var box := form.icon.get_size() * (118.0 / form.icon.get_height())
		draw_texture_rect(form.icon, Rect2(middle - box * 0.5 - Vector2(0, 22), box), false, ink)
	_draw_centred(title_font, form.display_name.to_upper(), middle + Vector2(0, 68), 34, ink)
	var note := "You are here" if worn else "Needs Instinct" if not able else "[%s]" % _labels[index]
	_draw_centred(font, note, middle + Vector2(0, 92), 20, Color(ink, ink.a * 0.8))


func _draw_centred(face: Font, words: String, at: Vector2, points: int, colour: Color) -> void:
	var width := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(face, at - Vector2(width * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, colour)
