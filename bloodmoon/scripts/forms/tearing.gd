class_name Tearing
extends RefCounted
## Tears a clothed body open from the inside, with fur showing through.

const SHADER := preload("res://assets/characters/tearing.gdshader")
const AMOUNT := &"tear"
## Cloth gives way before leather, and skin last.
const TOUGHNESS: Dictionary[StringName, float] = {&"Jacket": 0.12, &"Jeans": 0.0, &"Boots": 0.35, &"Body": 0.22}


## Dresses a model in materials that can tear. Costs nothing to look at until it does.
static func wear(model: Node) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var was := part.get_active_material(0) as BaseMaterial3D
		if was == null or part.name not in TOUGHNESS:
			continue
		var torn := ShaderMaterial.new()
		torn.shader = SHADER
		torn.set_shader_parameter(&"albedo", was.albedo_color)
		torn.set_shader_parameter(&"colour_map", was.albedo_texture)
		torn.set_shader_parameter(&"normal_map", was.normal_texture)
		torn.set_shader_parameter(&"rough_map", was.roughness_texture)
		torn.set_shader_parameter(&"toughness", TOUGHNESS[part.name])
		part.material_override = torn


static func set_on(model: Node, amount: float) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var torn := part.material_override as ShaderMaterial
		if torn and torn.shader == SHADER:
			torn.set_shader_parameter(AMOUNT, amount)


static func of(model: Node) -> float:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var torn := part.material_override as ShaderMaterial
		if torn and torn.shader == SHADER:
			return torn.get_shader_parameter(AMOUNT) if torn.get_shader_parameter(AMOUNT) != null else 0.0
	return 0.0
