class_name PlayerInput
extends Node
## Turns Input Map actions into a PlayerIntent.

const FORM_ACTIONS: Array[StringName] = [&"form_human", &"form_hybrid", &"form_wolf"]


func poll() -> PlayerIntent:
	var intent := PlayerIntent.new()
	intent.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")
	intent.sprint = Input.is_action_pressed(&"sprint")
	intent.jump = Input.is_action_just_pressed(&"jump")
	intent.dodge = Input.is_action_just_pressed(&"dodge")
	intent.interact = Input.is_action_just_pressed(&"interact")
	intent.attack = Input.is_action_just_pressed(&"attack")
	intent.sense = Input.is_action_just_pressed(&"sense")
	intent.aim = Input.is_action_pressed(&"aim")
	intent.use_tool = Input.is_action_just_pressed(&"use_tool")
	intent.next_tool = Input.is_action_just_pressed(&"next_tool")
	for i in FORM_ACTIONS.size():
		if Input.is_action_just_pressed(FORM_ACTIONS[i]):
			intent.form = i
	return intent
