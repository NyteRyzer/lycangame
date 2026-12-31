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
var aim := false
var use_tool := false
var next_tool := false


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
	intent.aim = aim
	intent.use_tool = use_tool
	intent.next_tool = next_tool
	jump = false
	dodge = false
	interact = false
	attack = false
	sense = false
	form = -1
	use_tool = false
	next_tool = false
	return intent
