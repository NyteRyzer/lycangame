class_name Interactable
extends Area3D
## Marks something the hunter can use. Put one inside any scene and connect `used`.
##
## Its position is where the hunter must look and be able to see. `reach` is how close.

signal used(player: Player)
signal prompt_changed

## What it takes to use this. Paws can still push through something marked ANYONE.
enum Needs { ANYONE, HANDS, HUMAN_HANDS }

## What using it does, such as "Open door". Shown beside the key.
@export var prompt: String = "":
	set(value):
		prompt = value
		prompt_changed.emit()
## How far away, along the ground, it can be used from.
@export var reach := 1.5
@export var enabled := true
@export var needs := Needs.HANDS
## Said instead of what it needs, where hands are not the point.
@export var refused := ""


func _init() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false


func can_interact(player: Player) -> bool:
	var to := global_position - player.global_position
	return enabled and Vector2(to.x, to.z).length() <= reach


## Why this form cannot use it, or nothing if it can.
func refusal(form: FormConfig) -> String:
	if form.hands >= (needs as int):
		return ""
	if refused:
		return refused
	return "needs hands" if needs == Needs.HANDS else "needs human hands"


func interact(player: Player) -> void:
	used.emit(player)
