class_name Resident
extends CharacterBody3D
## Somebody who lives here. Keeps a timetable, stops to talk, and runs from beasts.
##
## The timetable is lines of "hour place pose": from that hour on they are at the Marker3D of
## that name in the map, in that pose. "away" for a place means they can't be found.

const GROUP := &"residents"
const PLACES := &"places"
const AWAY := &"away"
const WALK := 1.25
const RUN := 4.4
const WALK_CLIP := 1.6
const RUN_CLIP := 3.9
const GRAVITY := 19.0
## Farther from the hunter than this nobody sees them arrive.
const UNSEEN := 34.0
## A beast is noticed this close, if there is nothing in the way.
const NOTICES := 15.0
const SCARED_FOR := 40.0
const TELLS := -3
## Walked into for this long, they step out of the way.
const PATIENCE := 0.25
## Nobody in one of these poses gets up for that.
const SETTLED: Array[StringName] = [&"Sit", &"Sit_Floor", &"Sit_Chair", &"Kneel"]

@export var full_name := ""
@export_multiline var timetable := ""
## Whose good opinion is lost when they see a beast: ashford or hollow_creek.
@export var town := &"ashford"
## Pose while there is no timetable.
@export var pose := &"Idle"
## Condition to a pose that replaces all others while it holds.
@export var poses: Dictionary[String, StringName] = {}
## They can only be found while this holds.
@export var condition := ""
## Waits until nobody is looking before leaving. Off for those who can just be gone.
@export var lingers := true
## Runs from beasts.
@export var fears_beasts := true
@export var shout := "Oh God. Oh God, what is that?"

var _rows: Array[Row] = []
var _here := Vector3.ZERO
var _facing := 0.0
var _wants := 0.0
var _path := PackedVector3Array()
var _path_in := 0.0
var _place: Marker3D
var _pose := &""
var _playing := &""
var _talking := false
var _scared := 0.0
var _stuck := 0.0
var _leaned_on := 0.0
var _aside := 0.0
var _aside_to := Vector3.ZERO
var _gone := false
var _began := false
var _player: AnimationPlayer
var _steps := Steps.new(self, 0.68, 1.2, -4.0)

@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $Shape
@onready var _talk: Interactable = get_node_or_null("Interactable")


class Row:
	extends RefCounted
	var from := 0.0
	var place := &""
	var pose := &"Idle"


func _ready() -> void:
	add_to_group(GROUP)
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_facing = global_rotation.y
	global_rotation = Vector3.ZERO
	_model.rotation.y = _facing
	_wants = _facing
	_here = global_position
	for line in timetable.split("\n", false):
		var words := line.strip_edges().split(" ", false)
		var row := Row.new()
		row.from = words[0].to_float()
		row.place = StringName(words[1])
		row.pose = StringName(words[2]) if words.size() > 2 else &"Idle"
		_rows.append(row)
	if _talk:
		_talk.prompt = "Talk to %s" % full_name
		var talker := get_node_or_null("Talker") as Talker
		if talker:
			_talk.used.connect(func(_who: Player) -> void: _talking = true)
			talker.finished.connect(func(_all: bool) -> void: _talking = false)


## What they should be doing at this hour.
func row_now() -> Row:
	if _rows.is_empty():
		return null
	var best := _rows[-1]
	for row in _rows:
		if row.from <= Clock.hours():
			best = row
	return best


func is_scared() -> bool:
	return _scared > 0.0


func is_away() -> bool:
	return _gone


func _physics_process(delta: float) -> void:
	_keep_time(not _began)
	_began = true
	if _gone:
		return
	_scared -= delta
	var hunter := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if hunter and not _talking and fears_beasts:
		_look_out_for(hunter)
	_aside -= delta
	if hunter and not _talking and not is_scared():
		_make_way(hunter, delta)
	var target := _place.global_position if _place else _here
	var flat := target - global_position
	flat.y = 0.0
	var speed := 0.0
	if _talking and hunter:
		var to := hunter.global_position - global_position
		_wants = atan2(to.x, to.z)
	elif is_scared() and hunter:
		speed = _run_from(hunter, delta)
	elif _aside > 0.0:
		speed = _step_aside(delta)
	elif flat.length() > 0.45:
		speed = _walk_to(target, WALK, delta)
	else:
		_wants = _place.global_rotation.y if _place else _facing
	if speed == 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
	_facing = rotate_toward(_facing, _wants, (7.0 if speed > 0.0 else 4.0) * delta)
	_model.rotation.y = _facing
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if speed > 0.0:
		Footwork.step_up(self, 0.35, delta)
	if speed > 0.0 or not is_on_floor():
		move_and_slide()
	_show(speed)
	_steps.update(delta, speed, RUN, is_on_floor())


# --------------------------------------------------------------- where to be

func _keep_time(at_once: bool) -> void:
	if not Conditions.met(condition):
		if not _gone and (at_once or not lingers or _is_unseen(global_position)):
			_vanish(true)
			_place = null
		return
	var row := row_now()
	if row == null:
		_pose = pose
		if _gone:
			_vanish(false)
		return
	_pose = row.pose
	if _place and _place.name == row.place or _gone and row.place == AWAY:
		return
	if row.place == AWAY:
		if at_once or _is_unseen(global_position):
			_vanish(true)
		return
	for marker: Marker3D in get_tree().get_nodes_in_group(PLACES):
		if marker.name == row.place and owner_of(marker) == owner_of(self):
			_place = marker
			if at_once or _gone or _is_unseen(global_position) and _is_unseen(marker.global_position):
				_put_at(marker)
			return


