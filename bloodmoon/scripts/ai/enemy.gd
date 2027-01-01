class_name Enemy
extends CharacterBody3D
## The body of anything that fights the hunter: moving, striking, being hit and going down.
##
## What it knows is in Awareness, what it wants is in EnemyMind, and what kind of creature it
## is comes from a CreatureConfig.

signal mood_changed(mood: StringName)
signal fell
## Fired a gun, from here.
signal shot(at: Vector3)
## Up again after being beaten.
signal rose
## Begins a blow: this is the moment to get out of the way.
signal strikes(attack: AttackConfig)
## Somewhere else from one moment to the next.
signal moved_at_once
## Brought back to itself, by what its CreatureConfig says calms it, while beaten.
signal calmed

const GROUP := &"enemies"
const SIDE := &"foe"
const CREATURES := 16
const WORLD := 1
const FALL_LIMIT := -12.0

const CALM := &"calm"
const CURIOUS := &"curious"
const HUNTING := &"hunting"
const SEARCHING := &"searching"
const FLEEING := &"fleeing"

const HURT_TIME := 0.6
## Smoke and salt do nothing except to creatures that say so.
const ONLY_FOR_SOME: Array[StringName] = [&"wolfsbane", &"salt"]
const PATH_EVERY := 0.35
const ARRIVED := 0.45
## Going down this soon after breathing what calms it counts.
const CALM_LASTS := 30.0
## How far to the side of a shot somebody has to be.
const SHOT_WIDTH := 0.75

## Flying into something hurts this much, and whoever it was that much.
const CRASH := 4.5
const CRASHED_INTO := 3.0
const LANDING := 2.0
const WINDED := 1.5

enum Act { MOVE, STRIKE, HURT, DOWN, HELD, THROWN }

@export var creature: CreatureConfig
## Played where a blow lands.
@export var hit_effect: PackedScene
## Played when it turns back into somebody.
@export var change_effect: PackedScene
## Places it walks between while calm, from where it starts.
@export var beat: PackedVector3Array = []

var mood := CALM:
	set(value):
		if value != mood:
			mood = value
			_speak()
			mood_changed.emit(mood)
var form: FormConfig
## Direction the body faces, in radians. 0 is +Z, the way the models face.
var facing := 0.0
var home := Vector3.ZERO
var home_facing := 0.0
## Seconds since it was last struck.
var struck_ago := INF
## Once true it stays down when it goes down.
var ended := false
## Down, and what comes next is up to an Encounter.
var stays_down := false

var _act := Act.MOVE
var _time := 0.0
var _hurt_time := HURT_TIME
var _attack: AttackConfig
var _direction := Vector3.BACK
var _leapt := false
## What it bumps into while it is up.
var _stopped_by := 0
var _struck: Array[Hittable] = []
var _wanted := Vector3.ZERO
var _look := Vector3.INF
var _path := PackedVector3Array()
var _path_to := Vector3.INF
var _path_in := 0.0
var _blocked_for := 0.0
var _calmed_ago := INF
var _thrown_by: Node3D

@onready var health: Health = $Health
@onready var awareness: Awareness = $Awareness
@onready var animator: CharacterAnimator = $Animator
@onready var _mind: EnemyMind = $Mind
@onready var _model: Node3D = $Model
@onready var _shape: CollisionShape3D = $Shape
@onready var _hittable: Hittable = $Hittable
@onready var _noise: NoiseSource = $Noise
## Something to look at once it is down, if there is one.
@onready var _closer_look: Interactable = get_node_or_null("Interactable")


func _ready() -> void:
	_stopped_by = collision_mask
	add_to_group(GROUP)
	form = creature.body
	home = global_position
	facing = global_rotation.y
	home_facing = facing
	global_rotation = Vector3.ZERO
	_model.add_child(form.model.instantiate())
	_model.rotation.y = facing
	animator.use_model(_model.get_child(0), form)
	var cylinder := _shape.shape as CylinderShape3D
	cylinder.radius = form.radius
	cylinder.height = form.stand_height
	_shape.position.y = form.stand_height * 0.5
	_hittable.position.y = form.stand_height * 0.5
	health.full = creature.health
	health.amount = creature.health
	health.softness = form.softness
	health.footing = form.footing
	health.healing = form.healing
	_hittable.struck.connect(_on_struck)
	health.struck.connect(_on_hurt)
	health.spent.connect(_on_spent)
	if _closer_look:
		_closer_look.enabled = false


