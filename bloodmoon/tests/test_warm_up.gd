extends TestCase
## Getting shaders ready before a map opens. A Mac compiles each one the first time it is
## used, and doing them all at once freezes the game for minutes.

const MAPS := "res://scenes/locations/"


func _maps() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(MAPS):
		if file.ends_with(".tscn"):
			out.append(MAPS + file)
	return out


func _warm(map: String) -> WarmUp:
	var warm := WarmUp.new()
	add_child(warm)
	await warm.run(map)
	return warm


func test_finds_everything_the_maps_are_made_of() -> void:
	for path in _maps():
		var ready := (await _warm(path)).materials_seen()
		var map := (load(path) as PackedScene).instantiate()
		for part: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count() if part.mesh else 0:
				var material := part.get_active_material(i)
				check(material == null or material in ready, "%s: nothing got %s ready" % [map.name, part.name])
		map.free()
		check(ready.size() > 15, "only %d materials" % ready.size())


func test_shows_how_far_it_has_got() -> void:
	var warm := WarmUp.new()
	add_child(warm)
	var told: Array[float] = []
	warm.progressed.connect(func(share: float) -> void: told.append(share))
	await warm.run(_maps()[0])
	check(told.size() > 10, "only %d steps" % told.size())
	for i in range(1, told.size()):
		check(told[i] >= told[i - 1], "went back from %.2f to %.2f" % [told[i - 1], told[i]])
	near(told[-1], 1.0, 0.001, "ends at")


## Reflections made the renderer compile a second version of every material.
func test_no_map_asks_for_the_dearest_shaders() -> void:
	for path in _maps():
		var map := (load(path) as PackedScene).instantiate()
		for node: WorldEnvironment in map.find_children("*", "WorldEnvironment", true, false):
			var air := node.environment
			check(not (air.ssr_enabled or air.sdfgi_enabled or air.ssil_enabled), map.name + " should do without")
		check(true, map.name)
		map.free()


func test_the_screen_uncovers_a_map() -> void:
	var screen := (load(LoadingScreen.SCENE) as PackedScene).instantiate() as LoadingScreen
	get_tree().root.add_child(screen)
	screen._go(_maps()[0])
	var give_up := Time.get_ticks_msec() + 30000
	while is_instance_valid(screen) and Time.get_ticks_msec() < give_up:
		await get_tree().process_frame
	check(not is_instance_valid(screen), "should be gone")
	var scene := get_tree().current_scene
	check(scene != null and scene.scene_file_path == _maps()[0], "should be in the map")
	get_tree().current_scene = null
	scene.queue_free()
	await frames(2)
