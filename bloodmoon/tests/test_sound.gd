extends TestCase
## Sound: that everything asked for exists, that what matters is heard at the right moment,
## and that it can be turned down.

const LOCATIONS := "res://scenes/locations/"


func after_each() -> void:
	Volume._apply(&"World", 1.0)
	Volume._apply(&"Music", 1.0)
	Radio.on = true


func _heard(name: StringName) -> int:
	return Sounds.played.get(name, 0)


func _until(condition: Callable, limit: float) -> bool:
	for i in ceili(limit * 60):
		if condition.call():
			return true
		await frames(1)
	return false


func _files(folder: String, ending: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(ending):
			out.append(folder + file)
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder + sub + "/", ending))
	return out


func test_every_sound_asked_for_exists() -> void:
	var asked := {}
	var call := RegEx.create_from_string("(?:Sounds|Score)\\.\\w+\\((.*)\\)")
	var word := RegEx.create_from_string("&\"([a-z_]+)\"")
	for file in _files("res://scripts/", ".gd"):
		for found in call.search_all(FileAccess.get_file_as_string(file)):
			for name in word.search_all(found.get_string(1)):
				asked[name.get_string(1)] = file
	var given := RegEx.create_from_string("(?m)^sound = &\"(\\w+)\"")
	for file in _files("res://scenes/", ".tscn"):
		for found in given.search_all(FileAccess.get_file_as_string(file)):
			asked[found.get_string(1)] = file
	for throat: StringName in EnemySounds.THROATS:
		for name: StringName in EnemySounds.THROATS[throat].values():
			asked[String(name)] = "EnemySounds"
	for list: Array in [Toolbelt.HEARD.values(), PlayerSounds.VOICES, Radio.SONGS, Radio.VOICES.values()]:
		for name: StringName in list:
			asked[String(name)] = "a list"
	for ground: String in ["stone", "wood", "earth", "gravel", "water"]:
		asked["step_" + ground] = "Steps"
	for other: String in ["beast", "far", "music", "ending_pack"]:  # words, but not sounds
		asked.erase(other)
	check(asked.size() > 60, "found only %d" % asked.size())
	for name: String in asked:
		check(not Sounds.takes(StringName(name)).is_empty(), "%s asks for '%s'" % [asked[name], name])


func test_every_map_has_a_soundscape_that_makes_sense() -> void:
	var known := {}
	for section in Sections.of(Soundscape.WORDS):
		known[section.name] = section
		for when: StringName in [&"always", &"night", &"day", &"rain"]:
			for each in section.field(when).split(",", false):
				var words := each.strip_edges().split(" ", false)
				check(words.size() == 2 and not Sounds.takes(StringName(words[0])).is_empty(), "%s: '%s'" % [section.name, each])
		for one: StringName in [&"music", &"far"]:
			if section.field(one):
				check(not Sounds.takes(StringName(section.field(one))).is_empty(), "%s: no '%s'" % [section.name, section.field(one)])
		check(not Sounds.takes(StringName("step_" + section.field(&"ground", "stone"))).is_empty(), "%s: ground" % section.name)
	for file in DirAccess.get_files_at(LOCATIONS):
		if file.ends_with(".tscn"):
			var top := (load(LOCATIONS + file) as PackedScene).get_state().get_node_name(0)
			check(top in known, "nothing says what %s sounds like" % top)


func test_all_of_them_are_ready_beforehand() -> void:
	Sounds._takes.clear()
	Sounds.get_ready()
	check(Sounds._takes.size() > 75, "only %d" % Sounds._takes.size())
	for name in Sounds._takes:
		check(not Sounds._takes[name].is_empty(), "nothing called %s" % name)
	check(Sounds._takes[&"step_wood"].size() == 5, "should have every take")


func test_never_the_same_take_twice() -> void:
	var last: AudioStream = null
	for i in 60:
		var now := Sounds.take(&"step_stone")
		check(now != last, "the same step twice in a row")
		last = now


func test_there_is_an_end_to_how_many_play() -> void:
	var here := Node3D.new()
	add_child(here)
	for i in 6:
		for name: StringName in [&"hit", &"claw", &"swing", &"growl", &"snarl", &"yelp", &"land", &"cloth", &"bone", &"tear", &"flesh", &"hurt"]:
			Sounds.at(here, name)
			Sounds._when.clear()
	await frames(3)
	var many := get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false).size()
	check(many > 10 and many <= Sounds.AT_ONCE, "%d at once" % many)


func test_feet_are_heard_and_know_the_ground() -> void:
	add_floor()
	var player := await add_player()
	await seconds(0.3)
	var before := _heard(&"step_stone")
	await seconds(1.0)
	check(_heard(&"step_stone") == before, "standing still should be silent")
	player.input_source.move = Vector2(0, 1)
	await seconds(2.0)
	var walked := _heard(&"step_stone") - before
	check(walked >= 3 and walked <= 9, "%d steps in two seconds" % walked)
	player.input_source.move = Vector2.ZERO
	player.input_source.jump = true
	var landed := _heard(&"land")
	check(await _until(func() -> bool: return _heard(&"land") > landed, 2.0), "should hear landing")


