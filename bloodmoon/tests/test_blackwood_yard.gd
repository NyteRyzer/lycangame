extends TestCase
## The logging yard: only the wolf crosses the ravine, only the hybrid reaches the loft, only
## human hands pick up the phone, and there is no other way round or out.

const YARD := "res://scenes/locations/blackwood_yard.tscn"
const HUMAN := 0
const HYBRID := 1
const WOLF := 2
const SOUTH_LIP := 1.0
const NORTH_LIP := -10.3
const RAVINE_FLOOR := -5.6
const LOFT := 3.9
const MILL_FRONT := -20.0
## Nobody may leave this box. Position is its lowest corner.
const BOUNDS := AABB(Vector3(-24.6, -6, -35.2), Vector3(49.2, 16, 64.9))

var _yard: Node3D
var _player: Player
var _hud: Hud


func _open() -> void:
	_yard = (load(YARD) as PackedScene).instantiate()
	empty_of_enemies(_yard)
	add_child(_yard)
	_player = _yard.get_node("Player")
	_player.input_source = ScriptedInput.new()
	_hud = _yard.get_node("Hud")
	await seconds(0.4)
	_player.camera.yaw = 0.0


func _put(at: Vector3, form: int = -1) -> void:
	_player.input_source.move = Vector2.ZERO
	_player.input_source.sprint = false
	if form >= 0 and _player.form != _player.forms[form]:
		_player.apply_form(_player.forms[form])
	_player.instinct.amount = 100.0
	await _stand(at)


