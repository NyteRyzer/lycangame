extends TestCase
## The hunter is built by tools/build_hunter.py. These checks catch a bad rebuild.

const LOOPS: Array[String] = ["Idle", "Walk", "Sprint", "Jump_Air", "Slide_Hold", "Phone", "Read"]
const ONE_SHOTS: Array[String] = ["Jump_Start", "Jump_Land", "Slide_Start", "Slide_Exit", "Climb"]
## Ankle and toe joint heights when standing flat.
const ANKLE_REST := 0.086
const TOE_REST := 0.015

var model: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D


func _ready() -> void:
	model = (load("res://assets/characters/hunter/hunter.glb") as PackedScene).instantiate()
	add_child(model)
	player = model.find_child("AnimationPlayer") as AnimationPlayer
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]


func test_has_every_clip() -> void:
	for clip in LOOPS + ONE_SHOTS:
		check(player.has_animation(clip), "missing clip " + clip)
	for clip in LOOPS:
		check(player.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, clip + " should loop")


func test_height_is_human() -> void:
	var top := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("Head"))
	near(top.origin.y + 0.21, 1.81, 0.06, "height")


func test_wears_clothes() -> void:
	for part in ["Jacket", "Jeans", "Boots", "Hair", "Beard"]:
		check(model.find_children(part, "MeshInstance3D", true, false).size() == 1, "missing " + part)


func test_walk_keeps_a_foot_on_the_ground() -> void:
	var worst := 0.0
	for height in _lowest_foot("Walk"):
		worst = maxf(worst, absf(height))
	check(worst <= 0.04, "walking feet float or sink by %.3f m" % worst)


func test_sprint_leaves_the_ground() -> void:
	var heights := _lowest_foot("Sprint")
	check(heights.max() > 0.05, "sprint never leaves the ground")
	check(heights.min() > -0.04, "sprint feet sink by %.3f m" % heights.min())
	check(heights.min() < 0.04, "sprint never touches the ground")


## Lowest point of either foot above the ground, sampled through a clip.
func _lowest_foot(clip: String) -> Array[float]:
	var heights: Array[float] = []
	player.play(clip)
	for i in 24:
		player.seek(player.get_animation(clip).length * i / 24.0, true)
		player.advance(0.0)
		var lowest := INF
		for side in ["l", "r"]:
			lowest = minf(lowest, _bone_height("foot_" + side) - ANKLE_REST)
			lowest = minf(lowest, _bone_height("ball_" + side) - TOE_REST)
		heights.append(lowest)
	return heights


func _bone_height(bone: String) -> float:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))).origin.y
