class_name Player
extends CharacterBody3D
## The one player controller, whatever form the hunter is in.
##
## Speeds, sizes and clips come from the current FormConfig. What the body does from moment
## to moment is decided by the state objects in scripts/player/states/. This script holds
## what the states share: moving, stepping over curbs, standing up and going back to safety.

signal state_changed(state: StringName)
signal form_changed(form: FormConfig)
## Changing was asked for and cannot happen: &"tired" or &"cramped".
signal refused(reason: StringName)

## Below this height the hunter has left the map.
const FALL_LIMIT := -12.0
## After an activity ends, presses are ignored this long. The press that closed a notice
## must not also open it again.
const RELEASE_TIME := 0.12

## How far to the side a bigger body may shift to find room for itself.
const FIT_SHIFTS: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]
## Asking to change while in the air or in the middle of a blow is remembered this long.
const CHANGE_GRACE := 0.45

## Steam and torn cloth, played at the moment of changing.
@export var change_effect: PackedScene

## Everything the hunter can be. The first is what they turn back into.
@export var forms: Array[FormConfig] = []

var form: FormConfig

## Direction the camera looks, in radians. Movement is relative to it.
var view_yaw := 0.0
## Direction the body faces, in radians. 0 is +Z, the way the models face.
var facing := PI
var intent := PlayerIntent.new()
## Anything with poll() -> PlayerIntent. Tests swap in their own.
var input_source: Object
var slide_ready_in := 0.0

var _state: PlayerState
var _states: Dictionary[StringName, PlayerState] = {}
var _jump_wanted_for := 0.0
var _low := false
var _deaf_for := 0.0
var _safe_position := Vector3.ZERO
var _safe_in := 0.0
## Hides sudden height changes from curbs: the body snaps, the model eases after it.
var _model_drop := 0.0
## Keeps a long body out of walls and level with the ground.
var _model_shift := 0.0
var _model_tilt := 0.0
var _wanted_form: FormConfig
var _wanted_for := 0.0
var _sense: Sense
## True while picking a form: time is slow and other buttons do nothing.
var choosing := false

@onready var animator: CharacterAnimator = $Animator
@onready var ledges: LedgeDetector = $LedgeDetector
@onready var camera: ThirdPersonCamera = $CameraRig
@onready var interactor: Interactor = $Interactor
@onready var instinct: Instinct = $Instinct
@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $Shape
@onready var _cylinder: CylinderShape3D = _shape.shape


func _ready() -> void:
	input_source = $Input
	_states = {
		&"ground": GroundState.new(self),
		&"air": AirState.new(self),
		&"slide": SlideState.new(self),
		&"climb": ClimbState.new(self),
		&"busy": BusyState.new(self),
		&"change": ChangeState.new(self),
		&"attack": AttackState.new(self),
	}
	var arrived := Travel.arrive(self)
	if not arrived:
		apply_form(forms[0])
	_safe_position = global_position
	# Turning the node in a scene sets which way the hunter starts out facing and looking.
	view_yaw = rotation.y
	camera.yaw = view_yaw
	facing = wrapf(PI + view_yaw, -PI, PI)
	rotation = Vector3.ZERO
	_model.rotation.y = facing
	interactor.current_changed.connect(_on_target_changed)
	change_state(&"ground")
	_meet_hud.call_deferred(arrived)


func _meet_hud(arrived: bool) -> void:
	var hud := Hud.of(self)
	if hud:
		hud.follow(self)
		if arrived:
			hud.fade_in()


## Swaps the body, sizes, animations and sense at once, with no show. request_form is the
## way to change during play.
func apply_form(new_form: FormConfig, fit: Fit = null) -> void:
	form = new_form
	for child in _model.get_children():
		_model.remove_child(child)
		child.queue_free()
	var body := form.model.instantiate()
	_model.add_child(body)
	animator.use_model(body, form)
	_cylinder.radius = form.radius
	_low = fit != null and fit.low
	_set_height(form.slide_height if _low else form.stand_height)
	if fit:
		global_position = fit.feet
	_wear_sense()
	form_changed.emit(form)


func _wear_sense() -> void:
	if _sense:
		_sense.queue_free()
	_sense = form.sense.instantiate() as Sense if form.sense else null
	if _sense:
		_sense.player = self
		add_child(_sense)


func sense() -> Sense:
	return _sense


func _physics_process(delta: float) -> void:
	intent = input_source.call(&"poll")
	if _deaf_for > 0.0:
		_deaf_for -= delta
		intent.jump = false
		intent.dodge = false
		intent.interact = false
		intent.attack = false
	if choosing:
		intent.jump = false
		intent.dodge = false
		intent.interact = false
		intent.attack = false
	_live_with_form(delta)
	_jump_wanted_for = form.jump_grace if intent.jump else maxf(_jump_wanted_for - delta, 0.0)
	slide_ready_in = maxf(slide_ready_in - delta, 0.0)
	var height_before := global_position.y
	var grounded_before := is_on_floor()
	_state.update(delta)
	_ease_model(height_before, grounded_before, delta)
	_lay_out_long_body(delta)
	_remember_safe_ground(delta)
	if global_position.y < FALL_LIMIT:
		respawn()


