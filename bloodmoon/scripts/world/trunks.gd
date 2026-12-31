class_name Trunks
extends StaticBody3D
## What there is to bump into in a wood: an upright post for every tree, made when the map
## loads so the map need not list thousands of them.

## Foot of each tree, and in w how thick it is.
@export var trees: PackedVector4Array = []
@export var height := 7.0


func _ready() -> void:
	collision_mask = 0
	var shapes: Dictionary[float, CylinderShape3D] = {}
	for tree in trees:
		var thick := snappedf(tree.w, 0.05)
		if thick not in shapes:
			shapes[thick] = CylinderShape3D.new()
			shapes[thick].radius = thick
			shapes[thick].height = height
		var trunk := create_shape_owner(self)
		shape_owner_set_transform(trunk, Transform3D(Basis.IDENTITY, Vector3(tree.x, tree.y + height * 0.5 - 0.5, tree.z)))
		shape_owner_add_shape(trunk, shapes[thick])
