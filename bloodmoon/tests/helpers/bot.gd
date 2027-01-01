extends RefCounted
## Plays the game the way a person does: looks round, walks, and presses the same buttons.
## It only knows where things are. It never moves the hunter or changes the story itself.
##
## Once something goes wrong it says so in the test and does nothing more.

const BakePaths := preload("res://tools/bake_paths.gd")

var test: TestCase
var lost := false
var deaths := 0
## How many of the blows it sees coming it gets out of the way of.
var care := 0.6
## How to get up again after falling somewhere in a fight where the enemy will not follow.
var climb_back := Callable()
## With BOT_SAYS=1 it says what it is doing.
var talks := OS.has_environment("BOT_SAYS")

var _began := 0.0
var _climbing := false
var _ways: RID
var _region: RID


func _init(for_test: TestCase) -> void:
	test = for_test


func note(words: String) -> void:
	if talks:
		var p := player()
		print("  %5.0f s  %s %s  %s" % [Engine.get_physics_frames() / 60.0 - _began, map().name if map() else &"?", p.global_position.snapped(Vector3.ONE * 0.1) if p else Vector3.ZERO, words])


func fail(words: String) -> bool:
	if not lost:
		var p := player()
		lost = true
		let_go()
		test.failures.append("%s (in %s at %s, %s, %s)" % [words, map().name if map() else &"no map", p.global_position.snapped(Vector3.ONE * 0.1) if p else Vector3.ZERO, p.state_name() if p else &"", hud().line_text() if hud() else ""])
		note("LOST: " + words)
	return false


func tree() -> SceneTree:
	return test.get_tree()


func map() -> Node:
	return tree().current_scene


func player() -> Player:
	return map().get_node_or_null("Player") as Player if map() else null


func hud() -> Hud:
	return map().get_node_or_null("Hud") as Hud if map() else null


func thing(path: String) -> Node:
	var found := map().get_node_or_null(path)
	if found == null:
		fail("nothing called %s" % path)
	return found


func wait(seconds: float) -> void:
	await test.seconds(seconds)


func let_go() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"aim"]:
		Input.action_release(action)


func press(action: StringName) -> void:
	await test.press(action)


# ------------------------------------------------------------ menus and maps

func open_menu() -> void:
	tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await wait(0.4)


## Picks a button of the main menu, by its name in the scene, with the keys.
func choose_in_menu(button: String) -> void:
	for i in 12:
		var on := tree().root.gui_get_focus_owner() as Button
		if on and on.name == button:
			await press(&"ui_accept")
			await arrive("")
			return
		await press(&"ui_down")
	fail("no button called %s in the menu" % button)


## Waits until the hunter stands in a map, in control or listening.
func arrive(from: String) -> bool:
	var give_up := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < give_up:
		await tree().physics_frame
		if map() and map().name != from and player() and player().is_node_ready() and Engine.get_physics_frames() % 4 == 0:
			await wait(1.0)
			await _find_ways()
			note("arrived")
			return true
	return fail("nowhere after leaving %s" % from)


