class_name Blow
extends RefCounted
## What a Hittable is told when it is struck.

var power: float
var direction: Vector3
var from: Player


func _init(how_hard: float, which_way: Vector3, who: Player) -> void:
	power = how_hard
	direction = which_way
	from = who
