extends TestCase
## Saving during play, Continue in the menu, New game, sleeping, and the last screens.

const MENU := "res://scenes/ui/main_menu.tscn"
const ASHFORD := "res://scenes/locations/ashford_block.tscn"


func _wait_for(scene: String) -> void:
	for i in 600:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.scene_file_path == scene:
			break
	await frames(10)


func _leave() -> void:
	get_tree().current_scene.free()
	SaveFile.remove()


func test_new_game_saves_and_continue_comes_back_to_it() -> void:
	SaveFile.remove()
	Chronicle.set_flag(&"left_over")
	get_tree().change_scene_to_file(MENU)
	await _wait_for(MENU)
	var menu := get_tree().current_scene as MainMenu
	check(not (menu.get_node("%CarryOn") as Button).visible, "nothing to continue yet")
	(menu.get_node("%Play") as Button).pressed.emit()
	await _wait_for(ASHFORD)
	check(not Chronicle.has_flag(&"left_over"), "a new game should start clean")
	check(SaveFile.exists(), "should have saved on arriving")
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player.state_name() == &"busy":
		Hud.of(player).interrupt()
	await seconds(0.3)
	player.global_position += Vector3(0.6, 0, -0.8)
	await seconds(0.3)
	var spot := player.global_position
	Chronicle.set_flag(&"met_dale")
	check(Travel.keep(player), "should save when nothing is after the hunter")
	Chronicle.reset()
	get_tree().change_scene_to_file(MENU)
	await _wait_for(MENU)
	menu = get_tree().current_scene as MainMenu
	var button := menu.get_node("%CarryOn") as Button
	check(button.visible and button.has_focus(), "Continue should be first")
	button.pressed.emit()
	await _wait_for(ASHFORD)
	player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	check(Chronicle.has_flag(&"met_dale"), "should remember")
	check(player.global_position.distance_to(spot) < 0.6, "should be back at %s, is at %s" % [spot, player.global_position])
	_leave()


func test_new_game_asks_before_losing_a_save() -> void:
	SaveFile.write()
	get_tree().change_scene_to_file(MENU)
	await _wait_for(MENU)
	var play := get_tree().current_scene.get_node("%Play") as Button
	play.pressed.emit()
	await frames(20)
	check(get_tree().current_scene.scene_file_path == MENU and "lose" in play.text, "should ask first")
	play.pressed.emit()
	await _wait_for(ASHFORD)
	check(get_tree().current_scene.scene_file_path == ASHFORD, "and then do it")
	_leave()


func test_sleep_heals() -> void:
	Chronicle.reset()
	add_floor()
	add_hud()
	var player := await add_player()
	player.health.amount = 3.0
	Effects.apply("sleep:7.5")
	await frames(2)
	check(player.health.amount == Health.FULL, "should wake up whole")
	near(Clock.hours(), 7.5, 0.05, "should be half past seven")


func test_every_ending_has_its_pages() -> void:
	for how: String in ["ending_cured", "ending_both", "ending_pack", "ending_paid", "ending_lead"]:
		for joanna: String in ["joanna_spared", "joanna_order", "joanna_killed"]:
			Chronicle.reset()
			Effects.apply(how + " " + joanna + " told_dale shifter_dead carl_home ada_burned")
			var pages := Ending.pages()
			check(pages.size() == 6, "%s with %s has %d pages" % [how, joanna, pages.size()])
			for page in pages:
				check(page.length() > 60 and not "{" in page, "a page reads: %s" % page.left(60))
	Chronicle.reset()


func test_the_ending_turns_its_pages_and_goes_to_the_menu() -> void:
	Chronicle.reset()
	Effects.apply("ending_cured joanna_spared")
	get_tree().change_scene_to_file(Hud.ENDING)
	await _wait_for(Hud.ENDING)
	for i in 60 * 40:
		if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != Hud.ENDING:
			break
		if i % 20 == 0:
			await press(&"interact")
		await frames(1)
	await _wait_for(MENU)
	check(get_tree().current_scene.scene_file_path == MENU, "should end at the menu")
	_leave()