## Works out where a person could walk, as they would see at a glance. Doors count as ways
## through. The county is too large for that, and its own paths will do.
func _find_ways() -> void:
	if _ways.is_valid():
		NavigationServer3D.free_rid(_region)
		NavigationServer3D.free_rid(_ways)
	var mesh := map().get_node("Paths").navigation_mesh as NavigationMesh if map().name == &"County" else null
	if mesh == null:
		var shut: Array[StaticBody3D] = []
		for door: Door in map().find_children("*", "Door", true, false):
			for body: StaticBody3D in door.find_children("Leaf", "StaticBody3D", true, false):
				if body.collision_layer & 1:
					body.collision_layer &= ~1
					shut.append(body)
		mesh = BakePaths.ways_through(map(), 0.25)
		for body in shut:
			body.collision_layer |= 1
	_ways = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_ways, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_ways, mesh.cell_height)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(_ways, 0.2)
	NavigationServer3D.map_set_use_async_iterations(_ways, false)
	NavigationServer3D.map_set_active(_ways, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(_region, false)
	NavigationServer3D.region_set_map(_region, _ways)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	await test.frames(4)


## Through a way out and into another map.
func leave_by(path: String, to: String) -> void:
	if lost:
		return
	var from := String(map().name)
	if not await use(path):
		return
	await arrive(from)
	if not lost and map().name != to:
		fail("arrived in %s, not %s" % [map().name, to])


# ------------------------------------------------------------------ walking

func _path(to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_ways, player().global_position, to, true)


func look_along(direction: Vector3, delta := 1.0) -> void:
	var camera := player().camera
	var turn := angle_difference(camera.yaw, atan2(-direction.x, -direction.z))
	camera.apply_look(Vector2(-clampf(turn, -7.0 * delta, 7.0 * delta), 0))


## Runs there. True on arrival.
func go_to(to: Vector3, within := 0.5, limit := 150.0) -> bool:
	if lost:
		return false
	var spent := 0.0
	var best := INF
	var since_better := 0.0
	var path := PackedVector3Array()
	var look_again := 0.0
	var here := map()
	while spent < limit:
		await tree().physics_frame
		spent += 1.0 / 60.0
		if map() != here or player() == null:
			let_go()
			return false
		var p := player()
		if p.health.is_spent():
			let_go()
			await _get_up()
			if lost:
				return false
			here = map()
			best = INF
			continue
		if p.is_hunted() and not hud().is_open() and not _climbing:
			let_go()
			await fight()
			look_again = 0.0
			best = INF
			since_better = 0.0
			continue
		if not p.is_free():
			continue
		look_again -= 1.0 / 60.0
		if look_again <= 0.0:
			path = _path(to)
			look_again = 0.6
		var end := path[-1] if path else to
		var flat := Vector2(p.global_position.x - end.x, p.global_position.z - end.z).length()
		if flat < within and absf(p.global_position.y - end.y) < 1.2:
			let_go()
			return true
		var next := end
		for point in path:
			if Vector2(p.global_position.x - point.x, p.global_position.z - point.z).length() > 0.45:
				next = point
				break
		while path.size() > 1 and Vector2(p.global_position.x - path[0].x, p.global_position.z - path[0].z).length() < 0.6:
			path.remove_at(0)
		if path:
			next = path[0]
		var left := _length(p.global_position, path)
		if left < best - 0.25:
			best = left
			since_better = 0.0
		since_better += 1.0 / 60.0
		if since_better > 0.5 and fmod(since_better, 1.0) < 1.0 / 60.0:
			Input.action_release(&"sprint")
			var ahead := p.interactor.current
			if ahead and ahead.owner is Door and not (ahead.owner as Door).is_open():
				note("opens the door in the way")
				press(&"interact")
			elif since_better > 2.0:
				press(&"jump")
		if since_better > 9.0:
			return fail("stuck on the way to %s, %.1f m to go" % [to.snapped(Vector3.ONE * 0.1), left])
		var way := next - p.global_position
		way.y = 0.0
		look_along(way, 1.0 / 60.0)
		Input.action_press(&"move_forward")
		if left > 3.0:
			Input.action_press(&"sprint")
		else:
			Input.action_release(&"sprint")
	return fail("not at %s after %.0f s" % [to.snapped(Vector3.ONE * 0.1), limit])


func _length(from: Vector3, path: PackedVector3Array) -> float:
	var total := 0.0
	for point in path:
		total += from.distance_to(point)
		from = point
	return total


## Goes up to something and presses the button for it.
func use(path: String) -> bool:
	if lost:
		return false
	var node := thing(path)
	if lost:
		return false
	var act := (node as Interactable) if node is Interactable else node.get_node("Interactable") as Interactable
	note("%s: %s" % [node.name, act.prompt])
	var ways := _ways
	var stands: Array[Vector3] = []
	for ring: float in [0.8, 1.15]:
		for i in 8:
			var at := act.global_position + Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8)) * minf(ring, act.reach - 0.2)
			var on := NavigationServer3D.map_get_closest_point(ways, Vector3(at.x, act.global_position.y - 1.0, at.z))
			if Vector2(on.x - at.x, on.z - at.z).length() < 0.35 and act.global_position.y - on.y < 2.2 and act.global_position.y - on.y > -0.6:
				stands.append(on)
	if stands.is_empty():
		stands.append(NavigationServer3D.map_get_closest_point(ways, act.global_position))
	var here := player().global_position
	stands.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(here) < b.distance_to(here))
	var human := false
	for stand in stands.slice(0, 9):
		if not await go_to(stand, 0.3):
			return false
		if player() == null or not is_instance_valid(act):
			return fail("%s went away" % path)
		if act.refusal(player().form) and not human:
			human = true
			if not await be(0):
				return false
		for i in 40:
			var to := act.global_position - player().global_position
			to.y = 0.0
			look_along(to, 1.0 / 60.0)
			var turned := absf(angle_difference(player().facing, atan2(to.x, to.z)))
			if turned > 0.7:
				Input.action_press(&"move_forward", 0.35)
			else:
				Input.action_release(&"move_forward")
			await tree().physics_frame
			if player().interactor.current == act and player().is_free():
				let_go()
				if not hud().prompt_text().contains(act.prompt):
					return fail("the prompt for %s reads '%s'" % [path, hud().prompt_text()])
				await press(&"interact")
				return true
		let_go()
	return fail("could not use %s, looking at %s" % [path, player().interactor.current])


