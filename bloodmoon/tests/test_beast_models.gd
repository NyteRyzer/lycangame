extends TestCase
## The hybrid and wolf are built by tools/build_beasts.py. These checks catch a bad rebuild.

const PAWS: Dictionary[String, Array] = {
	"hybrid": ["ball_l", "ball_r"], "wolf": ["palm_l", "palm_r", "ball_l", "ball_r"],
}
## Height of the paw joints when planted.
const PLANTED := {"hybrid": 0.05, "wolf": 0.055}

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _form: FormConfig


func _open(which: String) -> void:
	_form = load("res://data/forms/%s.tres" % which)
	var model := _form.model.instantiate()
	add_child(model)
	_player = model.find_child("AnimationPlayer") as AnimationPlayer
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]


func test_sizes() -> void:
	_open("hybrid")
	near(_fur().get_aabb().end.y, 2.1, 0.05, "hybrid height stood straight")
	check(_top("Idle") + 0.25 < _form.stand_height, "its hunched head should fit inside its body shape")
	_open("wolf")
	near(_joint("clavicle_l").y, 1.1, 0.05, "wolf shoulder height")


func test_wears_fur() -> void:
	for which: String in PAWS:
		_open(which)
		check(_fur() != null, which + " should have a coat")
		check(_fur().cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "shells should cast no shadow")


func test_walking_paws_stay_on_the_ground() -> void:
	for which: String in PAWS:
		_open(which)
		for clip: String in ["Walk", "Idle"]:
			for height in _lowest(clip, which):
				check(absf(height) < 0.035, "%s %s: lowest paw is %.3f m off" % [which, clip, height])


func test_running_leaves_the_ground_and_lands_on_it() -> void:
	for which: String in PAWS:
		_open(which)
		var heights := _lowest("Sprint", which)
		check(heights.max() > 0.03, "%s never leaves the ground" % which)
		check(absf(heights.min()) < 0.04, "%s lands %.3f m off" % [which, heights.min()])


## A planted paw should move back exactly as fast as the body moves on.
func test_planted_paws_match_the_stated_speed() -> void:
	for which: String in PAWS:
		_open(which)
		for pair: Array in [["Walk", _form.walk_clip_speed], ["Sprint", _form.sprint_clip_speed]]:
			var speeds: Array[float] = []
			var length := _player.get_animation(pair[0]).length
			var step := length / 60.0
			for paw: String in PAWS[which]:
				for i in 60:
					_pose(pair[0], step * i)
					var before := _joint(paw)
					_pose(pair[0], fmod(step * (i + 1), length))
					var after := _joint(paw)
					if maxf(before.y, after.y) < PLANTED[which] + 0.02 and after.z < before.z:
						speeds.append((before.z - after.z) / step)
			speeds.sort()
			var middle := speeds[speeds.size() / 2] if speeds else 0.0
			near(middle, pair[1], (pair[1] as float) * 0.2, "%s %s speed" % [which, pair[0]])


func _fur() -> MeshInstance3D:
	return _skeleton.get_parent().find_child("Fur", true, false) as MeshInstance3D


func _lowest(clip: String, which: String) -> Array[float]:
	var out: Array[float] = []
	for i in 24:
		_pose(clip, _player.get_animation(clip).length * i / 24.0)
		var low := INF
		for paw: String in PAWS[which]:
			low = minf(low, _joint(paw).y - (PLANTED[which] as float))
		out.append(low)
	return out


func _pose(clip: String, time: float) -> void:
	_player.play(clip)
	_player.seek(time, true)
	_player.advance(0.0)


func _top(clip: String) -> float:
	_pose(clip, 0.0)
	return _joint("Head").y


func _joint(bone: String) -> Vector3:
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))).origin