# ------------------------------------------------------------------ states

func state_name() -> StringName:
	return _states.find_key(_state)


func change_state(next: StringName, data: Variant = null) -> void:
	if _state:
		_state.exit()
	_state = _states[next]
	_state.enter(data)
	state_changed.emit(next)


## Hands the body over to an activity such as a phone call. Controls do nothing until end_busy.
func begin_busy(clip_role: StringName, face_toward: Vector3 = Vector3.INF) -> void:
	if face_toward != Vector3.INF:
		var to := face_toward - global_position
		facing = atan2(to.x, to.z)
	change_state(&"busy", clip_role)


func end_busy() -> void:
	if state_name() == &"busy":
		_jump_wanted_for = 0.0
		_deaf_for = RELEASE_TIME
		change_state(&"ground")


## Puts an object in the hunter's right hand. `grip` places it in the palm. Whoever adds
## the object frees it.
func hold(item: Node3D, grip: Transform3D) -> void:
	animator.hand().add_child(item)
	item.transform = grip


func is_free() -> bool:
	return state_name() == &"ground"


## True once per press, including a press made slightly early.
func take_jump() -> bool:
	if _jump_wanted_for <= 0.0:
		return false
	_jump_wanted_for = 0.0
	return true


# ---------------------------------------------------------- changing form

## Room found for a body: where its feet go, and whether it has to stay low.
class Fit:
	extends RefCounted
	var feet: Vector3
	var low: bool

	func _init(at: Vector3, crouched: bool) -> void:
		feet = at
		low = crouched


## Starts turning into another form. Returns nothing if it worked, otherwise why not:
## &"same", &"busy", &"tired" or &"cramped".
func request_form(next: FormConfig) -> StringName:
	if next == form:
		return &"same"
	if not _can_change_now():
		return &"busy"
	if not instinct.covers(next.instinct_cost):
		return refuse(&"tired")
	if find_fit(next) == null:
		return refuse(&"cramped")
	change_state(&"change", next)
	return &""


## Asks to change as soon as the body is free to, for up to a moment.
func want_form(next: FormConfig) -> void:
	_wanted_form = next
	_wanted_for = CHANGE_GRACE


func refuse(reason: StringName) -> StringName:
	refused.emit(reason)
	return reason


func is_human() -> bool:
	return form == forms[0]


func _can_change_now() -> bool:
	if not is_on_floor():
		return false
	var slide := _state as SlideState
	return is_free() or (slide != null and slide.is_stuck())


func _live_with_form(delta: float) -> void:
	if state_name() != &"change":
		instinct.amount -= form.instinct_drain * delta
	if intent.form >= 0 and intent.form < forms.size():
		want_form(forms[intent.form])
	if intent.sense and _sense and state_name() in [&"ground", &"air", &"slide", &"climb"]:
		_sense.set_active(not _sense.active)
	if instinct.is_empty() and not is_human():
		want_form(forms[0])  # and keeps wanting it until there is a chance
	_wanted_for -= delta
	if _wanted_form and _can_change_now():
		request_form(_wanted_form)
		_wanted_form = null
	elif _wanted_for <= 0.0 or state_name() == &"busy":
		_wanted_form = null


## Where another form's body could go without leaving the spot, or null. Prefers standing.
func find_fit(next: FormConfig) -> Fit:
	for low: bool in [false, true]:
		for shift in FIT_SHIFTS:
			for turn in 1 if shift == 0.0 else 8:
				var aside := Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * shift
				if shift > 0.0 and (test_move(global_transform, aside) or not _has_floor(global_position + aside)):
					continue
				if _fits(next, global_position + aside, low):
					return Fit.new(global_position + aside, low)
		if next != forms[0]:
			break  # only the hunter is small enough to turn up crawling
	return null


