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
## Beaten, and going down.
signal fell
## Something in the body gave way while changing, the first to the sixth.
signal wrenched(which: int)
## Fired, from here. Anything with ears hears it.
signal shot(at: Vector3)
signal clicked_empty
## Struck everything around at once, or howled.
signal pounded
## Stopped a blow just in time.
signal turned_aside
## What a picture caught, or nothing.
signal picture_taken(subject: Photograph)

## Below this height the hunter has left the map.
const FALL_LIMIT := -12.0
## Falls this close together count as one, in seconds.
const TWO_FALLS := 4.0
const GROUP := &"hunter"
## Physics layer of the ground, walls and furniture.
const WORLD := 1
## After an activity ends, presses are ignored this long. The press that closed a notice
## must not also open it again.
const RELEASE_TIME := 0.12

## Asking to change while in the air or in the middle of a blow is remembered this long.
const CHANGE_GRACE := 0.45
## A press of dodge counts this long, so one made in the middle of a blow is not lost.
const DODGE_REMEMBERED := 0.3

## Steam and torn cloth, played at the moment of changing.
@export var change_effect: PackedScene
## Dust thrown out along the ground when a beast breaks loose.
@export var burst_effect: PackedScene
## Played where a blow lands.
@export var hit_effect: PackedScene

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
## True while picking a form: time is slow and other buttons do nothing.
var choosing := false

var _state: PlayerState
var _states: Dictionary[StringName, PlayerState] = {}
var _jump_wanted_for := 0.0
var _dodge_wanted_for := 0.0
var _low := false
## Jump, slide, use and attack are ignored until this runs out.
var _deaf_for := 0.0
var _safe_position := Vector3.ZERO
## Where they came into the map.
var _came_in_at := Vector3.ZERO
var _fell_at := -INF
var _safe_in := 0.0
## Hides sudden height changes from curbs: the body snaps, the model eases after it.
var _model_drop := 0.0
## Keeps a long body out of walls and level with the ground.
var _model_shift := 0.0
var _model_tilt := 0.0
var _wanted_form: FormConfig
var _wanted_for := 0.0
var _sense: Sense
var _in_hand: Node3D
var _arm: ArmAim

@onready var animator: CharacterAnimator = $Animator
@onready var ledges: LedgeDetector = $LedgeDetector
@onready var camera: ThirdPersonCamera = $CameraRig
@onready var interactor: Interactor = $Interactor
@onready var instinct: Instinct = $Instinct
@onready var health: Health = $Health
@onready var affliction: Affliction = $Affliction
@onready var toolbelt: Toolbelt = $Toolbelt
@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $Shape
@onready var _cylinder: CylinderShape3D = _shape.shape


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	TimeFlow.let_go(&"changing")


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
		&"hurt": HurtState.new(self),
		&"down": DownState.new(self),
		&"aim": AimState.new(self),
		&"drive": DriveState.new(self),
		&"guard": GuardState.new(self),
		&"pound": PoundState.new(self),
		&"grab": GrabState.new(self),
		&"stake": StakeState.new(self),
	}
	Chronicle.news.changed.connect(_wear_hide)
	var arrived := Travel.arrive(self)
	if not arrived:
		apply_form(forms[0])
	_safe_position = global_position
	_came_in_at = global_position
	# Turning the node in a scene sets which way the hunter starts out facing and looking.
	view_yaw = rotation.y
	camera.yaw = view_yaw
	facing = wrapf(PI + view_yaw, -PI, PI)
	rotation = Vector3.ZERO
	_model.rotation.y = facing
	interactor.current_changed.connect(_on_target_changed)
	($Hittable as Hittable).struck.connect(_on_struck)
	health.struck.connect(_on_hurt)
	health.spent.connect(_on_spent)
	affliction.lost.connect(_on_control_lost)
	shot.connect(_be_heard)
	change_state(&"ground")
	Chronicle.news.case_changed.connect(_on_case_changed)
	Chronicle.news.slept.connect(_on_slept)
	_meet_hud.call_deferred(arrived)


func _meet_hud(arrived: bool) -> void:
	var hud := Hud.of(self)
	if hud:
		hud.follow(self)
		if arrived:
			hud.fade_in()
	Travel.keep(self)


