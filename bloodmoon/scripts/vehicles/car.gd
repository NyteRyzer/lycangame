class_name Car
extends CharacterBody3D
## The hunter's car. Handles like a heavy old saloon: slow off the line, wide in the turns.
##
## DriveState feeds it the controls. It has no driver of its own, and stands still without one.

const GROUP := &"cars"
const TOP := 19.0
const BACKWARDS := 5.0
const PULL := 6.5
const BRAKES := 15.0
const ROLLING := 1.6
const TURN := 0.55
const WHEELBASE := 2.7
const WHEEL_RADIUS := 0.33
const GRAVITY := 22.0
## Slower than this it does nobody any harm.
const HARMFUL := 5.0
const PARKED_ON := 1
const DRIVEN_ON := 16

## Where it stands until the hunter first drives it. In every other map it is only there once
## it has been driven in.
@export var starts_here := false
## Needed to drive it.
@export var condition := "item:car_keys"

var speed := 0.0
var steer := 0.0
var driver: Player
var _braking := false

var _heading := 0.0
var _tilt := Basis.IDENTITY
var _bumped: Array[Enemy] = []

@onready var _model: Node3D = $Model
@onready var _wheels: Array[Node] = $Model/Wheels.get_children()
@onready var _lights: Node3D = $Model/Lights
@onready var _in: Interactable = $Interactable
@onready var way_out: Interactable = $WayOut
@onready var radio: Radio = $Radio


func _ready() -> void:
	add_to_group(GROUP)
	var turned := global_rotation.y
	global_rotation = Vector3.ZERO
	put_at(global_position, turned)
	_find_place.call_deferred()
	_in.used.connect(_get_in)
	Chronicle.news.changed.connect(_refresh)
	_refresh()
	_lights.visible = false


## Which map this is, by its file.
func _map() -> String:
	return owner.scene_file_path if owner else ""


func _find_place() -> void:
	if driver:
		return
	if Chronicle.car_map == _map() and _map() != "":
		put_at(Chronicle.car_position, Chronicle.car_turned)
	elif Chronicle.car_map != "" or not starts_here and owner:
		_set_there(false)


func put_at(point: Vector3, turned: float) -> void:
	_set_there(true)
	global_position = point
	_heading = turned
	speed = 0.0
	velocity = Vector3.ZERO
	_tilt = Basis(Vector3.UP, turned)
	_model.basis = _tilt
	($Shape as CollisionShape3D).rotation.y = turned
	reset_physics_interpolation()


func _set_there(there: bool) -> void:
	visible = there
	process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED


func _refresh() -> void:
	_in.enabled = driver == null and Conditions.met(condition)


func _get_in(player: Player) -> void:
	player.change_state(&"drive", self)


func take(player: Player) -> void:
	driver = player
	collision_layer = DRIVEN_ON
	_lights.visible = true
	radio.run(true)
	_refresh()


## Puts the driver down beside the car. False if there is no room on either side.
func let_out() -> bool:
	for side: float in [1.0, -1.0]:
		for along: float in [0.3, -1.2, 1.6]:
			var spot := global_position + Basis(Vector3.UP, _heading) * Vector3(side * 1.55, 0.35, along)
			var at := Transform3D(Basis.IDENTITY, spot)
			if driver.test_move(at, Vector3.ZERO) or driver.test_move(Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 1.6), spot - global_position - Vector3.UP * 1.6):
				continue
			driver.global_position = spot
			driver.velocity = Vector3.ZERO
			driver.reset_physics_interpolation()
			driver = null
			speed = 0.0
			collision_layer = PARKED_ON
			_lights.visible = false
			radio.run(false)
			Chronicle.car_map = _map()
			Chronicle.car_position = global_position
			Chronicle.car_turned = _heading
			_refresh()
			return true
	return false


func heading() -> float:
	return _heading


## Leaving rubber on the road.
func is_braking_hard() -> bool:
	return _braking


