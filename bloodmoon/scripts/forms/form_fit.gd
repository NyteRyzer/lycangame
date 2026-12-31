class_name FormFit
extends RefCounted
## Room found for a form's body: where its feet go, and whether it has to stay low.

## How far to the side a bigger body may shift to find room for itself.
const SHIFTS: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]

var feet: Vector3
var low: bool


func _init(at: Vector3, crouched: bool) -> void:
	feet = at
	low = crouched


## Where another form's body could go without leaving the spot, or null. Prefers standing.
static func find(player: Player, next: FormConfig) -> FormFit:
	for crouched: bool in [false, true]:
		for shift in SHIFTS:
			for turn in 1 if shift == 0.0 else 8:
				var aside := Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * shift
				var at := player.global_position + aside
				if shift > 0.0 and (player.test_move(player.global_transform, aside) or not _has_floor(player, at)):
					continue
				if fits(player, next, at, crouched):
					return FormFit.new(at, crouched)
		if next != player.forms[0]:
			break  # only the hunter is small enough to turn up crawling
	return null


## Whether this form's body fits with its feet at this point.
static func fits(player: Player, form: FormConfig, at: Vector3, crouched: bool) -> bool:
	var body := CylinderShape3D.new()
	body.radius = form.radius - 0.02
	body.height = (form.slide_height if crouched else form.stand_height) - 0.08
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = at + Vector3.UP * (0.06 + body.height * 0.5)
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


static func _has_floor(player: Player, at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, player.collision_mask, [player.get_rid()])
	return not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