func _on_case_changed(_case: StringName, _stage: StringName) -> void:
	while is_inside_tree() and not is_free():
		await get_tree().physics_frame
	if is_inside_tree():
		Travel.keep(self)


## Whole again, and it is remembered.
func _on_slept() -> void:
	health.amount = Health.FULL
	instinct.amount = Instinct.FULL
	if Hud.of(self):
		Hud.of(self).fade_in()
	Travel.keep(self)


## Swaps the body, sizes, animations and sense at once, with no show. request_form is the
## way to change during play.
func apply_form(new_form: FormConfig, fit: FormFit = null) -> void:
	form = new_form
	for child in _model.get_children():
		_model.remove_child(child)
		child.queue_free()
	var fresh := form.model.instantiate()
	_model.add_child(fresh)
	animator.use_model(fresh, form)
	if is_human():
		Tearing.wear(fresh)
		_arm = ArmAim.new()
		(fresh.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(_arm)
	_cylinder.radius = form.radius
	_wear_hide()
	health.footing = form.footing
	health.healing = form.healing
	_low = fit != null and fit.low
	_set_height(form.slide_height if _low else form.stand_height)
	if fit:
		global_position = fit.feet
	_wear_sense()
	form_changed.emit(form)


## How much of a blow gets through, for this body and what it has on.
func _wear_hide() -> void:
	var helped := Chronicle.has_flag(&"padded_coat") if is_human() else Chronicle.knows(&"thick_hide")
	health.softness = form.softness * (1.0 if not helped else 0.75 if is_human() else 0.8)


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
	Clock.tick(delta)
	intent = input_source.call(&"poll")
	_deaf_for -= delta
	if choosing or _deaf_for > 0.0:
		intent.jump = false
		intent.dodge = false
		intent.interact = false
		intent.attack = false
		intent.aim = false
		intent.use_tool = false
		intent.next_tool = false
	_live_with_form(delta)
	_reach_for_tools()
	_jump_wanted_for = form.jump_grace if intent.jump else maxf(_jump_wanted_for - delta, 0.0)
	_dodge_wanted_for = DODGE_REMEMBERED if intent.dodge else maxf(_dodge_wanted_for - delta, 0.0)
	slide_ready_in = maxf(slide_ready_in - delta, 0.0)
	var height_before := global_position.y
	var grounded_before := is_on_floor()
	_state.update(delta)
	_ease_model(height_before, grounded_before, delta)
	_lay_out_long_body(delta)
	if is_human() and is_instance_valid(_arm):
		_arm.amount = move_toward(_arm.amount, 1.0 if state_name() == &"aim" else 0.0, delta * 7.0)
		_arm.direction = -camera.global_basis.z
		if is_instance_valid(_in_hand) and state_name() == &"aim":  # along the view, whatever the wrist is doing
			_in_hand.global_basis = camera.global_basis.orthonormalized()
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
		_dodge_wanted_for = 0.0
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
## True once for each press of dodge, as soon as one is possible.
func take_dodge() -> bool:
	if _dodge_wanted_for <= 0.0 or slide_ready_in > 0.0:
		return false
	_dodge_wanted_for = 0.0
	return true


func take_jump() -> bool:
	if _jump_wanted_for <= 0.0:
		return false
	_jump_wanted_for = 0.0
	return true


# ---------------------------------------------------------- changing form

## Starts turning into another form. Returns nothing if it worked, otherwise why not:
## &"same", &"busy", &"tired" or &"cramped".
func request_form(next: FormConfig) -> StringName:
	if next == form:
		return &"same"
	if not _can_change_now():
		return &"busy"
	if next == forms[0] and affliction.is_lost:
		return refuse(&"lost")
	if next != forms[0] and affliction.is_cured():
		return refuse(&"cured")
	if next != forms[0] and affliction.is_suppressed():
		return refuse(&"suppressed")
	if not affliction.is_lost and not instinct.covers(cost_of(next)):
		return refuse(&"tired")
	if FormFit.find(self, next) == null:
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


## What changing into this takes.
func cost_of(next: FormConfig) -> float:
	return next.instinct_cost * (0.67 if Chronicle.knows(&"quick_change") else 1.0)


func drain() -> float:
	return form.instinct_drain * (0.67 if form == forms[-1] and Chronicle.knows(&"long_run") else 1.0)


## The beast chooses for itself.
func _on_control_lost() -> void:
	if state_name() == &"busy" and Hud.of(self):
		Hud.of(self).interrupt()
	if is_human():
		instinct.amount = maxf(instinct.amount, 50.0)
		want_form(forms[1 if Chronicle.infection < Chronicle.NEARLY_GONE else 2])
	var hud := Hud.of(self)
	if hud:
		hud.say("The beast is loose")


func is_human() -> bool:
	return form == forms[0]


func _can_change_now() -> bool:
	if not is_on_floor():
		return false
	var slide := _state as SlideState
	return is_free() or (slide != null and slide.is_stuck())


func _live_with_form(delta: float) -> void:
	if state_name() in [&"down", &"drive"]:
		return
	if state_name() != &"change":
		instinct.amount -= drain() * delta
	if intent.form >= 0 and intent.form < forms.size():
		want_form(forms[intent.form])
	if intent.sense and _sense and state_name() in [&"ground", &"air", &"slide", &"climb"]:
		_sense.set_active(not _sense.active)
	if instinct.is_empty() and not is_human() and not affliction.is_lost:
		want_form(forms[0])  # and keeps wanting it until there is a chance
	if state_name() != &"attack":  # asked for in the middle of a blow, it happens after
		_wanted_for -= delta
	if _wanted_form and _can_change_now():
		request_form(_wanted_form)
		_wanted_form = null
	elif _wanted_for <= 0.0 or state_name() == &"busy":
		_wanted_form = null


func body() -> Node3D:
	return _model.get_child(0)


## Makes the body look larger or smaller than it is, for the strain of changing.
func set_swell(size: float) -> void:
	_model.scale = Vector3.ONE * size


# ------------------------------------------------------------------- tools

func _reach_for_tools() -> void:
	if not is_human():
		_fight_close()
		return
	if intent.next_tool:
		toolbelt.next()
	if intent.use_tool and is_free():
		toolbelt.use()
	if intent.aim and is_free() and AimState.can_start(self):
		change_state(&"aim")


## What the tool buttons do for something with no use for tools.
func _fight_close() -> void:
	if not (is_free() or state_name() == &"guard"):
		return
	if intent.use_tool and PoundState.can_start(self):
		if instinct.covers(form.around_cost):
			change_state(&"pound")
		else:
			refuse(&"tired")
	elif intent.next_tool and form.grasp > 0.0:
		change_state(&"grab")
	elif intent.aim and is_free() and animator.has_role(&"guard"):
		change_state(&"guard")


## The blows attack throws: the form's own, or those of what is in the hunter's hand.
func blows() -> Array[AttackConfig]:
	return toolbelt.blows() if is_human() and toolbelt.is_swung() else form.attacks


## Puts the tool in the hunter's hand, or takes it away again.
func show_tool(tool: StringName) -> void:
	if is_instance_valid(_in_hand):
		_in_hand.queue_free()
	_in_hand = null
	var model := "res://assets/environments/props/%s.glb" % Toolbelt.LOOKS.get(tool, tool)
	if tool != &"" and ResourceLoader.exists(model):
		_in_hand = (load(model) as PackedScene).instantiate() as Node3D
		hold(_in_hand, Transform3D.IDENTITY)


func hittable() -> Hittable:
	return $Hittable


func _be_heard(at: Vector3) -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.global_position.distance_to(at) < 45.0:
			enemy.awareness.hear(at)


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
		Footwork.step_up(self, form.step_height, delta)
	move_and_slide()


func fall(delta: float) -> void:
	velocity.y = maxf(velocity.y - form.gravity * delta, -form.max_fall_speed)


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
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length, WORLD, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return length if hit.is_empty() else from.distance_to(hit.position)


## Height of the ground at an offset from the feet, relative to them. Level if there is none near.
func _ground_under(offset: Vector3) -> float:
	var at := global_position + offset
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.7, at + Vector3.DOWN * 0.7, WORLD, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 0.0 if hit.is_empty() else (hit.position as Vector3).y - global_position.y


## How far below its true height the model is drawn while easing over a curb.
func model_drop() -> float:
	return _model_drop


func set_body_visible(shown: bool) -> void:
	_model.visible = shown and state_name() != &"drive"


# ------------------------------------------------------------------- sight

func chest() -> Vector3:
	return global_position + Vector3.UP * minf(1.2, form.stand_height * 0.85)


## False if something other than the target itself is in the way.
func can_see(target: Node3D) -> bool:
	return Sweep.is_clear(self, chest(), target)


# ------------------------------------------------------------------- blows

func _on_struck(blow: Blow) -> void:
	var slide := _state as SlideState
	if health.is_spent() or state_name() == &"change" or (slide and slide.is_slipping()):
		return
	var guard := _state as GuardState
	if guard and guard.stops(blow):
		return
	health.take(blow)


func _on_hurt(blow: Blow, staggered: bool) -> void:
	HitFlash.on(_model)
	OneShot.play(hit_effect, get_parent(), chest())
	camera.shake(0.05 + 0.04 * blow.power)
	if state_name() == &"busy":
		var hud := Hud.of(self)
		if hud and hud.is_open():
			hud.interrupt()  # whatever it was can wait
		staggered = true
	if staggered and state_name() in [&"ground", &"air", &"attack", &"slide", &"busy", &"aim", &"guard", &"grab", &"stake"]:
		change_state(&"hurt", blow)
	else:
		velocity += blow.direction * blow.push() * 0.4


func _on_spent(blow: Blow) -> void:
	HitFlash.on(_model)
	camera.shake(0.2)
	if state_name() == &"busy" and Hud.of(self):
		Hud.of(self).interrupt()
	if _sense:
		_sense.set_active(false)
	change_state(&"down", blow)
	fell.emit()


## Whether anything nearby is after the hunter.
func is_hunted(within := 16.0) -> bool:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.is_hunting() and enemy.global_position.distance_to(global_position) < within:
			return true
	return false


## How far off this body can be heard right now, in metres.
func loudness() -> float:
	var pace := horizontal_speed()
	if state_name() == &"attack":
		return 2.0 if (_state as AttackState).is_quiet() else 13.0
	if state_name() in [&"pound", &"grab"]:
		return 16.0
	if is_human() and Chronicle.knows(&"light_step"):
		pace *= 0.5
	if not is_on_floor() or pace < 0.5:
		return 0.0
	return lerpf(1.7, 14.0, clampf(inverse_lerp(form.walk_speed, form.sprint_speed, pace), 0.0, 1.0)) * form.footfall


## How easily this body is made out in the dark. A person standing without a light is 1.
func showing() -> float:
	var ease_of_sight := 0.6 if _low else clampf(form.stand_height / 1.8, 0.7, 1.1)
	return ease_of_sight * (1.5 if _sense is Flashlight and _sense.active else 1.0)


# ------------------------------------------------------------------ height

func height() -> float:
	return _cylinder.height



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
	return FormFit.fits(self, form, feet, false)


func _set_height(height: float) -> void:
	_cylinder.height = height
	_shape.position.y = height * 0.5
	var target := $Hittable/Shape as CollisionShape3D
	(target.shape as CylinderShape3D).height = height
	(target.shape as CylinderShape3D).radius = form.radius
	$Hittable.position.y = height * 0.5


# ------------------------------------------------------------------ safety

func _remember_safe_ground(delta: float) -> void:
	_safe_in -= delta
	if _safe_in <= 0.0 and is_on_floor() and is_free():
		_safe_in = 0.5
		_safe_position = global_position


## Puts the hunter back on the last ground they stood on. If they fall from there as well it
## was no good, and they go back to where they came in.
func respawn() -> void:
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	if now - _fell_at < TWO_FALLS:
		_safe_position = _came_in_at
	_fell_at = now
	velocity = Vector3.ZERO
	global_position = _safe_position + Vector3.UP * 0.05
	reset_physics_interpolation()
	change_state(&"ground")


func _on_target_changed(target: Interactable) -> void:
	var hud := Hud.of(self)
	if hud:
		hud.watch(target)