func _physics_process(delta: float) -> void:
	struck_ago += delta
	_calmed_ago += delta
	_time += delta
	if not is_down():
		awareness.update(delta)
	_wanted = Vector3.ZERO
	match _act:
		Act.MOVE:
			_look = Vector3.INF
			_mind.update(delta)
			if _act == Act.MOVE:
				_walk(delta)
		Act.STRIKE:
			_swing(delta)
		Act.HURT:
			_slow(form.deceleration * 0.5, delta)
			if _time >= _hurt_time and is_on_floor():
				_act = Act.MOVE
		Act.HELD:
			return  # goes where it is carried
		Act.THROWN:
			_fly()
		Act.DOWN:
			_slow(5.0, delta)
			if creature.rises_after > 0.0 and not ended and not stays_down and _time > creature.rises_after:
				_rise()
	if not is_on_floor():
		velocity.y = maxf(velocity.y - form.gravity * delta, -form.max_fall_speed)
	elif _act != Act.STRIKE:
		Footwork.step_up(self, form.step_height, delta)
	move_and_slide()
	_model.rotation.y = facing
	_noise.carries = 9.0 if horizontal_speed() < 0.5 else 24.0
	if global_position.y < FALL_LIMIT:
		go_home_at_once()


# ----------------------------------------------------------------- asked by others

func is_hunting() -> bool:
	return mood == HUNTING and not is_down()


func is_striking() -> bool:
	return _act == Act.STRIKE


func is_staggered() -> bool:
	return _act == Act.HURT


func is_down() -> bool:
	return _act == Act.DOWN


func is_held() -> bool:
	return _act == Act.HELD


## Going about its business with no idea of what is behind it, at this point.
func is_off_guard(from: Vector3) -> bool:
	if is_down() or mood == HUNTING or mood == FLEEING or awareness.seen or awareness.level >= Awareness.HEARSAY:
		return false
	return facing_direction().angle_to(_flat(from - global_position)) > deg_to_rad(minf(creature.sight_angle, 100.0))


func can_be_held() -> bool:
	return not is_down() and creature.held_below > 0.0 and (health.share() <= creature.held_below or is_staggered())


## Lying there, and not for good unless somebody sees to it.
func would_be_finished_by(kind: StringName) -> bool:
	return is_down() and not ended and not stays_down and kind in creature.ended_by


func hittable() -> Hittable:
	return _hittable


func eyes() -> Vector3:
	return global_position + Vector3.UP * form.stand_height * 0.88


func chest() -> Vector3:
	return global_position + Vector3.UP * form.stand_height * 0.65


