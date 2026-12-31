class_name Scent
extends Sense
## The wolf's nose. Scent trails hang in the air as drifting colour, moving the way whoever
## left them went.

@onready var _veil: SenseVeil = $Veil


func _changed() -> void:
	_veil.show_veil(active)
	for node in get_tree().get_nodes_in_group(ScentTrail.GROUP):
		(node as ScentTrail).show_scent(active)


func _exit_tree() -> void:
	set_active(false)
