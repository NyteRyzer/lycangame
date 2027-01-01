extends SceneTree
## Works out where creatures can walk in a map and saves it beside the scene. Run it again
## after moving anything solid:
##   godot --headless --path . -s tools/bake_paths.gd -- res://scenes/locations/blackwood_yard.tscn


## Solid things that come and go, and so are not worked round.
const PASSING := &"passing"


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	for path in OS.get_cmdline_user_args():
		var map := (load(path) as PackedScene).instantiate()
		root.add_child(map)
		await physics_frame
		var ways := ways_through(map)
		var to := path.replace("res://scenes/locations/", "res://data/paths/").replace(".tscn", ".res")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/paths"))
		ResourceSaver.save(ways, to)
		print("%s: %d places to walk" % [to, ways.get_polygon_count()])
		map.queue_free()
	quit()


static func ways_through(map: Node, room := 0.5) -> NavigationMesh:
	var ways := NavigationMesh.new()
	ways.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	ways.geometry_collision_mask = 1
	ways.agent_radius = room
	ways.agent_height = 2.0
	ways.agent_max_climb = 0.25
	ways.agent_max_slope = 42.0
	ways.region_min_size = 12.0
	if map.get_node_or_null("Paths") is PathRegion:  # large, so coarser
		ways.cell_size = 0.5
		ways.agent_max_climb = 0.5
	var ground := NavigationMeshSourceGeometryData3D.new()
	var layers := {}
	for body: CollisionObject3D in map.get_tree().get_nodes_in_group(PASSING):  # only there some nights
		layers[body] = body.collision_layer
		body.collision_layer = 0
	NavigationServer3D.parse_source_geometry_data(ways, ground, map)
	for body: CollisionObject3D in layers:
		body.collision_layer = layers[body]
	NavigationServer3D.bake_from_source_geometry_data(ways, ground)
	_drop_slivers(ways)
	return ways


## Baking now and then leaves a sliver whose side is shared by two others already, which the
## engine complains about each time the map is opened. The smallest of the three goes.
static func _drop_slivers(ways: NavigationMesh) -> void:
	var corners := ways.vertices
	var all: Array[PackedInt32Array] = []
	var sizes := PackedFloat32Array()
	for i in ways.get_polygon_count():
		var one := ways.get_polygon(i)
		var size := 0.0
		for k in range(1, one.size() - 1):
			size += (corners[one[k]] - corners[one[0]]).cross(corners[one[k + 1]] - corners[one[0]]).length()
		all.append(one)
		sizes.append(size)
	var sides := {}
	for i in all.size():
		for k in all[i].size():
			var a := corners[all[i][k]]
			var b := corners[all[i][(k + 1) % all[i].size()]]
			var side: Array = [a, b] if a < b else [b, a]
			(sides.get_or_add(side, []) as Array).append(i)
	var gone := {}
	for side: Array in sides:
		var sharing: Array = (sides[side] as Array).filter(func(i: int) -> bool: return i not in gone)
		sharing.sort_custom(func(a: int, b: int) -> bool: return sizes[a] < sizes[b])
		for i in sharing.size() - 2:
			gone[sharing[i]] = true
	if gone.is_empty():
		return
	ways.clear_polygons()
	for i in all.size():
		if i not in gone:
			ways.add_polygon(all[i])
