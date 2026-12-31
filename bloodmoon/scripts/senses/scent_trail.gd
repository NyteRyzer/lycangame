class_name ScentTrail
extends Path3D
## A smell left along a path. Draw the curve in the direction the person walked. Only a wolf
## with its nose down sees it.

const GROUP := &"scent_trails"
const PUFF_SPACING := 0.09
const PUFF_SIZE := Vector2(0.24, 0.30)
const FADE_TIME := 0.5
## How much of it heavy rain takes away.
const RAIN_WASHES := 0.6

@export var material: ShaderMaterial
@export var colour := Color(0.95, 0.20, 0.30)

var _puffs: MultiMeshInstance3D
var _shown := 0.0
var _wanted := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_puffs = _build()
	add_child(_puffs)
	_puffs.visible = false
	set_process(false)


func show_scent(on: bool) -> void:
	_wanted = on
	set_process(true)


func is_showing() -> bool:
	return _wanted


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if _wanted else 0.0, delta / FADE_TIME)
	_puffs.visible = _shown > 0.0
	_puffs.set_instance_shader_parameter(&"shown", _shown * (1.0 - RAIN_WASHES * Weather.rain()))
	if _shown == (1.0 if _wanted else 0.0):
		set_process(false)


func _build() -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_custom_data = true
	puffs.mesh = quad
	puffs.instance_count = int(curve.get_baked_length() / PUFF_SPACING)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in puffs.instance_count:
		var along := i * PUFF_SPACING
		var strand := i % 3
		var weave := Vector3(sin(along * 0.9 + strand * 2.1), sin(along * 1.4 + strand * 1.7) * 0.6, cos(along * 0.7 + strand * 2.6)) * 0.22
		var size := random.randf_range(0.7, 1.5)
		var place := curve.sample_baked(along) + weave
		puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(PUFF_SIZE.x * size, PUFF_SIZE.y * size, 1.0)), place))
		puffs.set_instance_custom_data(i, Color(along, random.randf(), strand / 3.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = puffs
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter(&"colour", colour)
	return node
