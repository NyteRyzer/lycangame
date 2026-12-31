class_name ArmAim
extends SkeletonModifier3D
## Lifts the right arm toward where the hunter is aiming, over whatever clip is playing.

const UPPER := &"upperarm_r"
const LOWER := &"lowerarm_r"
const HAND := &"hand_r"

## 0 leaves the arm alone.
var amount := 0.0
## Where to point, in the world.
var direction := Vector3.FORWARD


func _process_modification() -> void:
	if amount < 0.01:
		return
	var skeleton := get_skeleton()
	var way := (skeleton.global_basis.inverse() * direction).normalized()
	_point(skeleton, skeleton.find_bone(UPPER), skeleton.find_bone(LOWER), (way + Vector3(0.0, -0.10, 0.0)).normalized())
	_point(skeleton, skeleton.find_bone(LOWER), skeleton.find_bone(HAND), (way + Vector3(0.0, 0.05, 0.0)).normalized())


func _point(skeleton: Skeleton3D, bone: int, tip: int, way: Vector3) -> void:
	if bone < 0 or tip < 0:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(tip).origin - pose.origin).normalized()
	var turned := Basis(Quaternion(now, way)) * pose.basis
	skeleton.set_bone_global_pose(bone, Transform3D(pose.basis.slerp(turned.orthonormalized(), amount), pose.origin))