# ------------------------------------------------------------------- words

## Reads whatever is said and gives these answers in turn. Every one must be offered.
## Runs out of answers: takes the last thing offered, which is how one leaves.
func talk(answers: Array[String] = []) -> void:
	if lost:
		return
	await test.frames(4)
	if not hud().is_open():
		await wait(0.4)
	if not hud().is_open():
		fail("nobody said anything")
		return
	var left := answers.duplicate()
	var here := map()
	for i in 900:
		if map() != here or hud() == null:
			return
		if not hud().is_open():
			await test.frames(8)
			if map() != here or hud() == null or not hud().is_open():
				break
		if hud().choices().visible:
			var offered := hud().choices().words()
			var pick := offered.size() - 1
			if left:
				pick = offered.find_custom(func(each: String) -> bool: return each.begins_with(left[0]))
				if pick < 0:
					fail("'%s' is not among %s" % [left[0], offered])
					return
				left.pop_front()
			note("says: " + offered[pick])
			while hud().choices().visible and hud().choices().picked != pick:
				await press(&"move_back")
		else:
			note(hud().line_text().left(70) if hud().line_text() else "(reads)")
		await press(&"interact")
	if left:
		fail("never got to say %s" % left)
		return
	for i in 120:
		if player() == null or player().is_free() or player().state_name() == &"change":
			break
		await tree().physics_frame


func talk_to(path: String, answers: Array[String] = []) -> void:
	if await use(path):
		await talk(answers)


## Opens the journal and decides what a case is, with the keys.
func decide(case: StringName, creature: String) -> void:
	if lost:
		return
	note("journal: %s is a %s" % [case, creature])
	await press(&"journal")
	var journal := hud().journal
	if not journal.visible:
		fail("the journal did not open")
		return
	while journal.page != 0:
		await _key(KEY_E)
	await _pick_in(journal, CaseFile.named(case).title)
	await press(&"ui_accept")
	await press(&"ui_accept")
	await _pick_in(journal, creature)
	await press(&"ui_accept")
	await press(&"ui_accept")
	await press(&"journal")
	if Chronicle.stage_of(case) != CaseFile.HUNT:
		fail("%s should have been named, it is %s" % [case, Chronicle.stage_of(case)])


