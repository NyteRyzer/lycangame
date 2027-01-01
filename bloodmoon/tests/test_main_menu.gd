extends TestCase
## The first thing the game shows, and the way back to it.

const MENU := "res://scenes/ui/main_menu.tscn"


func _open() -> MainMenu:
	get_tree().change_scene_to_file(MENU)
	await seconds(0.3)
	return get_tree().current_scene as MainMenu


func _finish() -> void:
	var scene := get_tree().current_scene
	get_tree().current_scene = null
	scene.queue_free()
	get_tree().paused = false
	Graphics.low = false
	await frames(2)


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func _wait_for(scene_name: String) -> bool:
	var give_up := Time.get_ticks_msec() + 30000  # files are read in real time, not the game's
	while Time.get_ticks_msec() < give_up:
		await frames(1)
		if get_tree().current_scene and get_tree().current_scene.name == scene_name:
			return true
	return false


func test_the_game_opens_on_the_menu() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == MENU, "should be the main scene")
	var menu := await _open()
	check(menu != null, "should open")
	check((menu.get_node("%Play") as Button).has_focus(), "Play should be picked, for keys and controllers")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "should have a mouse pointer")
	check(menu.find_children("*", "Node3D", true, false).is_empty(), "should have nothing heavy in it")
	await _finish()


func test_enter_starts_a_new_game() -> void:
	await _open()
	await _press(KEY_ENTER)
	check(await _wait_for("AshfordBlock"), "should reach Ashford")
	await seconds(1.0)
	var player := get_tree().current_scene.get_node("Player") as Player
	check(Hud.of(player).is_open(), "should begin with what the hunter thinks")
	for i in 30:
		if player.is_free():
			break
		await _press(KEY_E)
		await seconds(0.2)
	check(player.is_human() and player.is_free(), "should be human and in control")
	near(player.global_position.x, -21.0, 0.2, "should be at the usual start")
	await _finish()


func test_graphics_can_be_turned_down_before_playing() -> void:
	var menu := await _open()
	var button := menu.get_node("%Graphics") as Button
	check(button.text == "Graphics: high", "button says '%s'" % button.text)
	button.pressed.emit()
	check(button.text == "Graphics: low", "button says '%s'" % button.text)
	(menu.get_node("%Play") as Button).pressed.emit()
	check(await _wait_for("AshfordBlock"), "should reach Ashford")
	check(not get_viewport().find_world_3d().environment.volumetric_fog_enabled, "Ashford should start on low")
	await _finish()


func test_controls_page_opens_and_closes() -> void:
	var menu := await _open()
	(menu.get_node("%Controls") as Button).pressed.emit()
	await frames(2)
	var page := menu.get_node("%ControlsPage") as Control
	check(page.visible, "should open")
	check("Change form" in (menu.get_node("%ControlsText") as Label).text, "should list the controls")
	await _press(KEY_ESCAPE)
	check(not page.visible, "Esc should close it")
	check((menu.get_node("%Controls") as Button).has_focus(), "should go back to where it was")
	await _finish()


func test_back_to_the_menu_from_a_paused_game() -> void:
	await _open()
	await _press(KEY_ENTER)
	check(await _wait_for("AshfordBlock"), "should reach Ashford")
	await seconds(1.0)
	var player := get_tree().current_scene.get_node("Player") as Player
	player.apply_form(player.forms[2])
	var hud := get_tree().current_scene.get_node("Hud") as Hud
	hud.set_paused(true)
	(hud.get_node("%Menu") as Button).pressed.emit()
	check(await _wait_for("MainMenu"), "should reach the menu")
	check(not get_tree().paused, "should not be paused")
	await seconds(0.2)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "should have a mouse pointer")
	await _press(KEY_ENTER)
	check(await _wait_for("AshfordBlock"), "should start again")
	await seconds(0.5)
	check((get_tree().current_scene.get_node("Player") as Player).is_human(), "a new game starts human")
	await _finish()


func test_graphics_setting_is_remembered() -> void:
	Graphics.low = false
	Graphics.switch()
	Graphics.low = false
	Graphics.recall()
	check(Graphics.low, "low should come back the next time")
	DirAccess.remove_absolute(Graphics.file)
	Graphics.recall()
	check(not Graphics.low, "without a file it is high")


func test_everything_in_the_menus_fits_on_the_screen() -> void:
	var before := get_window().size
	get_window().size = Vector2i(1280, 720)
	SaveFile.write()
	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await frames(3)
	_fits(menu.get_node("Rows"))
	(menu.get_node("%Settings") as Button).pressed.emit()
	await frames(2)
	_fits(menu.get_node("SettingsPage/Rows"))
	check((menu.get_node("%Graphics") as Button).is_visible_in_tree(), "the settings should show")
	(menu.get_node("%SettingsBack") as Button).pressed.emit()
	await frames(2)
	check((menu.get_node("%Settings") as Button).has_focus(), "should come back to where it was")
	var version := (menu.get_node("%Version") as Control).get_global_rect()
	check((menu.get_node("%Quit") as Control).get_global_rect().end.y + 16.0 < version.position.y, "Quit should be clear of the version")
	menu.free()
	add_floor()
	var hud := add_hud()
	await add_player()
	hud.set_paused(true)
	await frames(3)
	_fits(hud.get_node("Root/Pause"))
	hud.set_paused(false)
	get_window().size = before


func _fits(within: Node) -> void:
	var screen := get_viewport().get_visible_rect()
	for part: Control in within.find_children("*", "Control", true, false):
		if part.is_visible_in_tree():
			check(screen.encloses(part.get_global_rect()), "%s is off the screen, %s" % [part.name, part.get_global_rect()])
