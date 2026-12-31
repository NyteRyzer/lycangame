class_name PathRegion
extends NavigationRegion3D
## Paths worked out on a coarser grid than usual, for large maps. The map's grid has to match
## before the paths are added to it.


func _enter_tree() -> void:
	if navigation_mesh:
		NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, navigation_mesh.cell_size)
		NavigationServer3D.map_set_merge_rasterizer_cell_scale(get_world_3d().navigation_map, 0.2)


func _exit_tree() -> void:
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, ProjectSettings.get_setting("navigation/3d/default_cell_size", 0.25))
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(get_world_3d().navigation_map, 1.0)
