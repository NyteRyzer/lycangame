extends TestCase
## Storms, what stands on the road at night, and the sheriff's list.

const ASHFORD := "res://scenes/locations/ashford_block.tscn"
const COUNTY := "res://scenes/locations/county.tscn"


func _open(path: String) -> Node3D:
	var map := (load(path) as PackedScene).instantiate() as Node3D
	empty_of_enemies(map)
	add_child(map)
	return map


# ------------------------------------------------------------------- storms

func test_a_storm_rains_and_the_lightning_comes_before_the_thunder() -> void:
	Chronicle.reset()
	Weather.forced = Weather.Kind.STORM
	check(Weather.rain() > 0.9 and Weather.storm() > 0.9, "a storm should rain")
	var map := _open(ASHFORD)
	await frames(5)
	var lightning := map.find_children("*", "Lightning", true, false)[0] as Lightning
	var heard: Array[StringName] = []
	lightning.thundered.connect(func(sound: StringName) -> void: heard.append(sound))
	lightning.strike(700.0)
	await frames(2)
	check(lightning.light_energy > 0.3, "the sky should light up")
	check(heard.is_empty(), "the sound takes its time")
	await seconds(1.6)
	check(lightning.light_energy < 0.01, "should be dark again")
	check(heard.is_empty(), "still on its way")
	await seconds(1.0)
	check(heard == ([&"thunder_far"] as Array[StringName]), "should be heard after two seconds, was %s" % [heard])
	lightning.strike(200.0)
	await seconds(1.0)
	check(heard.back() == &"thunder", "and close by it should be louder")
	Weather.forced = Weather.Kind.CLEAR
	check(Weather.storm() == 0.0, "none on a clear night")
	Weather.forced = -1


func test_a_storm_strikes_by_itself_and_flashes_can_be_turned_off() -> void:
	Chronicle.reset()
	var file := Graphics.file
	Graphics.file = "user://test_flashes.cfg"
	DirAccess.remove_absolute(Graphics.file)
	LookSettings.recall()
	Weather.forced = Weather.Kind.STORM
	var map := _open(ASHFORD)
	var lightning := map.find_children("*", "Lightning", true, false)[0] as Lightning
	for flashes: bool in [true, false]:
		if not flashes:
			LookSettings.switch_flashes()
		var brightest := 0.0
		var heard := [0]
		var count := func(_sound: StringName) -> void: heard[0] += 1
		lightning.thundered.connect(count)
		for i in 60 * 40:
			await get_tree().physics_frame
			brightest = maxf(brightest, lightning.light_energy)
		lightning.thundered.disconnect(count)
		check(heard[0] >= 1, "should thunder within forty seconds")
		check(brightest > 0.3 if flashes else brightest < 0.01, "flashes %s, and the brightest was %.2f" % ["on" if flashes else "off", brightest])
	DirAccess.remove_absolute(Graphics.file)
	Graphics.file = file
	LookSettings.flashes = true
	Weather.forced = -1


# --------------------------------------------------------------- the roads

func test_every_night_has_something_on_the_road() -> void:
	Chronicle.reset()
	var seen := {}
	for night in Roadside.THINGS.size():
		Chronicle.minutes = Clock.at(night, 22.0)
		var late := Roadside.tonight()
		seen[late] = true
		check(Conditions.met("road:" + late) and not Conditions.met("road:nothing"), "should be asked about as a condition")
		Chronicle.minutes = Clock.at(night + 1, 4.0)
		check(Roadside.tonight() == late, "should last until morning")
		Chronicle.minutes = Clock.at(night + 1, 14.0)
		check(Roadside.tonight() != late, "and not into the next night")
	check(seen.size() == Roadside.THINGS.size(), "five nights should have five different things, had %s" % [seen.keys()])