static func owner_of(node: Node) -> Node:
	return node.owner if node.owner else node.get_parent()


func _is_unseen(at: Vector3) -> bool:
	var hunter := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return hunter == null or hunter.global_position.distance_to(at) > UNSEEN


## Moves here for good, as when something that was them went down here.
func settle_at(point: Vector3, turned: float) -> void:
	_here = point
	_facing = turned
	_wants = turned
	global_position = point
	reset_physics_interpolation()


func _put_at(marker: Marker3D) -> void:
	_vanish(false)
	global_position = marker.global_position
	_facing = marker.global_rotation.y
	_wants = _facing
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _vanish(gone: bool) -> void:
	_gone = gone
	visible = not gone
	_shape.disabled = gone
	if _talk:
		_talk.enabled = not gone


# ------------------------------------------------------------------- moving

func _walk_to(point: Vector3, speed: float, delta: float) -> float:
	_path_in -= delta
	if _path_in <= 0.0:
		_path_in = 0.8
		_path = Paths.between(self, point)
	while _path.size() > 1 and _flat(_path[0] - global_position).length() < 0.4:
		_path.remove_at(0)
	var to := _flat((_path[0] if _path else point) - global_position)
	if to.length() < 0.1:
		return 0.0
	_wants = atan2(to.x, to.z)
	var flat := _flat(velocity).move_toward(to.normalized() * speed, 8.0 * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	_stuck = _stuck + delta if _flat(get_real_velocity()).length() < 0.15 else 0.0
	if _stuck > 6.0 and _place and _is_unseen(global_position):
		_stuck = 0.0
		_put_at(_place)
	return speed


## Lets by somebody who keeps walking into them.
func _make_way(hunter: Player, delta: float) -> void:
	var to := _flat(global_position - hunter.global_position)
	var close := hunter.form.radius + (_shape.shape as CylinderShape3D).radius
	if _aside > 0.0:
		if to.length() < close + 0.5:
			_aside = 1.0  # not back into the gap while they are still in it
		return
	var way := hunter.wish()
	var towards := way.normalized().dot(to.normalized())
	var held_up := _flat(hunter.get_real_velocity()).length() < 0.4
	if _clip() in SETTLED or way.length() < 0.3 or to.length() > close + 0.2 or towards < (0.05 if held_up else 0.5):
		_leaned_on = 0.0
		return
	_leaned_on += delta
	if _leaned_on < PATIENCE:
		return
	_leaned_on = 0.0
	way = way.normalized()
	var side := way.cross(Vector3.UP)
	if side.dot(to) < 0.0:
		side = -side
	for each: Vector3 in [side, (side + way).normalized(), (way - side).normalized(), -side, way]:
		var step := each * (close + 0.3)
		if not test_move(global_transform, step) and _has_floor(global_position + step):
			_aside = 1.0
			_aside_to = global_position + step
			return


func _has_floor(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point + Vector3.DOWN * 0.5, Player.WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _step_aside(delta: float) -> float:
	var to := _flat(_aside_to - global_position)
	if to.length() < 0.08:
		return 0.0
	_wants = atan2(to.x, to.z)
	var flat := _flat(velocity).move_toward(to.normalized() * WALK * 1.3, 14.0 * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	return WALK


func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


func _look_out_for(hunter: Player) -> void:
	if is_scared() or hunter.is_human() or hunter.global_position.distance_to(global_position) > NOTICES:
		return
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, hunter.chest(), Player.WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		return
	_scared = SCARED_FOR
	Sounds.from(self, &"hurt", -6.0, 50.0, 1.25)
	if _talk:
		_talk.enabled = false
	var hud := Hud.of(self)
	if hud:
		hud.say("%s: %s" % [full_name if full_name else "Somebody", shout])
	Chronicle.add_standing(town, TELLS)
	Chronicle.add_humanity(-1)


func _run_from(hunter: Player, delta: float) -> float:
	var from := _flat(global_position - hunter.global_position)
	if from.length() > 26.0 or hunter.is_human() and from.length() > 9.0:
		if hunter.is_human():
			_scared = minf(_scared, 4.0)
		if _scared <= delta and _talk:
			_talk.enabled = true
		_wants = atan2(-from.x, -from.z)
		return 0.0
	if _scared <= delta and _talk:
		_talk.enabled = true
	if _stuck > 0.5:
		from = from.rotated(Vector3.UP, 1.2)
	return _walk_to(global_position + from.normalized() * 7.0, RUN, delta)


## The pose they hold when nothing else is going on.
func _clip() -> StringName:
	for when in poses:
		if Conditions.met(when):
			return poses[when]
	return _pose


func _show(speed: float) -> void:
	var clip := _clip()
	var rate := 1.0
	if speed > WALK + 0.1:
		clip = &"Sprint"
		rate = speed / RUN_CLIP
	elif speed > 0.0:
		clip = &"Walk"
		rate = speed / WALK_CLIP
	elif is_scared():
		clip = &"Idle"
	elif _talking and clip in [&"Idle", &"Arms_Folded", &"Lean", &"Phone", &"Work", &"Water"]:
		clip = &"Talk"
	if not _player.has_animation(clip):
		clip = &"Idle"
	if clip != _playing:
		_playing = clip
		_player.play(clip, 0.3)
	_player.speed_scale = rate