## Nothing solid between its eyes and the hunter's middle or head.
func can_see(prey: Player) -> bool:
	for height: float in [0.55, 0.92]:
		var to := prey.global_position + Vector3.UP * prey.height() * height
		var query := PhysicsRayQueryParameters3D.create(eyes(), to, Player.WORLD, [get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


## Over the heart, once it is on its back.
func lying_chest() -> Vector3:
	return global_position - facing_direction() * form.stand_height * 0.5


func facing_direction() -> Vector3:
	return Vector3(sin(facing), 0.0, cos(facing))


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Metres of open ground between the two bodies.
func gap_to(prey: Player) -> float:
	var to := prey.global_position - global_position
	return Vector2(to.x, to.z).length() - form.radius - prey.form.radius


# ----------------------------------------------------------------- moving

## Heads for a point this step, around walls where the map knows the way.
func go_to(point: Vector3, speed: float) -> void:
	_path_in -= get_physics_process_delta_time()
	if _path_in <= 0.0 or _path_to.distance_to(point) > 1.5:
		_path_in = PATH_EVERY
		_path_to = point
		_path = find_path(point)
	while _path.size() > 1 and _flat(_path[0] - global_position).length() < ARRIVED:
		_path.remove_at(0)
	var to := _flat((_path[0] if _path else point) - global_position)
	if to.length() > 0.08:
		_wanted = to.normalized() * minf(speed, to.length() * 6.0 if _path.size() <= 1 else speed)


func has_reached(point: Vector3, within := 0.6) -> bool:
	return _flat(point - global_position).length() < within


## Walking, and getting nowhere.
func is_blocked() -> bool:
	return _blocked_for > 1.0


## Whether the map knows a way all the way there. True where the map has no paths laid out.
func can_reach(point: Vector3) -> bool:
	var path := find_path(point)
	return path.is_empty() or path[-1].distance_to(point) < 1.6


func look_at_point(point: Vector3) -> void:
	_look = point


func go_home_at_once() -> void:
	global_position = home
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## The way there around walls. Empty where the map has no paths laid out.
func find_path(point: Vector3) -> PackedVector3Array:
	return Paths.between(self, point)


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


func _walk(delta: float) -> void:
	var rate := form.acceleration if _wanted.length() > 0.1 else form.deceleration
	var flat := _flat(velocity).move_toward(_wanted, rate * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if _look != Vector3.INF:
		_turn(_look - global_position, delta)
	elif _wanted.length() > 0.3:
		_turn(_wanted, delta)
	animator.show_locomotion(horizontal_speed())
	_blocked_for = _blocked_for + delta if _wanted.length() > 0.5 and _flat(get_real_velocity()).length() < 0.25 else 0.0


func _turn(direction: Vector3, delta: float) -> void:
	if _flat(direction).length() > 0.05:
		facing = rotate_toward(facing, atan2(direction.x, direction.z), form.turn_speed * delta)


func _slow(rate: float, delta: float) -> void:
	var flat := _flat(velocity).move_toward(Vector3.ZERO, rate * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)


# ----------------------------------------------------------------- striking

func strike(attack: AttackConfig) -> void:
	_act = Act.STRIKE
	_attack = attack
	_time = 0.0
	_leapt = false
	_struck.clear()
	animator.play_clip(attack.clip, 0.1, animator.length_of(attack.clip) / attack.time)
	strikes.emit(attack)


func _swing(delta: float) -> void:
	var prey := awareness.prey
	var launch := _attack.leap_at if _attack.leaps() else _attack.hit_from * 0.7
	if _time < launch:  # still aiming: this is when to get out of the way
		if prey and awareness.seen:
			_turn(prey.global_position - global_position, delta)
		_direction = facing_direction()
		_slow(form.deceleration, delta)
		return
	if _attack.leaps():
		_leap(prey)
		if _leapt and (_time > launch + 0.15 and is_on_floor() or _time > 4.0):
			animator.play_over(&"land", 0.3)
			_end_strike()
			return
		_hit()
		return
	var moving := _time < _attack.hit_until
	var speed := _attack.step / (_attack.hit_until - launch) if moving else 0.0
	var flat := _flat(velocity).move_toward(_direction * speed, form.acceleration * 3.0 * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if _attack.shoots:
		if not _leapt and _time >= _attack.hit_from:
			_leapt = true
			_shoot(prey)
	elif _time >= _attack.hit_from and moving:
		_hit()
	if _time >= _attack.time:
		_end_strike()


## Jumps to come down on the hunter, not past them.
func _leap(prey: Player) -> void:
	if _leapt:
		return
	_leapt = true
	var flight := 2.0 * _attack.leap.y / form.gravity
	var speed := _attack.leap.x
	if prey:
		speed = clampf((gap_to(prey) + 0.2) / flight, 2.5, _attack.leap.x)
	velocity = _direction * speed + Vector3.UP * _attack.leap.y


func _hit() -> void:
	for target in Sweep.ahead(self, SIDE, _attack, _direction, _attack.reach):
		if target.side != &"hunter" or target in _struck or not Sweep.is_clear(self, chest(), target):
			continue
		_struck.append(target)
		var before := awareness.prey.health.amount if awareness.prey else 0.0
		target.struck.emit(Blow.new(_attack.power, _direction, self, _attack.weight, _attack.kind))
		if creature.drinks > 0.0 and awareness.prey and not ended:
			health.amount += maxf(before - awareness.prey.health.amount, 0.0) * creature.drinks


## Fires where it was last aiming. Whoever has moved out of the way since is missed.
func _shoot(prey: Player) -> void:
	shot.emit(chest())
	if _attack.effect:
		OneShot.play(_attack.effect, get_parent(), chest() + _direction * 0.8)
	if prey == null or not can_see(prey):
		return
	var to := prey.global_position - global_position
	var ahead := _flat(to).dot(_direction)
	var aside := absf(_flat(to).cross(_direction).y)
	if ahead > 0.0 and ahead < _attack.reach + 4.0 and aside < SHOT_WIDTH:
		var target := prey.hittable()
		_struck.append(target)
		target.struck.emit(Blow.new(_attack.power, _direction, self, _attack.weight, _attack.kind))


## Somewhere else at once, for what isn't quite here.
func blink_to(point: Vector3) -> void:
	if change_effect:
		OneShot.play(change_effect, get_parent(), global_position)
	moved_at_once.emit()
	global_position = point
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _end_strike() -> void:
	_act = Act.MOVE
	_mind.has_struck(_attack, not _struck.is_empty())


# ----------------------------------------------------------------- being struck

func _on_struck(blow: Blow) -> void:
	var share: float = creature.takes.get(blow.kind, 0.0 if blow.kind in ONLY_FOR_SOME else 1.0)
	if is_down() or share <= 0.0:
		return
	if creature.warded and get_tree().get_first_node_in_group(Breakable.WARDS):
		Sounds.here(get_tree(), &"bottle", -6.0, 0.7)
		if blow.from is Player and Hud.of(self):
			Hud.of(self).say("Something hanging up rings, and it doesn't touch her")
		return
	struck_ago = 0.0
	if blow.from:
		awareness.alert(blow.from.global_position)
	if blow.kind in creature.ended_by:
		ended = true
		health.healing = 0.0
	health.take(blow, share)


func _on_hurt(blow: Blow, staggered: bool) -> void:
	_show_hit()
	if is_held():
		return
	if staggered:
		_act = Act.HURT
		_time = 0.0
		_hurt_time = HURT_TIME
		velocity = blow.direction * blow.push() + Vector3.UP * velocity.y
		animator.play(&"hurt", 0.05, animator.clip_length(&"hurt") / HURT_TIME)
	elif _act != Act.STRIKE:
		velocity += blow.direction * blow.push() * 0.5
	_mind.was_struck()


func _on_spent(blow: Blow) -> void:
	_show_hit()
	_act = Act.DOWN
	_time = 0.0
	velocity = blow.direction * 3.0
	facing = atan2(-blow.direction.x, -blow.direction.z)
	animator.play(&"fall", 0.1)
	collision_layer = 0
	collision_mask = WORLD  # or it could come to rest on somebody's head
	($Hittable/Shape as CollisionShape3D).set_deferred(&"disabled", true)
	if _closer_look:
		_closer_look.enabled = true
	fell.emit()
	if _calmed_ago < CALM_LASTS and not ended:
		calmed.emit()


## Smoke or salt in the air around it.
func breathe(kind: StringName, who: Node3D) -> void:
	if kind in creature.calmed_by:
		_calmed_ago = 0.0
		if is_down() and not ended:
			calmed.emit()
			return
	var away := _flat(global_position - who.global_position)
	_on_struck(Blow.new(4.0, away.normalized() if away.length() > 0.05 else Vector3.BACK, who, 3.0, kind))


# ----------------------------------------------------------------- being thrown about

## Off its feet for a moment, without being hurt.
func lose_balance(seconds: float, push := Vector3.ZERO) -> void:
	if is_down() or is_held():
		return
	_act = Act.HURT
	_time = 0.0
	_hurt_time = seconds
	velocity = push
	animator.play(&"hurt", 0.05, animator.clip_length(&"hurt") / seconds)


## Runs, if it is the kind that does.
func take_fright(from: Vector3) -> void:
	if creature.fears_beasts and not is_down() and not is_held():
		awareness.alert(from)
		_mind.run()


func be_held() -> void:
	_act = Act.HELD
	_time = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	awareness.level = 1.0
	animator.play(&"hurt", 0.1, 0.45)


func be_carried(feet: Vector3, turned: float, delta: float) -> void:
	global_position = global_position.lerp(feet, 1.0 - exp(-22.0 * delta))
	facing = lerp_angle(facing, turned, 1.0 - exp(-16.0 * delta))
	_model.rotation.y = facing


## Let go of at this speed. At none it is only dropped.
func be_thrown(speed: Vector3, by: Node3D) -> void:
	if not is_held():
		return
	_act = Act.THROWN
	_time = 0.0
	_thrown_by = by
	_struck = [_hittable]
	velocity = speed
	collision_mask = WORLD
	if speed.length() > 1.0:
		facing = atan2(-speed.x, -speed.z)
		animator.play(&"fall", 0.1, 0.8)


func _fly() -> void:
	if _time > 0.04 and velocity.length() > 4.0:
		for target in Sweep.around(self, &"hunter", chest(), 0.75):
			if target in _struck:
				continue
			_struck.append(target)
			target.struck.emit(Blow.new(CRASHED_INTO, _flat(velocity).normalized(), _thrown_by, 2.0))
			if target.owner is Enemy:
				velocity *= 0.5
	if _time > 0.08 and is_on_wall():
		_come_down(CRASH)
	elif _time > 0.12 and is_on_floor():
		_come_down(LANDING)
	elif _time > 4.0:
		_come_down(0.0)


func _come_down(power: float) -> void:
	collision_layer = CREATURES
	collision_mask = _stopped_by
	var way := _flat(velocity).normalized() if _flat(velocity).length() > 0.1 else facing_direction() * -1.0
	_act = Act.HURT
	_time = 0.0
	_hurt_time = WINDED
	if power > 0.0:
		_on_struck(Blow.new(power, way, _thrown_by, 0.0))
	if not is_down():
		velocity = way * 2.0
		animator.play_back(&"fall", WINDED)


## Nothing holds it up any more, whoever it was fighting.
func give_out() -> void:
	stays_down = true
	if not is_down():
		health.healing = 0.0
		health.take(Blow.new(health.amount * 4.0, -global_basis.z, null))


## The one thing it can't get up from, while it is lying there.
func finish(kind: StringName) -> void:
	if would_be_finished_by(kind):
		ended = true
		_show_hit()
		fell.emit()


## Caught in something. It can be hurt but can't move or strike.
func hold_fast(seconds: float) -> void:
	if is_down():
		return
	_show_hit()
	_act = Act.HURT
	_time = 0.0
	_hurt_time = seconds
	velocity = Vector3.ZERO
	animator.play(&"hurt", 0.05, 0.6)


func _rise() -> void:
	health.amount = health.full * 0.5
	_act = Act.HURT
	_time = 0.0
	_hurt_time = 1.4
	animator.play_back(&"fall", 1.4)
	collision_layer = CREATURES
	collision_mask = _stopped_by
	($Hittable/Shape as CollisionShape3D).set_deferred(&"disabled", false)
	if _closer_look:
		_closer_look.enabled = false
	rose.emit()


func _show_hit() -> void:
	HitFlash.on(_model)
	if hit_effect:
		OneShot.play(hit_effect, get_parent(), chest())


func _speak() -> void:
	var hud := Hud.of(self)
	if hud and creature.words.has(mood) and awareness.prey and global_position.distance_to(awareness.prey.global_position) < 40.0:
		hud.say("%s: %s" % [creature.display_name, creature.words[mood]])