## Learns a skill or makes a thing: the first button of an entry on a page.
func in_journal(page: String, entry: String) -> void:
	if lost:
		return
	note("journal: %s" % entry)
	await press(&"journal")
	var journal := hud().journal
	while Journal.PAGES[journal.page] != page:
		await _key(KEY_E)
	await _pick_in(journal, entry)
	await press(&"ui_accept")
	await press(&"ui_accept")
	await press(&"journal")


func _pick_in(journal: Journal, title: String) -> void:
	for i in 80:
		if journal.entries().size() > journal._at and journal.entries()[journal._at].title.begins_with(title):
			return
		await press(&"ui_down")
	fail("nothing called %s in the journal" % title)
	await press(&"journal")


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await test.frames(2)


# ---------------------------------------------------------------- the beast

## Becomes the human, the hybrid or the wolf.
func be(which: int) -> bool:
	if lost:
		return false
	for i in 40:
		var p := player()
		if p.form == p.forms[which]:
			return true
		if p.is_free():
			await press(PlayerInput.FORM_ACTIONS[which])
		await wait(0.5)
	return fail("could not become %s: '%s', Instinct %.0f" % [player().forms[which].display_name, hud().note_text(), player().instinct.amount])


## Gets its breath back before going on: first aid, or a while as something that heals.
func recover(enough := 0.75) -> void:
	for i in 40:
		if lost or player() == null or player().health.is_spent() or player().health.share() >= enough or player().is_hunted():
			return
		if player().is_human() and Chronicle.count(&"bandage") > 0:
			if await hold(&"bandage"):
				await press(&"use_tool")
				await wait(0.5)
		elif player().is_human() and player().instinct.amount > 45.0:
			await be(1)
		else:
			await wait(1.0)


func _foe() -> Enemy:
	var best: Enemy = null
	var nearest := 45.0
	for enemy: Enemy in tree().get_nodes_in_group(Enemy.GROUP):
		var away := enemy.global_position.distance_to(player().global_position)
		if not enemy.is_down() and (enemy.is_hunting() or away < 6.0) and away < nearest:
			nearest = away
			best = enemy
	return best


## Until nobody wants to fight any more, or `done` holds.
func fight(limit := 180.0, done := Callable()) -> bool:
	if lost:
		return false
	var here := map()
	var quiet := 0.0
	var spent := 0.0
	var next_blow := 0.0
	var dodge_in := INF
	var swing := INF
	var began := player().health.amount
	note("fights %s" % (_foe().creature.display_name if _foe() else "nobody yet"))
	while spent < limit:
		await tree().physics_frame
		var step := 1.0 / 60.0
		spent += step
		next_blow -= step
		if map() != here or player() == null:
			let_go()
			return true
		var p := player()
		if done.is_valid() and done.call():
			let_go()
			note("won, health %.1f to %.1f" % [began, p.health.amount])
			return true
		if p.health.is_spent():
			let_go()
			await _get_up()
			return false
		var foe := _foe()
		if foe == null:
			let_go()
			quiet += step
			if quiet > 1.5 and not done.is_valid():
				note("over, health %.1f to %.1f in %.0f s" % [began, p.health.amount, spent])
				return true
			if quiet > 30.0:
				note("nobody is here to fight")
				return false
			continue
		quiet = 0.0
		if hud().is_open():
			await press(&"interact")
			continue
		if climb_back.is_valid() and p.is_on_floor() and foe.global_position.y - p.global_position.y > 2.5:
			note("fell, and climbs back")
			let_go()
			_climbing = true
			await climb_back.call()
			_climbing = false
			if lost:
				return false
			continue
		var gap := foe.gap_to(p)
		# Every swing is seen coming, or not. A leap is dodged as it leaves the ground.
		if foe.is_striking() and foe._time < swing:
			dodge_in = randf_range(0.12, 0.3) + (0.3 if foe._attack.leaps() else 0.0) if randf() < care else INF
		swing = foe._time if foe.is_striking() else INF
		dodge_in -= step
		if dodge_in <= 0.0 and foe.is_striking():
			dodge_in = INF
			let_go()
			var side: StringName = [&"move_left", &"move_right", &"move_back"].pick_random()
			Input.action_press(side)
			await press(&"dodge")
			Input.action_release(side)
			continue
		if p.state_name() == &"attack" and next_blow <= 0.0 and gap < 1.2:
			next_blow = 0.28
			await press(&"attack")
			continue
		if not p.is_free():
			Input.action_release(&"move_forward")
			continue
		if foe.creature.fades and Chronicle.count(&"salt") > 0:  # fists go straight through her
			if not p.is_human():
				await press(&"form_human")
				continue
			if gap < 2.5 and await hold(&"salt"):
				await press(&"use_tool")
				await wait(0.8)
				continue
		elif (p.is_human() or gap > 3.0) and p.form != p.forms[1] and p.instinct.amount > 45.0 and not p.affliction.is_suppressed():
			await press(&"form_hybrid")
			continue
		if p.is_human() and p.health.share() < 0.5 and Chronicle.count(&"bandage") > 0:
			for i in 10:
				if p.toolbelt.current() == &"bandage":
					break
				await press(&"next_tool")
			await press(&"use_tool")
			continue
		var to := foe.global_position - p.global_position
		to.y = 0.0
		look_along(to, step)
		if gap > 0.9:
			var path := _path(foe.global_position)
			while path.size() > 1 and Vector2(p.global_position.x - path[0].x, p.global_position.z - path[0].z).length() < 0.6:
				path.remove_at(0)
			if path and gap > 2.5:
				look_along((path[0] - p.global_position) * Vector3(1, 0, 1), step)
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
			if next_blow <= 0.0:
				next_blow = 0.28
				await press(&"attack")
	return fail("still fighting after %.0f s: %s" % [limit, _foe().creature.display_name if _foe() else "nobody"])


