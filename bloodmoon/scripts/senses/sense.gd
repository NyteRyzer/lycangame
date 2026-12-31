class_name Sense
extends Node3D
## Something a form can perceive that the others cannot. One button turns it on and off.
## The scene is added to the hunter while that form is worn and freed when it changes.

## What the button does, for the control hints.
@export var label := ""

var active := false
var player: Player


func set_active(on: bool) -> void:
	if on != active:
		active = on
		_changed()


## Override to show or hide what this sense adds.
func _changed() -> void:
	pass
