class_name ThirdPersonCamera
extends Node3D
## Follows over the hunter's shoulder and moves in rather than pass through a wall.
##
## Runs every drawn frame, not every physics step, so looking around stays smooth on any
## monitor. It reads the hunter's interpolated position for the same reason.

const PITCH_LIMIT := deg_to_rad(65.0)

@export var shoulder := 0.45
@export var fov := 62.0
@export var sprint_fov := 70.0
## Radians turned per pixel of mouse movement.
@export var mouse_sensitivity := 0.0022
## Radians per second with the stick held over.
@export var stick_sensitivity := Vector2(3.4, 2.3)

var yaw := 0.0
## Positive looks up.
var pitch := deg_to_rad(-8.0)

## 0 to 1. Draws the view in close and round to one side while the body gives way.
var strain := 0.0
## Close over the shoulder, for the revolver and the camera.
var aiming := false
var _aim := 0.0
## Metres farther back, for driving.
var farther := 0.0

## Added to the distance, and dying away: the view thrown back by a roar.
var _thrown := 0.0
var _drift := 0.0
var _closeness := 0.0
var _distance := 3.1
var _reach := 3.1
var _pivot_height := 1.58
var _shake := 0.0
var _probe := SphereShape3D.new()

@onready var camera: Camera3D = $Camera3D
@onready var _player: Player = owner


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_probe.radius = 0.18
	camera.make_current()
	camera.fov = fov


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_by(Vector2(motion.screen_relative.x, -motion.screen_relative.y) * mouse_sensitivity)


## Turns the view the way the player likes it: see LookSettings.
func look_by(amount: Vector2) -> void:
	apply_look(amount * LookSettings.speed * Vector2(1.0, -1.0 if LookSettings.inverted else 1.0))


## Turns the view, in radians. Positive x turns right, positive y looks up.
func apply_look(amount: Vector2) -> void:
	if _player.choosing:  # the same stick and mouse are pointing at a form
		return
	yaw = wrapf(yaw - amount.x, -PI, PI)
	pitch = clampf(pitch + amount.y, -PITCH_LIMIT, PITCH_LIMIT)
	_player.view_yaw = yaw


func _process(delta: float) -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_down", &"look_up")
	look_by(stick * stick.length() * stick_sensitivity * delta)
	_follow(delta)


func _follow(delta: float) -> void:
	var form := _player.form
	_pivot_height = lerpf(_pivot_height, form.camera_low_height if _player.is_low() else form.camera_height, 1.0 - exp(-8.0 * delta))
	_distance = lerpf(_distance, form.camera_distance + farther, 1.0 - exp(-4.0 * delta))
	var feet := _player.get_global_transform_interpolated().origin + Vector3.UP * _player.model_drop()
	_closeness = lerpf(_closeness, strain, 1.0 - exp(-5.0 * delta))
	if strain == 0.0 and _closeness < 0.001:
		_closeness = 0.0
		_drift = 0.0
	_drift += strain * delta * 0.5
	_thrown *= exp(-2.6 * delta)
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 5.0)
	var steady := smoothstep(0.0, 1.0, _aim)
	var around := yaw + _drift * _closeness
	var turn := Basis(Vector3.UP, around) * Basis(Vector3.RIGHT, lerpf(pitch, maxf(pitch, 0.06), _closeness))

	# Out to the shoulder first, then back, stopping short of anything solid each time.
	var pivot := feet + Vector3.UP * _pivot_height
	var side := Basis(Vector3.UP, around) * Vector3.RIGHT * shoulder * (1.0 - 0.6 * _closeness) * (1.0 + 0.25 * steady)
	pivot += side * _clear_share(pivot, side)
	var far := _distance * (1.0 - 0.38 * _closeness) * (1.0 - 0.52 * steady) + _thrown
	var back := turn * Vector3.BACK * far
	var room := far * _clear_share(pivot, back)
	# Snap in at once so walls never show, ease back out.
	_reach = room if room < _reach else lerpf(_reach, room, 1.0 - exp(-6.0 * delta))

	_shake *= exp(-9.0 * delta)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake
	global_transform = Transform3D(turn, pivot + back.normalized() * _reach + turn * jolt)
	_player.set_body_visible(_reach > 0.6)
	var fast := clampf(inverse_lerp(_player.form.walk_speed, _player.form.sprint_speed, _player.horizontal_speed()), 0.0, 1.0)
	camera.fov = lerpf(camera.fov, lerpf(fov, sprint_fov, fast) - 9.0 * _closeness - 20.0 * steady + 7.0 * minf(_thrown, 1.0), 1.0 - exp(-5.0 * delta))


## Knocks the view about. The amount is in metres and dies away quickly.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Throws the view back this many metres. It settles by itself.
func throw_back(metres: float) -> void:
	_thrown = maxf(_thrown, metres)


## Metres from the hunter right now.
func reach() -> float:
	return _reach


## How much of this movement the camera can make before touching something, from 0 to 1.
func _clear_share(from: Vector3, motion: Vector3) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform.origin = from
	query.motion = motion
	query.collision_mask = Player.WORLD
	return _player.get_world_3d().direct_space_state.cast_motion(query)[0]
