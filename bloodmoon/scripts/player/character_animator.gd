class_name CharacterAnimator
extends Node
## Plays clips by role ("walk", "climb") so the rest of the code never names a clip.
## Which clip fills a role is set per form, in FormConfig.clips.

const LOCOMOTION: Array[StringName] = [&"idle", &"walk", &"sprint"]

var _form: FormConfig
var _player: AnimationPlayer
var _role: StringName = &""
var _hand: BoneAttachment3D
## While above zero, a landing or slide recovery keeps playing over the top of idle.
var _hold_for := 0.0


func use_model(model: Node, form: FormConfig) -> void:
	_form = form
	_player = model.find_child("AnimationPlayer") as AnimationPlayer
	_role = &""
	_hold_for = 0.0
	_hand = null


## A point that moves with the palm of the right hand.
func hand() -> Node3D:
	if _hand == null:
		var skeleton: Skeleton3D = _player.get_parent().find_children("*", "Skeleton3D", true, false)[0]
		_hand = BoneAttachment3D.new()
		_hand.bone_name = _form.hand_bone
		skeleton.add_child(_hand)
	return _hand


## Clips can also be asked for by name. Attacks do, because each form has its own.
func play_clip(clip: StringName, blend: float, rate: float) -> void:
	_hold_for = 0.0
	_role = clip
	_player.clear_queue()
	_player.speed_scale = rate
	_player.play(clip, blend)


func length_of(clip: StringName) -> float:
	return _player.get_animation(clip).length


## Holds the current pose, then carries on from it.
func set_frozen(frozen: bool) -> void:
	_player.active = not frozen


## What was last asked for: a role, or a clip played by name.
func current_role() -> StringName:
	return _role


func has_role(role: StringName) -> bool:
	return _form.clips.has(role) and _player.has_animation(_form.clips[role])


func clip_length(role: StringName) -> float:
	return _player.get_animation(_form.clips[role]).length


func play(role: StringName, blend: float = 0.2, rate: float = 1.0) -> void:
	_hold_for = 0.0
	_start(role, blend, rate)


## Runs a clip from its end to its start, to take this long.
func play_back(role: StringName, time: float) -> void:
	_hold_for = 0.0
	_role = role
	_player.clear_queue()
	_player.speed_scale = clip_length(role) / time
	_player.play_backwards(_form.clips[role], 0.1)


## Plays once the current clip ends.
func queue(role: StringName) -> void:
	_player.queue(_form.clips[role])


## Plays a clip that standing still will not interrupt for a moment. Walking off does.
func play_over(role: StringName, hold: float, rate: float = 1.0) -> void:
	_start(role, 0.1, rate)
	_hold_for = hold


## Idle, walk or sprint to match a ground speed, with the feet keeping pace.
func show_locomotion(speed: float) -> void:
	if _hold_for > 0.0:
		_hold_for -= get_physics_process_delta_time()
		return
	var role: StringName = &"idle"
	var rate := 1.0
	if speed > (_form.walk_speed + _form.sprint_speed) * 0.5:
		role = &"sprint"
		rate = speed / _form.sprint_clip_speed
	elif speed > 0.15:
		role = &"walk"
		rate = maxf(speed / _form.walk_clip_speed, 0.5)
	if role == _role:
		_player.speed_scale = rate
		return
	var in_step := _role in LOCOMOTION and _role != &"idle" and role != &"idle"
	var phase := _player.current_animation_position / _player.current_animation_length if in_step else 0.0
	_start(role, 0.25, rate)
	if in_step:  # both clips start on the left heel, so matching phase keeps the legs together
		_player.seek(phase * _player.current_animation_length)


func _start(role: StringName, blend: float, rate: float) -> void:
	_role = role
	_player.clear_queue()
	_player.speed_scale = rate
	_player.play(_form.clips[role], blend)