## Somebody lying there who would get up again.
func _fallen() -> Enemy:
	for enemy: Enemy in tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.would_be_finished_by(&"wood") and enemy.global_position.distance_to(player().global_position) < 25.0:
			return enemy
	return null


## Knocks it down and puts a stake in it before it gets up, as often as that takes.
func stake(done: Callable, tries := 8) -> void:
	for i in tries:
		if lost or done.call():
			return
		await fight(90.0, func() -> bool: return done.call() or _fallen() != null)
		var lying := _fallen()
		if lying == null:
			continue
		note("stakes %s" % lying.creature.display_name)
		await be(0)
		if await go_to(lying.global_position, 1.1, 6.0) and await hold(&"stake"):
			look_along(lying.global_position - player().global_position)
			await press(&"attack")
			await wait(2.5)


## Beaten. The map begins again.
func _get_up() -> void:
	deaths += 1
	note("beaten")
	if deaths > 6:
		fail("beaten too often")
		return
	var before := map()
	for i in 60 * 20:
		await tree().physics_frame
		if map() and map() != before and player() and player().is_node_ready():
			await wait(1.0)
			await _find_ways()
			return
	fail("did not get up again")


# ---------------------------------------------------------------- the car

## At the wheel along these places, then stops.
func drive(places: Array[Vector2], to_map := "") -> void:
	if lost:
		return
	var p := player()
	if p.state_name() != &"drive":
		fail("not at the wheel")
		return
	note("drives")
	var here := map()
	var slow := 0.0
	var next := 0
	var turning := 0.0
	var phase := 0.0
	var stood := 0.0
	var backing := false
	var spent_turning := 0.0
	var there := false
	var last := Vector2.INF
	var reversing := 0
	var stuck := 0
	for i in 60 * 260:
		await tree().physics_frame
		if map() != here:
			let_go()
			await arrive("" if to_map else String(here.name))
			return
		var car: Car = map().get_node("Car") if map().has_node("Car") else map().find_children("*", "Car", true, false)[0]
		var at := Vector2(car.global_position.x, car.global_position.z)
		while next < places.size() and at.distance_to(places[next]) < 6.5:
			next += 1
		if next >= places.size() and to_map == "":
			there = true
			break
		var to := places[mini(next, places.size() - 1)] - at
		var turn := angle_difference(car.heading(), atan2(to.x, to.y))
		if absf(turn) > 1.3 or turning > 0.0:  # facing the wrong way: forward and back until it isn't
			turning = maxf(turning - 1.0 / 60.0, 0.0)
			phase += 1.0 / 60.0
			stood = stood + 1.0 / 60.0 if absf(car.speed) < 0.5 else 0.0
			if phase > 2.6 or stood > 0.7:
				backing = not backing
				phase = 0.0
				stood = 0.0
			if absf(turn) > 1.3:
				turning = 0.4
			spent_turning += 1.0 / 60.0
			if spent_turning > 45.0:
				fail("could not turn the car round at %s" % at)
				return
			_steer(signf(-turn) * (-1.0 if backing else 1.0), (-1.0 if car.speed > -3.0 else 0.0) if backing else (1.0 if car.speed < 3.5 else 0.0))
			slow = 0.0
			continue
		var cautious := 3.0 if absf(turn) > 0.9 else 6.0 if absf(turn) > 0.35 else 14.0
		_steer(-turn * 2.5, 1.0 if car.speed < cautious else (-0.6 if car.speed > cautious + 3.0 else 0.0))
		if reversing > 0:
			reversing -= 1
			_steer(signf(turn) if absf(turn) > 0.1 else 1.0, -1.0)
			continue
		slow += 1.0 / 60.0
		if slow > 1.5:  # up against something: back off it
			slow = 0.0
			if at.distance_to(last) < 0.4:
				reversing = 110
				stuck += 1
				if stuck > 8:
					fail("the car is stuck at %s" % at)
					return
			last = at
	if not there:
		fail("still driving, %d of %d places passed" % [next, places.size()])
		return
	for i in 60 * 6:
		await tree().physics_frame
		var car: Car = map().find_children("*", "Car", true, false)[0]
		if absf(car.speed) < 0.4:
			break
		_steer(0.0, -1.0 if car.speed > 0.0 else 1.0)
	let_go()