func test_what_is_over_does_not_come_again() -> void:
	Chronicle.reset()
	for thing in Roadside.THINGS:
		if Roadside.THINGS[thing]:
			Chronicle.set_flag(Roadside.THINGS[thing])
	for night in 12:
		Chronicle.minutes = Clock.at(night, 22.0)
		check(Roadside.THINGS[Roadside.tonight()] == &"", "%s is over" % Roadside.tonight())


func test_the_county_shows_tonights_and_nothing_else() -> void:
	Chronicle.reset()
	Chronicle.set_flag(&"bridge_open")
	Weather.forced = 0
	var map := _open(COUNTY)
	await frames(3)
	var hunter := map.get_node("Player") as Player
	hunter.process_mode = Node.PROCESS_MODE_DISABLED
	hunter.global_position = Vector3(0, 500, 0)  # out of sight of all of it
	var places := {}
	for thing: StringName in Roadside.THINGS:
		var place := map.find_child("Road" + String(thing).to_pascal_case(), true, false) as Node3D
		check(place != null, "%s should be somewhere" % thing)
		places[thing] = place
	for night in Roadside.THINGS.size():
		Chronicle.minutes = Clock.at(night, 23.0)
		Chronicle.news.changed.emit()
		await frames(4)
		for thing: StringName in places:
			check((places[thing] as Node3D).visible == (thing == Roadside.tonight()), "night %d: %s" % [night, thing])
	Chronicle.minutes = Clock.at(2, 12.0)
	Chronicle.news.changed.emit()
	await frames(4)
	for thing: StringName in places:
		check(not (places[thing] as Node3D).visible, "%s should be gone by day" % thing)
	Weather.forced = -1


# ---------------------------------------------------------- the sheriff's list

func test_the_list_has_four_things_and_each_is_somewhere() -> void:
	var all := Bounties.all()
	check(all.size() == 4, "there are %d" % all.size())
	var settled := {}
	for file in DirAccess.get_files_at("res://scenes/locations"):
		var state := (load("res://scenes/locations/" + file) as PackedScene).get_state()
		for i in state.get_node_count():
			for k in state.get_node_property_count(i):
				if state.get_node_property_name(i, k) == &"then":
					for word in str(state.get_node_property_value(i, k)).split(" "):
						settled[word] = file
	for bounty in all:
		check(settled.has("bounty_" + bounty.name), "%s should be settled somewhere" % bounty.name)
		check(bounty.field(&"title") != "" and bounty.text != "", "%s should say something" % bounty.name)


func test_the_list_is_in_the_journal_and_the_sheriff_pays() -> void:
	Chronicle.reset()
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	Effects.apply("case:hollow_creek=closed met_dale bounties_read")
	hud.journal.open(player)
	hud.journal.turn_to(0)
	var entry := hud.journal.entries().filter(func(each: Journal.Entry) -> bool: return "list" in each.label)
	check(entry.size() == 1, "the list should be among the cases")
	hud.journal.shut()
	for bounty in Bounties.all():
		Chronicle.set_flag("bounty_" + bounty.name)
		check(Bounties.owed().size() == 1, "%s should be owed for" % bounty.name)
		var before := Chronicle.items.duplicate()
		await _ask_dale(hud)
		check(Bounties.owed().is_empty(), "%s should be paid for" % bounty.name)
		check(Chronicle.items != before, "with something")
	check(Chronicle.has_flag(&"bounties_done"), "and all of it thanked for")


func _ask_dale(hud: Hud) -> void:
	var over := [false]
	var run := func() -> void:
		await Talk.from("res://data/talk/dale.txt").play(hud)
		over[0] = true
	run.call()
	for i in 200:
		if over[0]:
			return
		await frames(1)
		if not hud.choices().visible:
			if hud.is_open():
				hud._advance()
			continue
		var said := hud.choices().words()
		var list := said.find_custom(func(words: String) -> bool: return "list" in words)
		hud.choices().chosen.emit(list if list >= 0 and not Bounties.owed().is_empty() else said.size() - 1)
	check(false, "the sheriff should come to an end")
