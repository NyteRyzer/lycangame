class_name Hittable
extends Area3D
## Marks something that can be struck. Put one inside any scene and connect `struck`.

signal struck(blow: Blow)

## Whose this is. Blows pass by anything on the same side as whoever throws them.
@export var side := &""


func _init() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
