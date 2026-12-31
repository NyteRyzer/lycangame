extends TestCase
## Plays through the real level: every place meant to be reached, and every edge.

const BLOCK := "res://scenes/locations/ashford_block.tscn"
## The hunter must never leave this box. Position is its lowest corner.
const BOUNDS := AABB(Vector3(-29, -1, -31), Vector3(58, 9, 41))

var _block: Node3D
var _player: Player
var _hud: Hud


func _open_block() -> void:
	_block = (load(BLOCK) as PackedScene).instantiate()
	add_child(_block)
	_player = _block.get_node("Player")
	_player.input_source = ScriptedInput.new()
	_hud = _block.get_node("Hud")
	await seconds(0.5)
	_player.camera.yaw = 0.0
	await frames(2)


func _put(at: Vector3) -> void:
	_player.input_source.move = Vector2.ZERO
	_player.input_source.sprint = false
	await _stand(at)


## Steers toward a spot on the ground. False if it is not reached in time.
func _walk_to(x: float, z: float, sprint: bool = false) -> bool:
	_player.input_source.sprint = sprint
	for i in 60 * 8:
		var to := Vector2(x - _player.global_position.x, z - _player.global_position.z)
		if to.length() < 0.15:
			_player.input_source.move = Vector2.ZERO
			await seconds(0.25)
			return true
		_player.input_source.move = Vector2(to.x, -to.y).normalized()
		await frames(1)
	_player.input_source.move = Vector2.ZERO
	return false


## Faces a direction and climbs whatever is there.
func _climb(direction: Vector3) -> void:
	_player.facing = atan2(direction.x, direction.z)
	_player.input_source.move = Vector2(direction.x, -direction.z)
	await frames(2)
	_player.input_source.jump = true
	await frames(3)
	_player.input_source.move = Vector2.ZERO
	await seconds(1.3)


func test_is_the_main_scene_and_starts_on_the_street() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == BLOCK, "should be the main scene")
	await _open_block()
	check(_player.is_on_floor(), "should be standing")
	near(_player.global_position.y, -0.15, 0.02, "should start on the road")
	check(_hud.visible, "should have a HUD")


func test_street_to_alley_to_storeroom() -> void:
	await _open_block()
	await _put(Vector3(-7.5, 0, 4.5))
	check(await _walk_to(-7.5, -4.5), "should cross the street")
	near(_player.global_position.y, 0.0, 0.02, "should be up on the far sidewalk")
	check(await _walk_to(-6.2, -17.0), "should walk down the alley to the storeroom door")
	_player.facing = PI * 0.5
	await seconds(0.2)
	check(_hud.prompt_text() == "[E] Open door", "prompt is '%s'" % _hud.prompt_text())
	_player.input_source.interact = true
	await seconds(1.0)
	check(await _walk_to(-2.0, -17.0), "should walk into the storeroom")
	check(await _walk_to(-6.2, -17.0), "should walk back out")


func test_alley_crates_make_a_way_up() -> void:
	await _open_block()
	await _put(Vector3(-9.2, 0, -11.95))
	await _climb(Vector3.FORWARD)
	near(_player.global_position.y, 0.95, 0.03, "should be on the lower crate")
	await _climb(Vector3.FORWARD)
	near(_player.global_position.y, 1.5, 0.03, "should be on the tall crate")


func test_loading_dock_leads_to_the_roof() -> void:
	await _open_block()
	await _put(Vector3(-7.0, 0, -22.4))
	check(await _walk_to(-7.0, -22.95), "should reach the dock")
	await _climb(Vector3.FORWARD)
	near(_player.global_position.y, 1.0, 0.03, "should be on the dock")
	check(await _walk_to(-8.25, -25.3), "should walk along the dock to the crate")
	await _climb(Vector3.LEFT)
	near(_player.global_position.y, 1.95, 0.03, "should be on the crate")
	await _climb(Vector3.FORWARD)
	near(_player.global_position.y, 3.0, 0.03, "should be on the roof")


func test_slides_under_the_scaffold() -> void:
	await _open_block()
	await _put(Vector3(-8.7, 0, -17.2))
	check(not await _reaches_by_walking(-8.7, -22.0), "should be too low to walk under")
	await _put(Vector3(-8.7, 0, -18.4))
	_player.facing = PI
	_player.input_source.move = Vector2(0, 1)
	_player.input_source.dodge = true
	await seconds(2.5)
	_player.input_source.move = Vector2.ZERO
	check(_player.global_position.z < -21.3, "should slide out the far side, at %s" % _player.global_position)


