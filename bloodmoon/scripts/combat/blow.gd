class_name Blow
extends RefCounted
## What a Hittable is told when it is struck.

var power: float
var direction: Vector3
## Whoever threw it.
var from: Node3D
## How much of the power goes into knocking the other off balance.
var weight: float
## What it is made of: &"" for claws and fists, or lead, silver, iron, salt.
var kind: StringName


func _init(how_hard: float, which_way: Vector3, who: Node3D, how_heavy := 1.0, what_of := &"") -> void:
	power = how_hard
	direction = which_way
	from = who
	weight = how_heavy
	kind = what_of


## Speed the struck body is pushed away at.
func push() -> float:
	return clampf(0.8 + power * weight * 0.55, 0.0, 6.0)
