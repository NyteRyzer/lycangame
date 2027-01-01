extends TestCase
## Every map: its ways in and out, and whether what is placed in it can be got at.

const MAPS := "res://scenes/locations/"

var _map: Node3D
var _player: Player


func _open(map: String) -> void:
	Chronicle.reset()
	Chronicle.minutes = Clock.at(1, 12.0)
	Weather.forced = 0
	_map = (load(MAPS + map + ".tscn") as PackedScene).instantiate()
	add_child(_map)
	_player = _map.get_node("Player")
	_player.input_source = ScriptedInput.new()
	for enemy in _map.find_children("*", "Enemy", true, false):
		enemy.queue_free()
	await frames(6)


func _stand(at: Vector3, towards: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	var to := towards - at
	_player.facing = atan2(to.x, to.z)
	_player.reset_physics_interpolation()


func _names() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(MAPS):
		if file.ends_with(".tscn"):
			out.append(file.get_basename())
	return out


func _arrivals(map: String) -> Array[String]:
	var state := (load(map) as PackedScene).get_state()
	var out: Array[String] = []
	for i in state.get_node_count():
		if "arrivals" in state.get_node_groups(i):
			out.append(String(state.get_node_name(i)))
	return out


func test_every_way_out_leads_somewhere() -> void:
	check(_names().size() >= 17, "there should be more maps than %s" % str(_names()))
	for map in _names():
		var state := (load(MAPS + map + ".tscn") as PackedScene).get_state()
		for i in state.get_node_count():
			var to := ""
			var by := ""
			for p in state.get_node_property_count(i):
				match state.get_node_property_name(i, p):
					&"destination": to = state.get_node_property_value(i, p)
					&"arrive_at": by = String(state.get_node_property_value(i, p))
			if to == "":
				continue
			check(ResourceLoader.exists(to), "%s: %s leads to %s, which is not there" % [map, state.get_node_name(i), to])
			if ResourceLoader.exists(to):
				check(by in _arrivals(to), "%s: %s arrives at %s, which %s does not have" % [map, state.get_node_name(i), by, to])


## Somebody arriving stands on something, stays where they are put, and faces open ground.
func _check_arrivals(map: String) -> void:
	for mark: Marker3D in _map.find_children("*", "Marker3D", true, false):
		if not mark.is_in_group("arrivals"):
			continue
		_stand(mark.global_position + Vector3.UP * 0.05, mark.global_position - mark.global_basis.z)
		await frames(20)
		var moved := _player.global_position - mark.global_position
		check(_player.is_on_floor() and absf(moved.y) < 0.6 and Vector2(moved.x, moved.z).length() < 0.25, "%s: arriving at %s ends up %s away" % [map, mark.name, moved.snapped(Vector3.ONE * 0.01)])
		var ahead := -mark.global_basis.z * 1.2
		check(not _player.test_move(_player.global_transform.translated(Vector3.UP * 0.3), ahead), "%s: %s faces a wall" % [map, mark.name])


## Everything that can be used can be used from somewhere.
func _check_uses(map: String) -> void:
	for thing: Interactable in _map.find_children("*", "Interactable", true, false):
		if not thing.enabled or not thing.is_visible_in_tree() or _player.is_ancestor_of(thing) or thing.process_mode == PROCESS_MODE_DISABLED or not thing.can_process():
			continue
		var found := false
		for ring: float in [0.9, 1.35, 0.6]:
			for i in 12:
				var way := Vector3(sin(i * TAU / 12), 0, cos(i * TAU / 12))
				var spot := _floor_under(thing.global_position + way * minf(ring, thing.reach - 0.05))
				if spot == Vector3.INF:
					continue
				_stand(spot + Vector3.UP * 0.03, thing.global_position)
				if _player.test_move(_player.global_transform.translated(Vector3.UP * 0.05), Vector3.ZERO):
					continue
				await frames(3)
				_stand(_player.global_position, thing.global_position)
				await frames(1)
				if _player.interactor.current == thing:
					found = true
					break
			if found:
				break
		check(found, "%s: nobody can use %s (%s) at %s" % [map, thing.get_parent().name, thing.prompt, thing.global_position.snapped(Vector3.ONE * 0.1)])


func _floor_under(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.2, point + Vector3.DOWN * 2.4, 1)
	var hit := _map.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else Vector3.INF


## What is written down by name in the map is there.
func _check_names(map: String) -> void:
	for talker in _map.find_children("*", "Talker", true, false) + _map.find_children("*", "SpokenStart", true, false):
		check(FileAccess.file_exists("res://data/talk/%s.txt" % talker.get("talk")), "%s: no talk called %s" % [map, talker.get("talk")])
	for spot: ClueSpot in _map.find_children("*", "ClueSpot", true, false):
		check(CaseFile.clue_named(spot.clue) != null, "%s: no clue called %s" % [map, spot.clue])
	var places := {}
	for mark in _map.find_children("*", "Marker3D", true, false):
		if mark.is_in_group("places"):
			places[String(mark.name)] = mark
	for one: Resident in _map.find_children("*", "Resident", true, false):
		var last: Marker3D = null
		for line in one.timetable.split("\n", false):
			var place := line.get_slice(" ", 1)
			check(place == "away" or place in places, "%s: %s wants to be at %s" % [map, one.name, place])
			if place not in places:
				continue
			if last:
				var path := NavigationServer3D.map_get_path(_map.get_world_3d().navigation_map, last.global_position, (places[place] as Node3D).global_position, true)
				check(not path.is_empty() and path[-1].distance_to((places[place] as Node3D).global_position) < 1.2, "%s: %s cannot walk from %s to %s" % [map, one.name, last.name, place])
			last = places[place]


func _check(map: String) -> void:
	await _open(map)
	await _check_arrivals(map)
	await _check_uses(map)
	_check_names(map)
	Weather.forced = -1
	_map.free()


func test_ashford_block() -> void:
	await _check("ashford_block")


func test_blackwood_yard() -> void:
	await _check("blackwood_yard")


func test_county() -> void:
	await _check("county")


func test_mill_row() -> void:
	await _check("mill_row")


func test_small_rooms() -> void:
	for map: String in ["hotel_room", "radio_booth", "church", "store", "farmhouse", "cabin", "barn"]:
		await _check(map)


func test_dark_places() -> void:
	for map: String in ["cave", "station", "flume_tunnels", "ice_house", "root_cellar", "bank"]:
		await _check(map)


## Every body jumping at every wall and everything in the room, for a good while. Under a
## roof one stays under it.
func _try_to_get_out(name_: String) -> void:
	Chronicle.reset()
	var map := (load("res://scenes/locations/%s.tscn" % name_) as PackedScene).instantiate()
	add_child(map)
	empty_of_enemies(map)
	await frames(10)
	var player: Player = map.get_node("Player")
	player.input_source = ScriptedInput.new()
	var start := player.global_position
	seed(11)
	for form in player.forms:
		player.global_position = start
		player.apply_form(form)
		player.change_state(&"ground")
		var above := 0
		for i in 60 * 22:
			if i % 50 == 0:
				player.camera.yaw = randf() * TAU
			player.input_source.move = Vector2(0, 1)
			player.input_source.sprint = i % 100 < 50
			player.input_source.jump = i % 24 == 0
			await frames(1)
			if player.is_on_floor():
				var over := PhysicsRayQueryParameters3D.create(player.chest(), player.chest() + Vector3.UP * 40.0, 1)
				if map.get_world_3d().direct_space_state.intersect_ray(over).is_empty():
					above += 1
		check(above == 0, "%s: the %s got out through the roof, last at %s" % [name_, form.display_name, player.global_position.snapped(Vector3.ONE * 0.1)])


func test_nobody_walks_into_a_home_as_a_beast() -> void:
	var homes := 0
	for name_: String in ["ashford_block", "county", "mill_row"]:
		var state := (load(MAPS + name_ + ".tscn") as PackedScene).get_state()
		var doors: Array[String] = []
		for i in state.get_node_count():
			for p in state.get_node_property_count(i):
				if state.get_node_property_name(i, p) == &"destination":
					var to := (state.get_node_property_value(i, p) as String).get_file().get_basename()
					if to in ["hotel_room", "church", "store", "radio_booth", "farmhouse", "cabin"]:
						doors.append(str(state.get_node_path(i)) + "/Interactable")
		for i in state.get_node_count():
			if str(state.get_node_path(i)) in doors:
				homes += 1
				var needs := Interactable.Needs.HANDS
				for p in state.get_node_property_count(i):
					if state.get_node_property_name(i, p) == &"needs":
						needs = state.get_node_property_value(i, p)
				check(needs == Interactable.Needs.HUMAN_HANDS, "%s lets a beast in" % state.get_node_path(i))
	check(homes == 6, "found %d homes, not 6" % homes)


func test_no_way_out_through_the_roof_of_small_rooms() -> void:
	for name_: String in ["hotel_room", "radio_booth", "root_cellar"]:
		await _try_to_get_out(name_)


func test_no_way_out_through_the_roof_of_houses() -> void:
	for name_: String in ["farmhouse", "cabin", "store", "bank"]:
		await _try_to_get_out(name_)


func test_no_way_out_through_the_roof_of_large_rooms() -> void:
	for name_: String in ["church", "barn", "cave"]:
		await _try_to_get_out(name_)


func test_no_way_out_through_the_roof_of_halls() -> void:
	for name_: String in ["station", "flume_tunnels", "ice_house"]:
		await _try_to_get_out(name_)
