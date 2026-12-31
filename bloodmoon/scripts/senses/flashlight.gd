class_name Flashlight
extends Sense
## The hunter's torch, clipped to the jacket. It points where the camera looks.

## How quickly the beam catches up with the view.
const FOLLOW := 14.0
## Ahead of the chest, so the hunter's own body does not block it.
const AHEAD := 0.4

@onready var _beam: SpotLight3D = $Beam


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_beam.visible = active


func _changed() -> void:
	_beam.visible = active
	if active:
		_beam.global_basis = player.camera.camera.global_basis


func _process(delta: float) -> void:
	if not active:
		return
	var view := player.camera.camera.global_basis.orthonormalized()
	_beam.global_basis = _beam.global_basis.orthonormalized().slerp(view, 1.0 - exp(-FOLLOW * delta))
	var body := player.get_global_transform_interpolated().origin
	var height := 0.6 if player.is_low() else 1.3
	_beam.global_position = body + Vector3.UP * height - view.z * AHEAD
