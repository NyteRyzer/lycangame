class_name Costume
extends Node3D
## Dresses the model inside it differently: colours, parts left out, and things worn or held.

## Mesh name to a colour its own colours are multiplied by.
@export var tints: Dictionary[StringName, Color] = {}
@export var left_out: Array[StringName] = []
## Child nodes of this one, by name, and the bone each is fixed to.
@export var worn: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if part.name in left_out:
			part.visible = false
		elif tints.has(part.name):
			var material := part.get_active_material(0).duplicate() as BaseMaterial3D
			material.albedo_color *= tints[part.name]
			part.material_override = material
	var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for item in worn:
		var bone := BoneAttachment3D.new()
		bone.bone_name = worn[item]
		skeleton.add_child(bone)
		(get_node(NodePath(item)) as Node3D).reparent(bone, false)
