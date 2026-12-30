class_name PlayerState
extends RefCounted
## One thing the body can be doing. The player calls update() on the current state only.

var player: Player


func _init(owner_player: Player) -> void:
	player = owner_player


func enter(_data: Variant) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass
