class_name OnlyWhen
extends Node
## Takes the node it is under out of the map while a condition does not hold.

@export var condition := ""
## Waits until the hunter is this far off before changing anything, so nothing appears or
## disappears in plain sight. 0 changes at once.
@export var unseen_beyond := 0.0

var _there := true

@onready var _what := get_parent() as Node3D
@onready var _usual_mode := _what.process_mode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Chronicle.news.changed.connect(_look)
	_set_there(Conditions.met(condition))
	set_process(false)


func _look() -> void:
	set_process(Conditions.met(condition) != _there)


func _process(_delta: float) -> void:
	var wanted := Conditions.met(condition)
	if wanted == _there:
		set_process(false)
		return
	var hunter := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if unseen_beyond > 0.0 and hunter and hunter.global_position.distance_to(_what.global_position) < unseen_beyond:
		return
	_set_there(wanted)
	set_process(false)


## Disabled nodes also leave the physics world, so nothing bumps into them or finds them.
func _set_there(there: bool) -> void:
	_there = there
	_what.visible = there
	_what.process_mode = _usual_mode if there else Node.PROCESS_MODE_DISABLED
