class_name OpensCase
extends Node
## Things that follow from being in this map for the first time.

## As Effects.
@export var effects := ""
@export var flag := &""


func _ready() -> void:
	if not Chronicle.has_flag(flag):
		Chronicle.set_flag(flag)
		Effects.apply(effects)
