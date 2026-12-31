class_name LedgeDetector
extends Node
## Finds a ledge ahead that the hunter can climb and stand on.

class Ledge:
	extends RefCounted
	var landing: Vector3

	func _init(at: Vector3) -> void:
		landing = at

## Gap between the downward rays that look for the ledge's near edge.
const PROBE_STEP := 0.12

@onready var _player: Player = owner


## The nearest climbable ledge within reach of the body in this direction, or null.
func find(direction: Vector3, reach: float) -> Ledge:
	var form := _player.form
	var feet := _player.global_position
	var distance := form.radius + 0.05
	while distance <= form.radius + reach:
		var top := _top_at(feet + direction * distance, feet.y)
		if top != Vector3.INF:
			# Stand fully on top where the ledge is deep enough, otherwise right at the edge.
			var landing := _top_at(top + direction * form.radius, feet.y)
			if landing == Vector3.INF or absf(landing.y - top.y) > 0.1:
				landing = top
			return Ledge.new(landing + Vector3.UP * 0.01) if _is_clear(feet, landing) else null
		distance += PROBE_STEP
	return null


## The surface between climb_min and climb_max above the feet at this spot, or INF.
func _top_at(spot: Vector3, feet_height: float) -> Vector3:
	var from := Vector3(spot.x, feet_height + _player.form.climb_max + 0.02, spot.z)
	var to := Vector3(spot.x, feet_height + _player.form.climb_min, spot.z)
	var hit := _ray(from, to, true)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.75:
		return Vector3.INF  # nothing there, a steep surface, or inside a taller wall
	return hit.position


## Room to stand on top, a way up beside it, and nothing thin in between.
func _is_clear(feet: Vector3, landing: Vector3) -> bool:
	var beside := Vector3(feet.x, landing.y, feet.z)
	if not _player.has_room_at(landing) or not _player.has_room_at(beside):
		return false
	# The top of a ceiling is a surface like any other, so look from below as well.
	if not _ray(feet + Vector3.UP * 0.3, beside + Vector3.UP * _player.height(), true).is_empty():
		return false
	var chest := Vector3.UP * 0.6
	return _ray(beside + chest, landing + chest, false).is_empty()


func _ray(from: Vector3, to: Vector3, from_inside: bool) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, Player.WORLD, [_player.get_rid()])
	query.hit_from_inside = from_inside
	return _player.get_world_3d().direct_space_state.intersect_ray(query)
