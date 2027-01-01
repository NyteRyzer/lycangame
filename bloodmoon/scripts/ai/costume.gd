class_name Costume
extends Node3D
## Dresses the model inside it differently: colours, parts left out, and things worn or held.

## Mesh name to a colour its own colours are multiplied by.
@export var tints: Dictionary[StringName, Color] = {}
@export var left_out: Array[StringName] = []
## Of the clothes and hair a model comes with, only these. Empty for all of them.
@export var wears: Array[StringName] = []
@export var skin: Texture2D
## Shines through everything they have on, where it is light.
@export var embers: Texture2D
@export var ember_strength := 2.4
## Seen whatever is worn.
const ALWAYS: Array[StringName] = [&"Body", &"Eyes", &"Eyebrows"]

## Child nodes of this one, by name, and the bone each is fixed to.
@export var worn: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not is_ancestor_of(part) or _is_worn(part):
			continue
		if part.name in left_out or wears and part.name not in wears and part.name not in ALWAYS:
			part.queue_free()  # rather than hidden, so nothing keeps moving it
			continue
		if skin and part.name in [&"Body", &"Legs"]:
			var own := part.get_active_material(0).duplicate() as BaseMaterial3D
			own.albedo_texture = skin
			own.albedo_color *= tints.get(part.name, Color.WHITE)
			part.material_override = own
		elif tints.has(part.name):
			var material := part.get_active_material(0).duplicate() as BaseMaterial3D
			material.albedo_color *= tints[part.name]
			part.material_override = material
		if embers and part.name != &"Eyebrows":
			_kindle(part)
	var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for item in worn:
		var bone := BoneAttachment3D.new()
		bone.bone_name = worn[item]
		skeleton.add_child(bone)
		(get_node(NodePath(item)) as Node3D).reparent(bone, false)


func _kindle(part: MeshInstance3D) -> void:
	var material := (part.material_override if part.material_override else part.get_active_material(0)).duplicate() as BaseMaterial3D
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_texture = embers
	material.emission_energy_multiplier = ember_strength
	part.material_override = material


func _is_worn(part: Node) -> bool:
	return worn.keys().any(func(item: StringName) -> bool:
		var thing := get_node(NodePath(item))
		return thing == part or thing.is_ancestor_of(part))
