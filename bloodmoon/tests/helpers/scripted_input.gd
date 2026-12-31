extends RefCounted
## Stands in for a person at the controls. Presses last for one physics step.

var move := Vector2.ZERO
var sprint := false
var jump := false
var dodge := false
var interact := false
var attack := false
var sense := false
var form := -1


func poll() -> PlayerIntent:
	var intent := PlayerIntent.new()
	intent.move = move
	intent.sprint = sprint
	intent.jump = jump
	intent.dodge = dodge
	intent.interact = interact
	intent.attack = attack
	intent.sense = sense
	intent.form = form
	jump = false
	dodge = false
	interact = false
	attack = false
	sense = false
	form = -1
	return intent
