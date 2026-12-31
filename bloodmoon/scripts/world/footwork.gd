class_name Footwork
extends RefCounted
## Walking up low steps, which a physics body does not do by itself.


## Lifts the body onto anything ahead that is no taller than `height`.
static func step_up(body: CharacterBody3D, height: float, delta: float) -> void:
	var ahead := Vector3(body.velocity.x, 0.0, body.velocity.z) * delta
	if ahead.length_squared() < 0.000001 or not body.test_move(body.global_transform, ahead):
		return
	# Up, forward, then down: if that lands on flat ground, it was a step.
	var rise := Vector3.UP * height
	var hit := KinematicCollision3D.new()
	var raised := body.global_transform
	if body.test_move(raised, rise, hit):
		rise = hit.get_travel()
	raised.origin += rise
	var forward := ahead + ahead.normalized() * 0.05
	if body.test_move(raised, forward):
		return
	raised.origin += forward
	if not body.test_move(raised, -rise, hit) or hit.get_normal().angle_to(Vector3.UP) > body.floor_max_angle:
		return
	if not hit.get_collider() is StaticBody3D and not hit.get_collider() is AnimatableBody3D:
		return  # nobody is a step
	var climbed := rise.y + hit.get_travel().y
	if climbed > 0.01:
		body.global_position.y += climbed + 0.005
