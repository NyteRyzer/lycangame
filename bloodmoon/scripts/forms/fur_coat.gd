class_name FurCoat
extends Node3D
## Grows fur on the model inside it: the same body drawn again and again, a little further out.
##
## The shells cast no shadow. The body under them already does.

const SHADER := preload("res://assets/characters/fur.gdshader")

## More shells look softer and cost more to draw.
@export_range(4, 32) var shells := 18
@export var length_scale := 1.0
@export var density := 235.0
## Multiplied with the colours painted on the model.
@export var tint := Color.WHITE
## The same for what is left of the clothes.
@export var cloth_tint := Color.WHITE

## How much of its full length the fur has reached.
var growth := 1.0:
	set(value):
		growth = value
		for layer in _layers:
			layer.set_shader_parameter(&"length_scale", length_scale * growth)

var _layers: Array[ShaderMaterial] = []


func _ready() -> void:
	var cloth := find_child("Jeans", true, false) as MeshInstance3D
	if cloth and cloth_tint != Color.WHITE:
		var dyed := cloth.get_active_material(0).duplicate() as BaseMaterial3D
		dyed.albedo_color *= cloth_tint
		cloth.material_override = dyed
	var body := find_children("Body", "MeshInstance3D", true, false)[0] as MeshInstance3D
	body.material_override = _layer(0.0)
	var fur := body.duplicate() as MeshInstance3D
	fur.name = "Fur"
	fur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fur.extra_cull_margin = 0.2
	body.add_sibling(fur)
	var outer: ShaderMaterial = null
	for i in range(shells, 0, -1):
		var layer := _layer(float(i) / shells)
		layer.next_pass = outer
		outer = layer
	fur.material_override = outer


func _layer(height: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"shell", height)
	material.set_shader_parameter(&"length_scale", length_scale)
	material.set_shader_parameter(&"density", density)
	material.set_shader_parameter(&"tint", tint)
	_layers.append(material)
	return material
