class_name Toolbelt
extends Node
## The tool the hunter has ready, and what using it does. Aimed tools are used through
## AimState instead.

signal changed

const AIMED: Array[StringName] = [&"camera", &"revolver"]
const SUPPRESSED_FOR := 90.0
const BANDAGE := 5.0
const WOLFSBANE_REACH := 4.5
const SALT_REACH := 4.0
const HEARD: Dictionary[StringName, StringName] = {&"bandage": &"bandage", &"suppressant": &"bottle", &"wolfsbane": &"sizzle", &"salt": &"salt", &"trap": &"reload"}

@export var smoke_effect: PackedScene
@export var salt_effect: PackedScene
@export var trap: PackedScene

@onready var _player: Player = owner


func _ready() -> void:
	Chronicle.news.changed.connect(func() -> void: changed.emit())


## The one in use. Falls back to another when it has run out.
func current() -> StringName:
	var have := Goods.tools()
	if have.is_empty():
		return &""
	return Chronicle.tool if Chronicle.tool in have else have[0]


func pick(tool: StringName) -> void:
	Chronicle.tool = tool
	changed.emit()


func next() -> void:
	var have := Goods.tools()
	if have:
		pick(have[(have.find(current()) + 1) % have.size()])


func is_aimed() -> bool:
	return current() in AIMED


func rounds() -> int:
	return Chronicle.count(&"rounds") + Chronicle.count(&"silver_rounds")


## Uses up one of the current tool. False, with a word why, if it can't be used now.
func use() -> bool:
	var tool := current()
	if not _player.is_human():
		return _refuse("Needs human hands")
	match tool:
		&"":
			return false
		&"bandage":
			if _player.health.share() >= 1.0:
				return _refuse("Nothing to patch up")
			_player.health.amount += BANDAGE * (2.0 if Chronicle.knows(&"field_medic") else 1.0)
		&"suppressant":
			_player.affliction.suppress(SUPPRESSED_FOR)
		&"wolfsbane":
			_release(&"wolfsbane", WOLFSBANE_REACH, smoke_effect)
		&"salt":
			_release(&"salt", SALT_REACH, salt_effect)
		&"trap":
			var set_down := trap.instantiate() as Node3D
			_player.get_parent().add_child(set_down)
			set_down.global_position = _player.global_position + _player.facing_direction() * 0.9
		_:
			return _refuse("Hold %s to aim" % InputPrompt.label_for(&"aim", false))
	Sounds.at(_player, HEARD[tool], -6.0)
	Chronicle.give(tool, -1)
	return true


func _refuse(why: String) -> bool:
	var hud := Hud.of(_player)
	if hud:
		hud.say(why)
	return false


## Something that spreads around the hunter and does its work on whoever it touches.
func _release(kind: StringName, reach: float, effect: PackedScene) -> void:
	if effect:
		OneShot.play(effect, _player.get_parent(), _player.global_position)
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		var to := enemy.global_position - _player.global_position
		if to.length() < reach:
			enemy.breathe(kind, _player)
