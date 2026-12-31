class_name Interactor
extends Node
## Keeps track of the one thing the hunter would use if the button were pressed now.

signal current_changed(interactable: Interactable)

## How far to look. Each interactable sets its own reach within this.
const SEARCH := 2.0
const CHEST := Vector3.UP * 1.2

var current: Interactable

var _probe := SphereShape3D.new()
## Tells a target that was deleted apart from no target. Godot treats both as null.
var _current_id := 0

@onready var _player: Player = owner


func _ready() -> void:
	_probe.radius = SEARCH


func _physics_process(_delta: float) -> void:
	var best := _best() if _player.is_free() and _player.is_on_floor() else null
	var id := best.get_instance_id() if best else 0
	if id != _current_id:
		_current_id = id
		current = best
		current_changed.emit(current)


func use_current() -> bool:
	if not is_instance_valid(current):
		return false
	current.interact(_player)
	return true


func _best() -> Interactable:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform.origin = _player.global_position + CHEST
	query.collision_mask = 4
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var best: Interactable = null
	var best_score := INF
	for hit in _player.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var found := hit.collider as Interactable
		if found == null or not found.can_interact(_player) or not _in_sight(found):
			continue
		var to := found.global_position - _player.global_position
		to.y = 0.0
		var distance := to.length()
		var ahead := to.normalized().dot(_player.facing_direction()) if distance > 0.05 else 1.0
		if ahead < 0.1:
			continue
		var score := distance - ahead * 0.7
		if score < best_score:
			best = found
			best_score = score
	return best


## False if something other than the object itself is in the way.
func _in_sight(target: Interactable) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			_player.global_position + CHEST, target.global_position, 1, [_player.get_rid()])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (target.owner != null and target.owner.is_ancestor_of(hit.collider))