func _steer(right: float, ahead: float) -> void:
	for pair: Array in [[&"move_right", right], [&"move_left", -right], [&"move_forward", ahead], [&"move_back", -ahead]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], clampf(pair[1], 0.0, 1.0))
		else:
			Input.action_release(pair[0])


func get_out() -> void:
	if lost:
		return
	await wait(0.3)
	for i in 5:
		await press(&"interact")
		await wait(0.5)
		if player().is_free():
			return
	fail("could not get out of the car: '%s'" % hud().note_text())


## Claws through something in the way.
func break_open(path: String) -> void:
	if lost:
		return
	var it := thing(path) as Node3D
	if it == null or not await be(1):
		return
	note("breaks %s" % it.name)
	var at := it.global_position
	for i in 12:
		if not is_instance_valid(it) or (it as Breakable).is_broken():
			await wait(0.3)
			await _find_ways()
			return
		if not await go_to(at, 0.9 + 0.1 * i, 60.0) and lost:
			return
		for k in 20:
			look_along((at - player().global_position) * Vector3(1, 0, 1), 0.05)
			await tree().physics_frame
		Input.action_press(&"move_forward", 0.4)
		await test.frames(6)
		let_go()
		await press(&"attack")
		await wait(0.8)
	fail("%s would not break" % path)


