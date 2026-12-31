class_name Hearing
extends Sense
## The hybrid stands still inside its own head and listens. Everything making a noise nearby
## shows as ripples, through walls and all.

## Ripple size grows with distance so far sounds can still be found.
const SIZE_NEAR := 1.6
const SIZE_PER_METRE := 0.09

@export var ripple: PackedScene

var _ripples: Dictionary[NoiseSource, MeshInstance3D] = {}

@onready var _veil: SenseVeil = $Veil


func _changed() -> void:
	_veil.show_veil(active)
	if not active:
		for source: NoiseSource in _ripples.keys():
			_quieten(source)


## Everything heard right now.
func heard() -> Array[NoiseSource]:
	return _ripples.keys()


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for node in get_tree().get_nodes_in_group(NoiseSource.GROUP):
		var source := node as NoiseSource
		var distance := source.global_position.distance_to(player.global_position)
		var audible := distance < source.carries and source.is_visible_in_tree()
		if audible and source not in _ripples:
			_ripples[source] = _add_ripple(source)
		elif not audible and source in _ripples:
			_quieten(source)
		if audible:
			var mesh := _ripples[source]
			mesh.scale = Vector3.ONE * (SIZE_NEAR + distance * SIZE_PER_METRE)
			mesh.set_instance_shader_parameter(&"strength", clampf(1.4 - distance / source.carries, 0.25, 1.0))


func _add_ripple(source: NoiseSource) -> MeshInstance3D:
	var mesh := ripple.instantiate() as MeshInstance3D
	source.add_child(mesh)
	source.tree_exiting.connect(_quieten.bind(source))
	mesh.set_instance_shader_parameter(&"every", source.every)
	mesh.set_instance_shader_parameter(&"offset", source.get_index() * 0.37)
	return mesh


func _quieten(source: NoiseSource) -> void:
	source.tree_exiting.disconnect(_quieten)
	_ripples[source].queue_free()
	_ripples.erase(source)


func _exit_tree() -> void:
	set_active(false)
