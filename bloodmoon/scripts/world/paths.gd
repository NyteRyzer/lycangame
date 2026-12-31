class_name Paths
extends RefCounted
## Ways around walls, from what tools/bake_paths.gd worked out for the map.


## Points to walk through, the last being as near as can be got. Empty where the map has no
## paths laid out.
static func between(who: Node3D, to: Vector3) -> PackedVector3Array:
	var map := who.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()
	var path := NavigationServer3D.map_get_path(map, who.global_position, to, true)
	if path.size() > 1:
		path.remove_at(0)  # where it already is
	return path