func forward() -> Vector3:
	return Vector3(sin(_heading), 0.0, cos(_heading))


## One step of driving. `pull` and `turn` are -1 to 1.
func drive(pull: float, turn: float, handbrake: bool, delta: float) -> void:
	_braking = handbrake and absf(speed) > 3.0 or pull * speed < -8.0
	if handbrake:
		speed = move_toward(speed, 0.0, BRAKES * delta)
	elif pull * speed < -0.1:
		speed = move_toward(speed, 0.0, BRAKES * absf(pull) * delta)
	elif pull > 0.0:
		speed = move_toward(speed, TOP * pull, PULL * (1.0 - 0.7 * speed / TOP) * delta)
	elif pull < 0.0:
		speed = move_toward(speed, BACKWARDS * pull, PULL * 0.7 * delta)
	else:
		speed = move_toward(speed, 0.0, ROLLING * delta)
	# The faster it goes the less the wheels may turn.
	var limit := TURN / (1.0 + absf(speed) * 0.11)
	steer = move_toward(steer, -turn * limit, 1.6 * delta)
	_heading = wrapf(_heading + speed / WHEELBASE * tan(steer) * delta, -PI, PI)


func _physics_process(delta: float) -> void:
	if driver == null:
		speed = move_toward(speed, 0.0, BRAKES * delta)
	var way := forward() * speed
	velocity = Vector3(way.x, velocity.y - GRAVITY * delta if not is_on_floor() else -1.0, way.z)
	if driver or not is_on_floor():
		Footwork.step_up(self, 0.3, delta)
		var wanted := absf(speed)
		move_and_slide()
		if get_slide_collision_count() and wanted > 1.0:
			_bump(wanted)
	($Shape as CollisionShape3D).rotation.y = _heading
	_lean(delta)
	for wheel: Node3D in _wheels:
		wheel.rotation.x += speed * delta / WHEEL_RADIUS
		if wheel.position.z > 0.0:
			wheel.rotation.y = steer


func _bump(wanted: float) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var enemy := hit.get_collider() as Enemy
		if enemy and wanted > HARMFUL and enemy not in _bumped:
			_bumped.append(enemy)
			enemy.hittable().struck.emit(Blow.new(wanted * 0.45, forward() * signf(speed), driver, 1.5))
			get_tree().create_timer(1.0, false).timeout.connect(func() -> void: _bumped.erase(enemy))
			Sounds.at(self, &"crash", -6.0, 80.0, 0.8)
			speed *= 0.8
			return
		if absf(hit.get_normal().y) < 0.6:
			var into := absf(hit.get_normal().dot(forward()))
			if wanted * into > 4.0 and driver:
				driver.camera.shake(0.015 * wanted * into)
				Sounds.at(self, &"crash", lerpf(-14.0, 0.0, clampf(wanted * into / 16.0, 0.0, 1.0)), 80.0)
			speed *= 1.0 - 0.8 * into


## Sits level with the ground under its four corners.
func _lean(delta: float) -> void:
	var level := Vector3.UP
	if is_on_floor():
		var space := get_world_3d().direct_space_state
		var heights: Array[float] = []
		for corner: Vector3 in [Vector3(0, 0, 1.4), Vector3(0, 0, -1.4), Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0)]:
			var from := global_position + Basis(Vector3.UP, _heading) * corner + Vector3.UP
			var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.2, 1, [get_rid()])
			var hit := space.intersect_ray(query)
			heights.append(hit.position.y if hit else global_position.y)
		var along := Vector3(0, heights[0] - heights[1], 2.8)
		var across := Vector3(1.4, heights[2] - heights[3], 0)
		level = along.cross(across).normalized()
	var wanted := Basis(Vector3.UP, _heading) * Basis(Quaternion(Vector3.UP, level))
	_tilt = _tilt.slerp(wanted, 1.0 - exp(-12.0 * delta)).orthonormalized()
	_model.basis = _tilt
