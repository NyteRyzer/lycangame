extends SceneTree
## Works out where creatures can walk in a map and saves it beside the scene. Run it again
## after moving anything solid:
##   godot --headless --path . -s tools/bake_paths.gd -- res://scenes/locations/blackwood_yard.tscn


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


static func ways_through(map: Node) -> NavigationMesh:
	var ways := NavigationMesh.new()
	ways.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	ways.geometry_collision_mask = 1
	ways.agent_radius = 0.5
	ways.agent_height = 2.0
	ways.agent_max_climb = 0.25
	ways.agent_max_slope = 42.0
	ways.region_min_size = 12.0
	var ground := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(ways, ground, map)
	NavigationServer3D.bake_from_source_geometry_data(ways, ground)
	return ways