func _reaches_by_walking(x: float, z: float) -> bool:
	_player.input_source.move = Vector2(0, 1)
	await seconds(2.5)
	_player.input_source.move = Vector2.ZERO
	return Vector2(x - _player.global_position.x, z - _player.global_position.z).length() < 1.0


## Everything else drives the hunter directly. This one uses the keyboard.
func test_plays_with_real_keys() -> void:
	await _open_block()
	_player.input_source = _player.get_node("Input")
	await _stand(Vector3(-7.5, 0, -4.5))
	await _key(KEY_W, true)
	await seconds(1.0)
	var walked := -4.5 - _player.global_position.z
	check(walked > 1.5, "W should walk forward, moved %.2f m" % walked)
	await _key(KEY_SHIFT, true)
	await seconds(1.0)
	check(_player.velocity.length() > 5.0, "Shift should sprint, speed %.1f" % _player.velocity.length())
	await _key(KEY_SHIFT, false)
	await _key(KEY_W, false)
	await seconds(0.4)
	check(_player.velocity.length() < 0.1, "should stop on release")
	await _key(KEY_SPACE, true)
	await frames(6)
	check(not _player.is_on_floor(), "Space should jump")
	await _key(KEY_SPACE, false)
	await seconds(1.0)
	await _stand(Vector3(9.4, 0, -4.3))
	await _tap(KEY_E)
	check(_hud.is_open(), "E should read the notice")
	await _tap(KEY_ESCAPE)
	check(not _hud.is_open() and not get_tree().paused, "Esc should put it back")
	await seconds(0.3)
	await _tap(KEY_ESCAPE)
	check(get_tree().paused, "Esc again should pause")
	await _tap(KEY_ENTER)
	check(not get_tree().paused, "Enter should press Resume")


func _stand(at: Vector3) -> void:
	_player.velocity = Vector3.ZERO
	_player.global_position = at + Vector3.UP * 0.02
	await seconds(0.2)


func _tap(code: Key) -> void:
	await _key(code, true)
	await _key(code, false)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await frames(2)


func test_payphone_and_notice_can_be_used() -> void:
	await _open_block()
	for spot: Array in [["Interactables/Payphone", "[E] Use payphone"], ["Interactables/NoticeBoard", "[E] Read notice"]]:
		var thing := _block.get_node(spot[0]) as Node3D
		await _put(thing.global_position + thing.global_basis.z * 1.1)
		_player.facing = atan2(-thing.global_basis.z.x, -thing.global_basis.z.z)
		await seconds(0.2)
		check(_hud.prompt_text() == spot[1], "prompt is '%s'" % _hud.prompt_text())
		_player.input_source.interact = true
		await frames(3)
		check(_hud.is_open(), "%s should open" % spot[0])
		_hud.close()
		await seconds(0.3)
		check(_player.is_free(), "should have control back")


## Runs, jumps and grabs at every edge from many starting points.
func _roam(form: int) -> void:
	await _open_block()
	_player.apply_form(_player.forms[form])
	var starts: Array[Vector3] = [
		Vector3(-26, 0, 0), Vector3(26, 0, 0), Vector3(-26, 0.1, -4.5), Vector3(26, 0.1, -4.5), Vector3(-26, 0.1, 4.5),
		Vector3(26, 0.1, 4.5), Vector3(0, 0.1, -4.5), Vector3(10, 0.1, -4.5), Vector3(-6.5, 0.1, 4.5), Vector3(12.5, 0.1, 4.8),
		Vector3(5, 0.1, 5), Vector3(-7.5, 0.1, -10), Vector3(-7.5, 1.1, -24), Vector3(-7.5, 3.1, -28), Vector3(-9.2, 1.6, -14.4),
		Vector3(-2, 0.1, -17), Vector3(18, 0.1, -4.5), Vector3(-16, 0.1, 4.5),
	]
	for start in starts:
		for turn in 8:
			await _put(start)
			var angle := turn * TAU / 8.0
			_player.input_source.sprint = true
			_player.input_source.move = Vector2(sin(angle), cos(angle))
			_player.instinct.amount = 100.0
			for i in 9:
				_player.input_source.jump = i % 2 == 0
				_player.input_source.attack = form > 0 and i % 4 == 3
				await seconds(0.25)
				if not BOUNDS.has_point(_player.global_position):
					check(false, "left the block from %s heading %d, now at %s" % [start, turn * 45, _player.global_position])
					break
	check(true, "")


func test_nothing_leads_out_as_a_human() -> void:
	await _roam(0)


func test_nothing_leads_out_as_a_hybrid() -> void:
	await _roam(1)


func test_nothing_leads_out_as_a_wolf() -> void:
	await _roam(2)
