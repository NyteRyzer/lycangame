class_name Door
extends Node3D
## Swings away from whoever opens it. Never pushes anyone: if a body is in the way it waits.

const OPEN_ANGLE := deg_to_rad(100.0)
## Player, and later any other character.
const BODIES := 2

@export var swing_speed := 2.6

var _target := 0.0
var _angle := 0.0

@onready var _leaf: AnimatableBody3D = $Leaf
@onready var _leaf_shape: CollisionShape3D = $Leaf/Shape
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(toggle)


func is_open() -> bool:
	return absf(_angle) > OPEN_ANGLE * 0.9


func is_shut() -> bool:
	return is_zero_approx(_angle)


## The free edge of the door, relative to its frame.
func leaf_edge() -> Vector3:
	return _leaf.transform * Vector3(-1.0, 0.0, 0.0)


func toggle(player: Player) -> void:
	if is_zero_approx(_target):
		Sounds.at(self, &"door_open", -8.0)
		_target = OPEN_ANGLE if to_local(player.global_position).z > 0.0 else -OPEN_ANGLE
	else:
		_target = 0.0
	_interactable.prompt = "Open door" if is_zero_approx(_target) else "Close door"


func _physics_process(delta: float) -> void:
	if is_equal_approx(_angle, _target):
		return
	var next := move_toward(_angle, _target, swing_speed * delta)
	if _would_touch_someone(next):
		return
	_angle = next
	if is_shut():
		Sounds.at(self, &"door_shut", -7.0)
	_leaf.rotation.y = -_angle


func _would_touch_someone(angle: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _leaf_shape.shape
	var turned := Transform3D(Basis(Vector3.UP, -angle), _leaf.position)
	query.transform = global_transform * turned * _leaf_shape.transform
	query.margin = 0.03
	query.collision_mask = BODIES
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
