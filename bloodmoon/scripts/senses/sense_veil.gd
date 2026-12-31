class_name SenseVeil
extends MeshInstance3D
## Dims the whole view so that what a sense picks out stands clear of it.

const FADE_TIME := 0.35

var _shown := 0.0
var _wanted := 0.0


func _ready() -> void:
	visible = false
	set_process(false)


func show_veil(on: bool) -> void:
	_wanted = 1.0 if on else 0.0
	set_process(is_inside_tree())


func _process(delta: float) -> void:
	_shown = move_toward(_shown, _wanted, delta / FADE_TIME)
	visible = _shown > 0.0
	set_instance_shader_parameter(&"shown", _shown)
	if _shown == _wanted:
		set_process(false)