## Somebody who hears something important and then quits should not have to hear it again.
func test_what_somebody_said_is_saved() -> void:
	Chronicle.reset()
	get_tree().change_scene_to_file("res://scenes/locations/store.tscn")
	await _wait_for("res://scenes/locations/store.tscn")
	await seconds(1.0)
	var map := get_tree().current_scene
	var player := map.get_node("Player") as Player
	var hud := map.get_node("Hud") as Hud
	check(not Chronicle.has_flag(&"met_mabel"), "should not have met yet")
	var talker := map.find_children("*", "Talker", true, false).filter(func(one: Talker) -> bool: return one.talk == "mabel")[0] as Talker
	talker.start(player)
	for i in 400:
		await frames(1)
		if hud.choices().visible:
			hud.choices().chosen.emit(hud.choices().words().size() - 1)
		elif hud.line_text() != "":
			hud._advance()
		if player.is_free() and i > 20:
			break
	check(Chronicle.has_flag(&"met_mabel"), "should have met")
	await seconds(0.3)
	Chronicle.reset()
	check(SaveFile.read(), "there should be a save")
	check(Chronicle.has_flag(&"met_mabel"), "should be remembered")
	_leave()


func _leave_for_the_menu_and_carry_on(map: String) -> Player:
	var hud := get_tree().current_scene.get_node("Hud") as Hud
	hud.set_paused(true)
	(hud.get_node("%Menu") as Button).pressed.emit()
	await _wait_for(MENU)
	Chronicle.reset()
	((get_tree().current_scene as MainMenu).get_node("%CarryOn") as Button).pressed.emit()
	await _wait_for(map)
	await seconds(0.5)
	return get_tree().get_first_node_in_group(Player.GROUP) as Player


func test_leaving_for_the_menu_saves_what_was_picked_up_and_where() -> void:
	var store := "res://scenes/locations/store.tscn"
	get_tree().change_scene_to_file(store)
	await _wait_for(store)
	await seconds(1.0)
	var player := get_tree().current_scene.get_node("Player") as Player
	player.global_position += Vector3(0.0, 0.0, -0.8)
	Chronicle.give(&"salt", 3)
	await seconds(0.3)
	var spot := player.global_position
	player = await _leave_for_the_menu_and_carry_on(store)
	check(Chronicle.count(&"salt") == 3, "should still have the salt")
	check(player.global_position.distance_to(spot) < 0.3, "should be back at %s, is at %s" % [spot, player.global_position])
	_leave()


func test_leaving_at_the_wheel_comes_back_at_the_wheel() -> void:
	var county := "res://scenes/locations/county.tscn"
	get_tree().change_scene_to_file(county)
	await _wait_for(county)
	await seconds(1.0)
	var player := get_tree().current_scene.get_node("Player") as Player
	Chronicle.give(&"car_keys")
	Chronicle.car_map = ASHFORD
	var car := get_tree().get_first_node_in_group(Car.GROUP) as Car
	car.put_at(player.global_position + Vector3.UP * 0.2, 1.2)
	player.change_state(&"drive", car)
	await seconds(0.5)
	var spot := car.global_position
	player = await _leave_for_the_menu_and_carry_on(county)
	check(player.state_name() == &"drive", "should be driving, is in %s" % player.state_name())
	car = get_tree().get_first_node_in_group(Car.GROUP) as Car
	check(car.visible and car.global_position.distance_to(spot) < 0.6, "the car should be at %s, is at %s" % [spot, car.global_position])
	near(angle_difference(car.heading(), 1.2), 0.0, 0.1, "should point the same way")
	_leave()


func test_the_controls_are_listed_once_a_sitting() -> void:
	get_tree().change_scene_to_file(MENU)
	await _wait_for(MENU)
	((get_tree().current_scene as MainMenu).get_node("%Play") as Button).pressed.emit()
	await _wait_for(ASHFORD)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	Hud.of(player).interrupt()
	await seconds(1.0)
	check((Hud.of(player).get_node("%Hints") as Label).modulate.a > 0.9, "should be there at the start")
	await seconds(17.0)
	check((Hud.of(player).get_node("%Hints") as Label).modulate.a < 0.1, "should have gone")
	Travel.go(player, "res://scenes/locations/store.tscn", &"")
	await _wait_for("res://scenes/locations/store.tscn")
	await seconds(1.0)
	player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	check((Hud.of(player).get_node("%Hints") as Label).modulate.a < 0.1, "should not come back at every door")
	_leave()
