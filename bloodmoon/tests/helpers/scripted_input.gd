extends RefCounted
## Stands in for a person at the controls. Presses last for one physics step.

var move := Vector2.ZERO
var sprint := false
var jump := false
var dodge := false
var interact := false


func poll() -> PlayerIntent:
	var intent := PlayerIntent.new()
	intent.move = move
	intent.sprint = sprint
	intent.jump = jump
	intent.dodge = dodge
	intent.interact = interact
	jump = false
	dodge = false
	interact = false
	return intent
