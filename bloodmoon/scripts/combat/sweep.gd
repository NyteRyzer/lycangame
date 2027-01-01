class_name Sweep
extends RefCounted
## Finds what a blow would land on.

const HITTABLE := 8
const WORLD := 1


## Everything from the body out to `reach`, so something pressed up close is not missed.
static func ahead(body: CharacterBody3D, side: StringName, attack: AttackConfig, direction: Vector3, reach: float) -> Array[Hittable]:
	var shape := CapsuleShape3D.new()
	shape.radius = attack.width
	shape.height = reach + attack.width * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var centre := body.global_position + direction * reach * 0.5 + Vector3.UP * attack.height
	query.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction)), centre)
	query.collision_mask = HITTABLE
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var out: Array[Hittable] = []
	for hit in body.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var target := hit.collider as Hittable
		if target and (target.side == &"" or target.side != side) and (target.global_position - body.global_position).dot(direction) > 0.0:
			out.append(target)
	return out


## Everything within `reach` of a point, on any side of it.
static func around(body: CharacterBody3D, side: StringName, centre: Vector3, reach: float) -> Array[Hittable]:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = reach
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, centre)
	query.collision_mask = HITTABLE
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var out: Array[Hittable] = []
	for hit in body.get_world_3d().direct_space_state.intersect_shape(query, 24):
		var target := hit.collider as Hittable
		if target and (target.side == &"" or target.side != side):
			out.append(target)
	return out


## False if part of the world other than the target itself is in the way.
static func is_clear(body: CharacterBody3D, from: Vector3, target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, target.global_position, WORLD, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (target.owner != null and (hit.collider == target.owner or target.owner.is_ancestor_of(hit.collider)))
