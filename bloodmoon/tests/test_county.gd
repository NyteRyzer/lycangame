extends TestCase
## Ashford County: driving round it, walking its edges, and whether its paths are up to date.

const COUNTY := "res://scenes/locations/county.tscn"
const BakePaths := preload("res://tools/bake_paths.gd")
const ROAD: Array[Vector2] = [Vector2(-46, 140), Vector2(-30, 118), Vector2(-14, 88), Vector2(12, 66), Vector2(42, 44), Vector2(61, 28), Vector2(65, 2), Vector2(56, -38),
	Vector2(22, -72), Vector2(-24, -94), Vector2(-74, -106), Vector2(-124, -96), Vector2(-172, -74), Vector2(-198, -34), Vector2(-196, 14), Vector2(-181, 54), Vector2(-160, 100), Vector2(-122, 134), Vector2(-80, 146), Vector2(-49, 146)]

var _county: Node3D
var _player: Player


func _open() -> void:
	Chronicle.reset()
	Chronicle.set_flag(&"bridge_open")
	Weather.forced = 0
	_county = (load(COUNTY) as PackedScene).instantiate()
	add_child(_county)
	_player = _county.get_node("Player")
	_player.input_source = ScriptedInput.new()
	for enemy in _county.find_children("*", "Enemy", true, false):
		enemy.queue_free()
	await seconds(0.3)


func test_paths_match_the_map() -> void:
	await _open()
	var saved := (_county.get_node("Paths") as NavigationRegion3D).navigation_mesh
	var fresh := BakePaths.ways_through(_county)
	check(saved.get_polygon_count() == fresh.get_polygon_count() and saved.vertices == fresh.vertices,
			"solid things have moved: run tools/bake_paths.gd again")


## Round the whole loop at the speed people drive, keeping to the road.
func test_the_road_can_be_driven() -> void:
	await _open()
	var car: Car = _county.get_node("Car")
	car.put_at(_player.global_position, atan2(4, -10))
	Chronicle.give(&"car_keys")
	_player.change_state(&"drive", car)
	await seconds(0.3)
	var line := Curve3D.new()
	for i in ROAD.size():
		var before := ROAD[maxi(i - 1, 0)]
		var after := ROAD[mini(i + 1, ROAD.size() - 1)]
		var bend := (after - before) / 6.0
		line.add_point(Vector3(ROAD[i].x, 0, ROAD[i].y), Vector3(-bend.x, 0, -bend.y), Vector3(bend.x, 0, bend.y))
	var slow := 0.0
	var far := 0.0
	var off := 0.0
	for i in 60 * 110:
		var here := Vector3(car.global_position.x, 0, car.global_position.z)
		var along := line.get_closest_offset(here)
		far = maxf(far, along)
		if along > line.get_baked_length() - 6.0:
			break
		if i > 120:
			off = maxf(off, line.sample_baked(along).distance_to(here))
		var to := line.sample_baked(minf(along + 9.0, line.get_baked_length())) - here
		var turn := angle_difference(car.heading(), atan2(to.x, to.z))
		_player.input_source.move = Vector2(clampf(-turn * 2.5, -1, 1), 1.0 if car.speed < 13.0 else 0.0)
		slow = slow + 1.0 / 60.0 if car.speed < 1.0 else 0.0
		if slow > 4.0:
			break
		await frames(1)
	check(slow < 4.0, "stuck at %s after %.0f m" % [car.global_position.snapped(Vector3.ONE * 0.1), far])
	check(far > line.get_baked_length() - 8.0, "only got %.0f of %.0f m" % [far, line.get_baked_length()])
	check(off < 4.0, "%.1f m off the middle of the road" % off)


func test_nothing_leads_out() -> void:
	await _open()
	for start: Vector2 in [Vector2(-226, 0), Vector2(226, 0), Vector2(-226, -140), Vector2(100, -166), Vector2(-100, -166), Vector2(100, 168), Vector2(-200, 150), Vector2(224, 120)]:
		var out := Vector2(signf(start.x) if absf(start.x) > 200 else 0.0, signf(start.y) if absf(start.y) > 150 else 0.0).normalized()
		_player.global_position = Vector3(start.x, 40, start.y)
		_player.velocity = Vector3.ZERO
		var hit := _county.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_player.global_position, _player.global_position + Vector3.DOWN * 80, 1))
		_player.global_position = hit.position + Vector3.UP * 0.2
		_player.camera.yaw = atan2(-out.x, -out.y)
		_player.view_yaw = _player.camera.yaw
		_player.input_source.sprint = true
		_player.input_source.move = Vector2(0, 1)
		for i in 12:
			_player.input_source.jump = i % 2 == 0
			await seconds(0.25)
		check(absf(_player.global_position.x) < 233 and absf(_player.global_position.z) < 177.5 and _player.global_position.y > -8.0, "got out from %s to %s" % [start, _player.global_position])


## Whoever ends up down in the creek can walk back out of it.
func test_the_creek_can_be_walked_out_of() -> void:
	await _open()
	var ways := _county.get_world_3d().navigation_map
	var village := (_county.get_node("Story/Green") as Node3D).global_position
	var water := (_county.find_child("Creek", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var tried := 0
	for i in range(0, water.size() - 1, 24):
		var middle := (water[i] + water[i + 1]) * 0.5
		if absf(middle.x) > 225.0 or absf(middle.z) > 168.0:
			continue
		var bed := Vector3(middle.x, -2.6, middle.z)
		tried += 1
		var on := NavigationServer3D.map_get_closest_point(ways, bed)
		check(on.distance_to(bed) < 3.0, "nowhere to walk in the creek at %s" % bed.snapped(Vector3.ONE))
		var path := NavigationServer3D.map_get_path(ways, on, village, true)
		check(not path.is_empty() and path[-1].distance_to(village) < 1.5, "no way out of the creek from %s" % bed.snapped(Vector3.ONE))
	check(tried > 10, "only %d places tried" % tried)
	# and once on foot
	for side: float in [1.0, -1.0]:
		_player.global_position = Vector3(-110, -2.6, 64)
		_player.velocity = Vector3.ZERO
		_player.camera.yaw = PI if side > 0 else 0.0
		_player.view_yaw = _player.camera.yaw
		_player.input_source.move = Vector2(0, 1)
		await seconds(7.0)
		_player.input_source.move = Vector2.ZERO
		check(_player.global_position.y > -0.9, "could not climb the bank, y is %.2f" % _player.global_position.y)
