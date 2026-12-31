class_name Ghostly
extends Node
## Makes the body it is under pale, cold and not all there.

const PALE := Color(0.62, 0.80, 0.95, 0.42)

@export var glow := 0.55


func _ready() -> void:
	_fade.call_deferred()  # after the Costume has dressed them


func _fade() -> void:
	for part: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		if part.is_queued_for_deletion():
			continue
		var own := part.get_active_material(0) as BaseMaterial3D
		if own == null:
			continue
		var pale := own.duplicate() as BaseMaterial3D
		pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		pale.albedo_color = own.albedo_color.lerp(Color(PALE, 1.0), 0.6)
		pale.albedo_color.a = PALE.a
		pale.emission_enabled = true
		pale.emission = Color(PALE, 1.0)
		pale.emission_energy_multiplier = glow
		pale.rim_enabled = true
		part.material_override = pale
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