func test_the_county_is_earth_and_its_road_is_stone() -> void:
	var county := (load(LOCATIONS + "county.tscn") as PackedScene).instantiate()
	add_child(county)
	await seconds(0.3)
	var road := county.get_node("Roads/Road") as MeshInstance3D
	var kinds := {}
	for x in range(-120, 120, 3):
		var ground := Soundscape.ground_at(Vector3(x, 0, 30))
		kinds[ground] = kinds.get(ground, 0) + 1
	check(road != null and kinds.get("stone", 0) >= 1, "no road: %s" % kinds)
	check(kinds.get("earth", 0) > 40, "mostly earth: %s" % kinds)


func test_an_enemy_is_heard_before_it_hits() -> void:
	add_floor()
	var player := await add_player()
	var enemy := add_scene("res://scenes/enemies/werewolf.tscn", Vector3(0, 0.02, -5)) as Enemy
	await frames(5)
	var roars := _heard(&"roar")
	var snarls := _heard(&"snarl")
	check(await _until(func() -> bool: return enemy.is_hunting(), 5.0), "should notice")
	await frames(2)
	check(_heard(&"roar") > roars, "should roar as it comes")
	check(await _until(func() -> bool: return enemy.is_striking(), 6.0), "should strike")
	await frames(2)
	check(_heard(&"snarl") > snarls, "should snarl as it strikes")
	near(player.health.amount, Health.FULL, 0.01, "the snarl comes before the blow; health")


func test_music_follows_a_fight() -> void:
	Chronicle.reset()
	var yard := (load(LOCATIONS + "blackwood_yard.tscn") as PackedScene).instantiate()
	add_child(yard)
	await seconds(0.5)
	var player := yard.get_node("Player") as Player
	check(Score.now() != &"music_fight", "nobody is fighting")
	var enemy := (load("res://scenes/enemies/watchman.tscn") as PackedScene).instantiate() as Enemy
	yard.add_child(enemy)
	enemy.global_position = player.global_position + Vector3(0, 0.1, -6)
	enemy.hittable().struck.emit(Blow.new(0.1, Vector3.FORWARD, player, 0.0))
	check(await _until(func() -> bool: return Score.now() == &"music_fight", 8.0), "should be fighting, is %s, he is %s" % [Score.now(), enemy.mood])
	enemy.queue_free()
	check(await _until(func() -> bool: return Score.now() != &"music_fight", 8.0), "should stop once it is over")


func test_the_radio_says_what_is_true() -> void:
	Chronicle.reset()
	Radio.forget()
	var before := {}
	for i in 40:
		var talk := Radio.next_talk()
		check(Conditions.met(talk.field(&"when")), "%s isn't so" % talk.name)
		before[talk.name] = before.get(talk.name, 0) + 1
	check(&"joanna_home" not in before and &"ada_rests" not in before, "tells what hasn't happened")
	check(before.get(&"nine_fourteen", 0) <= 2, "Ada should only be heard twice")
	var most: int = before.values().max()
	check(most - before.values().filter(func(n: int) -> bool: return n > 2).min() <= 1, "should go round evenly: %s" % before)
	Chronicle.set_flag(&"joanna_spared")
	check(Radio.next_talk().name == &"joanna_home", "news should come first")
	for talk in Sections.of(Radio.WORDS):
		check(talk.field(&"voice") in Radio.VOICES, "%s has no voice" % talk.name)
		check(talk.text != "", "%s says nothing" % talk.name)


func test_the_radio_plays_talks_and_can_be_turned_off() -> void:
	Chronicle.reset()
	Radio.forget()
	add_box(Vector3(400, 1, 400), Vector3(0, -1, 0))
	var hud := add_hud()
	Chronicle.give(&"car_keys")
	var car := add_scene("res://scenes/world/car.tscn", Vector3.ZERO) as Car
	var player := await add_player(Vector3(2.0, 0, 0))
	player.camera.yaw = PI * 0.5
	player.facing = -PI * 0.5
	await seconds(0.2)
	var started := _heard(&"ignition")
	player.input_source.interact = true
	await seconds(0.6)
	check(player.state_name() == &"drive" and _heard(&"ignition") == started + 1, "should start the car")
	check(car.radio._playing != null, "should be playing")
	car.radio._left = 0.0
	await seconds(0.3)
	check(hud.note_text() != "", "should say something")
	player.input_source.sense = true
	await seconds(0.2)
	check(not Radio.on and car.radio._playing == null, "should be off")
	check("off" in hud.note_text(), "should say so, says '%s'" % hud.note_text())
	player.input_source.sense = true
	await seconds(0.2)
	check(Radio.on and car.radio._playing != null, "should be back on")


func test_volume_is_kept_along_with_the_graphics() -> void:
	Graphics.recall()
	Graphics.switch()
	var low := Graphics.low
	Volume.recall()
	Volume.turn(&"Music")
	Volume.turn(&"Music")
	check(Volume.label(&"Music") == "Music: 50%", Volume.label(&"Music"))
	Volume._apply(&"Music", 1.0)
	Graphics.recall()
	Volume.recall()
	check(Graphics.low == low, "graphics should still be there")
	check(Volume.of(&"Music") == 0.5 and Volume.of(&"World") == 1.0, "should be remembered")
	Graphics.switch()
	Volume.recall()
	check(Volume.of(&"Music") == 0.5, "changing graphics should not lose it")
	for i in 2:
		Volume.turn(&"Music")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "should be off: %s" % Volume.label(&"Music"))
	Volume.turn(&"Music")
	check(Volume.of(&"Music") == 1.0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "and round again")
	Graphics.low = false
