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
	for how: String in ["ending_cured", "ending_both", "ending_pack"]:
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
