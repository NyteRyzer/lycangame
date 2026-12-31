class_name BodyStrain
extends SkeletonModifier3D
## Swells or shrinks single bones on top of whatever clip is playing, for a body that is
## turning into another one.

## Bone name to how much larger it is at full strain. Bones further out follow.
var growth: Dictionary[StringName, float] = {}
var amount := 0.0


## The one on a model, put there the first time it is asked for.
static func of(model: Node) -> BodyStrain:
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for child in skeleton.get_children():
		if child is BodyStrain:
			return child
	var made := BodyStrain.new()
	skeleton.add_child(made)
	return made


func _process_modification() -> void:
	if absf(amount) < 0.001:
		return
	var skeleton := get_skeleton()
	for bone in growth:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			skeleton.set_bone_pose_scale(index, skeleton.get_bone_pose_scale(index) * lerpf(1.0, growth[bone], amount))
