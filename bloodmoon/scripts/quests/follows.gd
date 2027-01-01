class_name Follows
extends Node
## Effects that follow once a condition holds in this map, one time. For what takes more than
## one thing to come true.

@export var condition := ""
## As Effects.
@export var then := ""
@export var flag := &""


func _ready() -> void:
	Chronicle.news.changed.connect(_look)
	_look.call_deferred()


func _look() -> void:
	if is_inside_tree() and not Chronicle.has_flag(flag) and Conditions.met(condition):
		Chronicle.set_flag(flag)
		Effects.apply(then)
