class_name HitFlash
extends RefCounted
## Lights a body up for an instant, so a blow that lands can be seen to.

const TIME := 0.10


static func on(model: Node3D, colour := Color(1.0, 0.86, 0.78, 0.5)) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = colour
	var parts: Array[MeshInstance3D] = []
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.name != &"Fur" and part.material_overlay == null:
			part.material_overlay = glow
			parts.append(part)
	var tween := model.create_tween()
	tween.tween_property(glow, "albedo_color:a", 0.0, TIME)
	tween.tween_callback(func() -> void:
		for part in parts:
			if is_instance_valid(part):
				part.material_overlay = null)
