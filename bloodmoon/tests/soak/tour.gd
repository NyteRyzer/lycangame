extends SceneTree
## Goes through every map in one sitting the way a long evening of play does: opens it, changes
## into everything, hits out, meets whoever is there, drives. Says how fast each one was drawn.
## Not part of the test run. By hand, on a machine with a screen:
##   godot --path . -s res://tests/soak/tour.gd
## With SOAK_SHOTS=1 it prints small pictures too, for a machine whose files can't be fetched.

const MAPS: Array[String] = ["blackwood_yard", "county", "store", "farmhouse", "barn", "radio_booth", "church", "cave", "cabin", "station", "hotel_room", "flume_tunnels", "mill_row", "ice_house", "root_cellar", "bank", "ashford_block"]
const STORY := "heard_opening met_dale met_ruby hotel_open joanna_beaten joanna_down joanna_spared bridge_open case:hollow_creek=closed case:north_ridge=open item:car_keys item:revolver item:rounds+24 item:salt+4 item:wolfsbane+2 infection=3 heard_plan"

var _shots := OS.get_environment("SOAK_SHOTS") == "1" and DisplayServer.get_name() != "headless"


func _initialize() -> void:
	SaveFile.path = "user://tour_save.json"
	Graphics.file = "user://tour_settings.cfg"
	Graphics.low = OS.get_environment("SOAK_LOW") == "1"
	_go.call_deferred()


func _go() -> void:
	SaveFile.remove()
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(2.0)
	await _picture("menu")
	(current_scene.get_node("%Play") as Button).pressed.emit()
	await _arrive("ashford_block")
	Effects.apply(STORY)
	for map in MAPS:
		Travel.go(_player(), "res://scenes/locations/%s.tscn" % map, Travel.ITS_OWN)
		await _arrive(map)
		await _look_round(map)
	Chronicle.set_flag(&"ending_cured")
	change_scene_to_file("res://scenes/ui/ending.tscn")
	await _wait(3.0)
	await _picture("ending")
	SaveFile.remove()
	print("TOUR DONE after %.0f s, %d MB" % [Time.get_ticks_msec() / 1000.0, OS.get_static_memory_usage() / 1e6])
	quit()


func _look_round(map: String) -> void:
	var frames := Engine.get_frames_drawn()
	var from := Time.get_ticks_msec()
	await _picture(map)
	for form in [1, 2, 0]:
		Chronicle.control = 100.0
		_player().instinct.amount = Instinct.FULL
		_player().health.amount = Health.FULL
		_press(StringName("form_%s" % ["human", "hybrid", "wolf"][form]))
		await _wait(0.8)
		if map == "county":
			await _picture("changing_%d" % form)
		await _wait(2.4)
		if _player().forms.find(_player().form) != form:
			print("DID NOT CHANGE: form %d in %s, %s, control %d, beast loose %s" % [form, map, _player().state_name(), Chronicle.control, _player().affliction.is_lost])
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		_press(&"sense")
		await _wait(1.0)
		_press(&"attack")
		_press(&"jump")
		await _wait(0.6)
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
		await _meet_somebody()
	if map == "county":
		await _drive()
	print("SAW %s, %.1f frames a second, %d MB, %.0f s in" % [map, (Engine.get_frames_drawn() - frames) * 1000.0 / (Time.get_ticks_msec() - from), OS.get_static_memory_usage() / 1e6, Time.get_ticks_msec() / 1000.0])


## Stands the nearest enemy in front of the hunter for a few blows.
func _meet_somebody() -> void:
	for foe: Enemy in current_scene.find_children("*", "Enemy", true, false):
		if foe.is_visible_in_tree():
			foe.global_position = _player().global_position + Vector3(sin(_player().facing) * 2.0, 0.1, cos(_player().facing) * 2.0)
			for i in 5:
				_press(&"attack")
				await _wait(0.4)
			await _picture("fight")
			return


func _drive() -> void:
	var player := _player()
	var car := get_first_node_in_group(Car.GROUP) as Car
	car.put_at(Vector3(-30, 6, 118), 0.4)
	player.change_state(&"drive", car)
	Input.action_press(&"move_forward")
	for minutes: float in [12 * 60.0, 18.5 * 60.0, 23 * 60.0]:
		Chronicle.minutes = minutes
		await _wait(3.0)
		await _picture("driving_%d" % int(minutes / 60.0))
	Input.action_release(&"move_forward")
	car.let_out()
	await _wait(0.5)


func _arrive(map: String) -> void:
	var path := "res://scenes/locations/%s.tscn" % map
	while current_scene == null or current_scene.scene_file_path != path or _player() == null or root.find_children("*", "LoadingScreen", false, false).size() > 0:
		await process_frame
	await _wait(1.0)
	if _player().state_name() == &"busy":
		Hud.of(_player()).interrupt()
	_player().health.amount = Health.FULL
	_player().instinct.amount = Instinct.FULL


func _player() -> Player:
	return current_scene.get_node_or_null("Player") as Player if current_scene else null


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _picture(title: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	var text := Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.7))
	for i in range(0, text.length(), 3000):
		print("IMG %s %d %s" % [title, i / 3000, text.substr(i, 3000)])