## Saves by leaving for the main menu, and carries on from there.
func leave_and_carry_on() -> void:
	if lost:
		return
	note("leaves the game and comes back")
	var where := player().global_position
	var before := Chronicle.to_dictionary()
	var name_ := map().name
	await press(&"pause")
	if not hud().is_paused():
		fail("did not pause")
		return
	for i in 8:
		var on := tree().root.gui_get_focus_owner() as Button
		if on and on.name == &"Menu":
			break
		await press(&"ui_down")
	await press(&"ui_accept")
	await wait(0.5)
	Chronicle.reset()
	await choose_in_menu("CarryOn")
	if lost:
		return
	if map().name != name_ or player().global_position.distance_to(where) > 1.0:
		fail("came back in %s at %s, not in %s at %s" % [map().name, player().global_position, name_, where])
	var after := Chronicle.to_dictionary()
	for key: String in ["flags", "clues", "cases", "named", "items", "skills", "points", "infection", "humanity", "standing"]:
		if after[key] != before[key]:
			fail("%s came back as %s, not %s" % [key, after[key], before[key]])


## Straight at a place, whatever lies between, pressing something once on the way.
func run_at(to: Vector3, press_at := INF, action := &"jump", sprinting := true, limit := 8.0) -> bool:
	if lost:
		return false
	var from := player().global_position
	var pressed := false
	for i in int(limit * 60):
		var p := player()
		var way := (to - p.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.35:
			let_go()
			return true
		look_along(way, 1.0 / 60.0)
		if absf(angle_difference(p.camera.yaw, atan2(-way.x, -way.z))) < 0.25:
			Input.action_press(&"move_forward")
			if sprinting:
				Input.action_press(&"sprint")
		if not pressed and p.global_position.distance_to(from) > press_at:
			pressed = true
			press(action)
		await tree().physics_frame
	let_go()
	return false


# ------------------------------------------------------------ further helpers

## Carries on from a save made up of these Effects, as if the story so far had been played.
func carry_on_with(effects: String, map_path: String, at: Vector3, turned := 0.0, minutes := 20.5 * 60.0) -> void:
	Chronicle.reset()
	Chronicle.minutes = minutes
	Effects.apply(effects)
	Chronicle.map = map_path
	Chronicle.position = at
	Chronicle.turned = deg_to_rad(turned)
	SaveFile.write()
	Chronicle.reset()
	await open_menu()
	await choose_in_menu("CarryOn")


## Gets behind the wheel.
func get_in(path: String) -> void:
	await use(path)
	await wait(1.2)
	if not lost and player().state_name() != &"drive":
		fail("could not get into the car: '%s'" % hud().note_text())


## Picks something from what is carried, by pressing the same button until it comes up.
func hold(tool: StringName) -> bool:
	for i in 12:
		if player().toolbelt.current() == tool:
			return true
		await press(&"next_tool")
	return fail("has no %s to hold" % tool)


## Walks up to somebody and takes a picture of their face.
func photograph(path: String) -> void:
	if lost or not await be(0) or not await hold(&"camera"):
		return
	var subject := thing(path + "/Portrait") as Photograph
	if lost:
		return
	note("takes a picture of " + path)
	var caught: Array[Photograph] = []
	var on_taken := func(what: Photograph) -> void: caught.append(what)
	player().picture_taken.connect(on_taken)
	for tries in 4:
		var around := Vector3(3.4, 0, 0).rotated(Vector3.UP, atan2(player().global_position.x - subject.global_position.x, player().global_position.z - subject.global_position.z) - PI / 2.0 + tries * 0.8)
		var spot := NavigationServer3D.map_get_closest_point(_ways, subject.global_position + around + Vector3.DOWN * 1.5)
		if not await go_to(spot, 0.5):
			return
		Input.action_press(&"aim")
		for i in 50:
			var to := subject.global_position - player().camera.camera.global_position
			look_along(to * Vector3(1, 0, 1), 1.0 / 60.0)
			player().camera.pitch = lerpf(player().camera.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 0.2)
			await tree().physics_frame
		await press(&"attack")
		await wait(0.4)
		Input.action_release(&"aim")
		await wait(0.4)
		if subject in caught:
			player().picture_taken.disconnect(on_taken)
			return
	fail("could not get a picture of " + path)


func done() -> void:
	if _ways.is_valid():
		NavigationServer3D.free_rid(_region)
		NavigationServer3D.free_rid(_ways)
	_ways = RID()