func _has_floor(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, collision_mask, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Makes the body look larger or smaller than it is, for the strain of changing.
func set_swell(size: float) -> void:
	_model.scale = Vector3.ONE * size


# ---------------------------------------------------------------- movement

## World direction the controls point in. Length is at most 1.
func wish() -> Vector3:
	return Basis(Vector3.UP, view_yaw) * Vector3(intent.move.x, 0.0, -intent.move.y)


func facing_direction() -> Vector3:
	return Vector3(sin(facing), 0.0, cos(facing))


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Eases horizontal velocity toward a target and turns the body to follow it.
func steer(target: Vector3, rate: float, delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if target.length_squared() > 0.01:
		turn_toward(target, delta)


func turn_toward(direction: Vector3, delta: float) -> void:
	facing = rotate_toward(facing, atan2(direction.x, direction.z), form.turn_speed * delta)


## Moves by the current velocity, walking up anything no taller than the step height.
func move(delta: float) -> void:
	if is_on_floor():
		_step_up(delta)
	move_and_slide()


func fall(delta: float) -> void:
	velocity.y = maxf(velocity.y - form.gravity * delta, -form.max_fall_speed)


func _step_up(delta: float) -> void:
	var ahead := Vector3(velocity.x, 0.0, velocity.z) * delta
	if ahead.length_squared() < 0.000001 or not test_move(global_transform, ahead):
		return
	# Up, forward, then down: if that lands on flat ground, it was a step.
	var rise := Vector3.UP * form.step_height
	var hit := KinematicCollision3D.new()
	var raised := global_transform
	if test_move(raised, rise, hit):
		rise = hit.get_travel()
	raised.origin += rise
	var forward := ahead + ahead.normalized() * 0.05
	if test_move(raised, forward):
		return
	raised.origin += forward
	if not test_move(raised, -rise, hit) or hit.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var climbed := rise.y + hit.get_travel().y
	if climbed > 0.01:
		global_position.y += climbed + 0.005


func _ease_model(height_before: float, grounded_before: bool, delta: float) -> void:
	var change := global_position.y - height_before
	if grounded_before and is_on_floor() and absf(change) > 0.04 and state_name() != &"climb":
		_model_drop = clampf(_model_drop - change, -form.step_height, form.step_height)
	_model_drop *= exp(-14.0 * delta)
	_model.position.y = _model_drop
	_model.rotation.y = facing


## Slides a long body back from a wall its nose would go through, and tilts it with the slope.
func _lay_out_long_body(delta: float) -> void:
	var shift := 0.0
	var tilt := 0.0
	if form.nose > 0.0:
		var ahead := facing_direction()
		shift = (form.rump - _room_toward(-ahead, form.rump)) - (form.nose - _room_toward(ahead, form.nose))
		if is_on_floor() and not _low:
			tilt = clampf(atan2(_ground_under(ahead * 0.5) - _ground_under(ahead * -0.6), 1.1), -0.6, 0.6)
	_model_shift = lerpf(_model_shift, shift, 1.0 - exp(-16.0 * delta))
	_model_tilt = lerpf(_model_tilt, tilt, 1.0 - exp(-10.0 * delta))
	var flat := facing_direction() * _model_shift
	_model.position.x = flat.x
	_model.position.z = flat.z
	_model.rotation.x = -_model_tilt


func _room_toward(direction: Vector3, length: float) -> float:
	var from := global_position + Vector3.UP * form.stand_height * 0.75
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return length if hit.is_empty() else from.distance_to(hit.position)


## Height of the ground at an offset from the feet, relative to them. Level if there is none near.
func _ground_under(offset: Vector3) -> float:
	var at := global_position + offset
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.7, at + Vector3.DOWN * 0.7, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 0.0 if hit.is_empty() else (hit.position as Vector3).y - global_position.y


## How far below its true height the model is drawn while easing over a curb.
func model_drop() -> float:
	return _model_drop


func set_body_visible(shown: bool) -> void:
	_model.visible = shown


# ------------------------------------------------------------------- sight

func chest() -> Vector3:
	return global_position + Vector3.UP * minf(1.2, form.stand_height * 0.85)


## False if something other than the target itself is in the way.
func can_see(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(chest(), target.global_position, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (target.owner != null and (hit.collider == target.owner or target.owner.is_ancestor_of(hit.collider)))


# ------------------------------------------------------------------ height

func is_low() -> bool:
	return _low


func crouch_low() -> void:
	_low = true
	_set_height(form.slide_height)


## Stands up if there is room. Returns whether the hunter is now standing.
func try_stand() -> bool:
	if _low and has_room_at(global_position):
		_low = false
		_set_height(form.stand_height)
	return not _low


## Whether the standing body fits with its feet at this point.
func has_room_at(feet: Vector3) -> bool:
	return _fits(form, feet, false)


func _fits(who: FormConfig, feet: Vector3, low: bool) -> bool:
	var body := CylinderShape3D.new()
	body.radius = who.radius - 0.02
	body.height = (who.slide_height if low else who.stand_height) - 0.08
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = feet + Vector3.UP * (0.06 + body.height * 0.5)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _set_height(height: float) -> void:
	_cylinder.height = height
	_shape.position.y = height * 0.5


# ------------------------------------------------------------------ safety

func _remember_safe_ground(delta: float) -> void:
	_safe_in -= delta
	if _safe_in <= 0.0 and is_on_floor() and is_free():
		_safe_in = 0.5
		_safe_position = global_position


## Puts the hunter back on the last ground they stood on.
func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = _safe_position + Vector3.UP * 0.05
	reset_physics_interpolation()
	change_state(&"ground")


func _on_target_changed(target: Interactable) -> void:
	var hud := Hud.of(self)
	if hud:
		hud.watch(target)