func _stand(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.facing = PI
	_player.change_state(&"ground")
	await seconds(0.15)


func _walk_to(x: float, z: float, sprint: bool = false, close: float = 0.25) -> bool:
	_player.input_source.sprint = sprint
	for i in 60 * 9:
		var to := Vector2(x - _player.global_position.x, z - _player.global_position.z)
		if to.length() < close:
			_player.input_source.move = Vector2.ZERO
			_player.input_source.sprint = false
			await seconds(0.3)
			return true
		_player.input_source.move = Vector2(to.x, -to.y).normalized()
		await frames(1)
	_player.input_source.move = Vector2.ZERO
	return false


func _change(form: int) -> void:
	_player.input_source.form = form
	await seconds(3.0)


## Runs north at the ravine and leaves the edge with a jump or an attack. True if it lands across.
func _leap_ravine(x: float, form: int, how: StringName, leave_at: float) -> bool:
	await _put(Vector3(x, 0.05, 10.5), form)
	_player.input_source.move = Vector2(0, 1)
	_player.input_source.sprint = true
	var left := false
	for i in 60 * 6:
		if not left and _player.global_position.z < leave_at:
			left = true
			_player.input_source.set(how, true)
		await frames(1)
		if _player.global_position.y < RAVINE_FLOOR + 0.6:
			return false
		if _player.is_on_floor() and _player.global_position.z < NORTH_LIP and _player.global_position.y > -0.1:
			_player.input_source.move = Vector2.ZERO
			return true
	return false


func test_starts_human_at_the_trailhead() -> void:
	await _open()
	check(_player.is_on_floor() and _player.is_human(), "should stand at the trailhead")
	near(_player.global_position.y, 0.0, 0.03, "height at the start")


func test_wolf_clears_the_ravine() -> void:
	await _open()
	for how: StringName in [&"jump", &"attack"]:
		for leave_at: float in [SOUTH_LIP + 0.2, SOUTH_LIP + 0.9]:
			check(await _leap_ravine(-1.0, WOLF, how, leave_at), "%s from %.1f m before the edge should reach" % [how, leave_at - SOUTH_LIP])


func test_nobody_else_does() -> void:
	await _open()
	for form: int in [HUMAN, HYBRID]:
		for how: StringName in [&"jump", &"attack", &"dodge"]:
			for x: float in [-1.0, 12.0]:
				var grace := 0.0
				if how == &"jump":  # as late as a jump still counts
					grace = _player.forms[form].sprint_speed * 0.09 + _player.forms[form].radius
				check(not await _leap_ravine(x, form, how, SOUTH_LIP + 0.1 - grace), "form %d should not cross with %s" % [form, how])


func test_ravine_floor_leads_back_up_the_south_side_only() -> void:
	await _open()
	for form in 3:
		await _put(Vector3(-15, RAVINE_FLOOR + 0.05, -4), form)
		check(await _walk_to(7.8, -1.0, true), "should run along the creek")
		check(await _walk_to(8.2, 2.9), "should round into the cutting")
		check(await _walk_to(23.4, 2.9), "should walk up the ramp")
		near(_player.global_position.y, 0.0, 0.05, "should be back in the yard")
		check(await _walk_to(18.0, 6.5), "should walk away from the ramp")
		for x: float in [-20.0, -4.0, 9.0, 20.0]:
			await _put(Vector3(x, RAVINE_FLOOR + 0.05, -8.9), form)
			for i in 8:
				_player.input_source.move = Vector2(0, 1)
				_player.input_source.jump = true
				await seconds(0.3)
			check(_player.global_position.y < -0.5, "form %d climbed the north face at x %.0f" % [form, x])


func test_only_the_hybrid_reaches_the_loft() -> void:
	await _open()
	for form in 3:
		var reached := false
		for start: float in [0.8, 2.0, 5.0]:
			for x: float in [0.0, 1.6]:
				await _put(Vector3(x, 0.05, MILL_FRONT + start), form)
				_player.input_source.move = Vector2(0, 1)
				_player.input_source.sprint = start > 3.0
				for i in 10:
					_player.input_source.jump = true
					await seconds(0.25)
				reached = reached or _player.global_position.y > LOFT - 0.1
				if reached:
					break
			if reached:
				break
		check(reached == (form == HYBRID), "%s %s the loft" % [_player.form.display_name, "reached" if reached else "did not reach"])


func test_whole_route() -> void:
	await _open()
	check(await _walk_to(-1.0, 12.0, true), "should cross the yard")
	await _change(WOLF)
	_player.input_source.sense = true
	await frames(3)
	check((_yard.get_node("JoannasTrail") as ScentTrail).is_showing(), "should smell the trail")
	_player.input_source.move = Vector2(0, 1)
	_player.input_source.sprint = true
	while _player.global_position.z > SOUTH_LIP + 0.5:
		await frames(1)
	_player.input_source.attack = true
	await seconds(1.2)
	_player.input_source.move = Vector2.ZERO
	check(_player.global_position.z < NORTH_LIP and _player.global_position.y > -0.1, "should be across, at %s" % _player.global_position)
	check(await _walk_to(0.0, -18.4), "should reach the mill")
	await _change(HYBRID)
	check(_player.form == _player.forms[HYBRID], "should have the Instinct left to change again")
	_player.input_source.sense = true
	await seconds(0.3)
	var phone := _yard.get_node("Interactables/FlipPhone") as Payphone
	check(phone.get_node("Noise") in (_player.sense() as Hearing).heard(), "should hear the phone in the office")
	_player.input_source.move = Vector2(0, 1)
	_player.input_source.jump = true
	await seconds(1.8)
	_player.input_source.move = Vector2.ZERO
	near(_player.global_position.y, LOFT, 0.05, "should be in the loft")
	check(await _walk_to(4.0, -24.9), "should walk to the boards")
	_player.facing = PI
	var boards := _yard.get_node("Mill/OfficeBoards") as Breakable
	for i in 3:
		_player.input_source.attack = true
		await seconds(0.8)
	check(boards.is_broken(), "should tear the boards down")
	check(await _walk_to(4.6, -28.6), "should walk into the office")
	check(await _walk_to(6.1, -29.4, false, 0.4), "should reach the desk")
	_player.facing = PI
	await seconds(0.3)
	check(_hud.prompt_text() == "Pick up phone: needs human hands", "prompt is '%s'" % _hud.prompt_text())
	await _change(HUMAN)
	check(await _walk_to(6.1, -29.5, false, 0.3), "should step up to the desk")
	_player.facing = PI
	await seconds(0.3)
	check(_hud.prompt_text() == "[E] Pick up phone", "prompt is '%s'" % _hud.prompt_text())
	_player.input_source.interact = true
	await seconds(0.5)
	check(_hud.is_open(), "the memo should play")
	check(phone.get_node_or_null("Noise") == null, "the buzzing should stop")


func test_way_back_from_the_loft() -> void:
	await _open()
	await _put(Vector3(0, LOFT + 0.05, -22), HUMAN)
	check(await _walk_to(0, -17.5), "should drop out of the loft")
	near(_player.global_position.y, 0.0, 0.05, "should land in front of the mill")
	check(await _walk_to(-1.0, -9.0), "should drop into the ravine")
	await seconds(0.6)
	near(_player.global_position.y, RAVINE_FLOOR, 0.1, "should be on the ravine floor")


func _roam(form: int) -> void:
	await _open()
	var starts: Array[Vector3] = [
		Vector3(0, 0.05, 27), Vector3(-22, 0.05, 27), Vector3(22, 0.05, 27), Vector3(-22, 0.05, 12), Vector3(22, 0.05, 12), Vector3(-22, 0.05, 2.5),
		Vector3(23.5, 0.05, 6), Vector3(-22, RAVINE_FLOOR + 0.1, -4), Vector3(22, RAVINE_FLOOR + 0.1, -4), Vector3(-22, 0.05, -13), Vector3(22, 0.05, -13),
		Vector3(-13, 0.05, -33.5), Vector3(13, 0.05, -33.5), Vector3(-6, LOFT + 0.05, -29), Vector3(7, LOFT + 0.05, -28.5), Vector3(-15.5, 2.3, 14.5), Vector3(13.5, 2.0, 19.5),
	]
	for start in starts:
		for turn in 8:
			await _put(start, form)
			var angle := turn * TAU / 8.0
			_player.input_source.sprint = true
			_player.input_source.move = Vector2(sin(angle), cos(angle))
			for i in 7:
				_player.input_source.jump = i % 2 == 0
				_player.input_source.attack = i % 3 == 2
				await seconds(0.22)
				if not BOUNDS.has_point(_player.global_position):
					check(false, "%s left the yard from %s heading %d, now at %s" % [_player.form.display_name, start, turn * 45, _player.global_position])
					break
	check(true, "")


func test_no_way_out_as_a_human() -> void:
	await _roam(HUMAN)


func test_no_way_out_as_a_hybrid() -> void:
	await _roam(HYBRID)


func test_no_way_out_as_a_wolf() -> void:
	await _roam(WOLF)
