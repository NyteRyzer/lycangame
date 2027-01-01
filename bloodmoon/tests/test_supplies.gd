extends TestCase
## How much can be carried, the trunk, the workbench, Room 6, papers, and how the view turns.

const ROOM := "res://scenes/locations/hotel_room.tscn"
const PAPER := "res://scenes/world/paper.tscn"


func _hunter() -> Player:
	add_floor()
	return await add_player()


# --------------------------------------------------------------- the trunk

func test_before_there_is_a_car_everything_is_carried() -> void:
	Effects.apply("item:rounds+60")
	check(Chronicle.count(&"rounds") == 60 and Chronicle.trunk.is_empty(), "there is nowhere else to put it")


func test_what_is_over_goes_in_the_trunk() -> void:
	var most := Goods.most(&"rounds")
	check(most > 0, "rounds should have a limit")
	Effects.apply("item:car_keys item:rounds+%d" % (most + 7))
	check(Chronicle.count(&"rounds") == most, "should carry the most there is room for, not %d" % Chronicle.count(&"rounds"))
	check(Chronicle.trunk.get(&"rounds", 0) == 7, "the rest should be in the trunk")


func test_parts_have_no_limit() -> void:
	Effects.apply("item:car_keys item:springs+30 item:cloth+30")
	check(Chronicle.count(&"springs") == 30 and Chronicle.trunk.is_empty(), "nobody should have to count springs")


func test_getting_out_of_the_car_fills_the_pockets() -> void:
	var player := await _hunter()
	var car := add_scene("res://scenes/world/car.tscn", Vector3(0, 0.3, -4)) as Car
	Effects.apply("item:car_keys")
	Chronicle.trunk = {&"rounds": 40, &"bandage": 1}
	Chronicle.items[&"rounds"] = 2
	Chronicle.items.erase(&"bandage")
	await frames(4)
	player.change_state(&"drive", car)
	await seconds(0.6)
	player.input_source.interact = true
	await frames(4)
	check(player.state_name() != &"drive", "should be out")
	var most := Goods.most(&"rounds")
	check(Chronicle.count(&"rounds") == most and Chronicle.trunk[&"rounds"] == 42 - most, "should carry %d, has %d" % [most, Chronicle.count(&"rounds")])
	check(Chronicle.count(&"bandage") == 1 and not Chronicle.trunk.has(&"bandage"), "and the trunk should forget what is gone")


func test_the_trunk_is_saved() -> void:
	Chronicle.trunk = {&"rounds": 9}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Chronicle.to_dictionary()))
	Chronicle.reset()
	check(Chronicle.trunk.is_empty(), "a new game has an empty one")
	Chronicle.from_dictionary(saved)
	check(Chronicle.trunk == {&"rounds": 9}, "should be as it was left")


# ------------------------------------------------------------ the workbench

func test_what_the_workbench_makes_costs_parts() -> void:
	check(not Goods.can_make(Goods.work(&"long_barrel")), "there has to be a bench")
	Chronicle.set_flag(&"room_bench")
	for id: StringName in [&"long_barrel", &"bright_lens", &"padded_coat", &"big_jars"]:
		var work := Goods.work(id)
		check(work != null and work.from.size() > 0, "%s should be something to make" % id)
		check(not Goods.can_make(work), "%s should need its parts" % id)
		for part in work.from:
			Chronicle.give(part, work.from[part])
		check(Goods.make(work) and Chronicle.has_flag(id), "%s should be made" % id)
		for part in work.from:
			check(Chronicle.count(part) == 0, "%s should use up its %s" % [id, part])
		check(not Goods.can_make(work), "once is enough")


func test_a_padded_coat_helps_a_person_and_not_a_beast() -> void:
	var player := await _hunter()
	var took: Array[float] = []
	for padded: bool in [false, true]:
		Chronicle.set_flag(&"padded_coat", padded)
		await frames(2)
		player.health.amount = 10.0
		player.hittable().struck.emit(Blow.new(2.0, Vector3.BACK, null))
		took.append(10.0 - player.health.amount)
		await seconds(1.0)
	check(took[1] < took[0] * 0.85, "should take less: %.2f against %.2f" % [took[1], took[0]])


func test_a_brighter_lens_dazzles() -> void:
	var player := await _hunter()
	var foe := add_scene("res://scenes/enemies/watchman.tscn", Vector3(0, 0, -4), 180) as Enemy
	await frames(4)
	AimState.dazzle(player)
	check(not foe.is_staggered(), "the usual flash should not")
	Chronicle.set_flag(&"bright_lens")
	AimState.dazzle(player)
	check(foe.is_staggered(), "the better one should")


func test_bigger_jars_reach_farther() -> void:
	var player := await _hunter()
	var before := player.toolbelt.reach_of(4.0)
	Chronicle.set_flag(&"big_jars")
	check(player.toolbelt.reach_of(4.0) > before * 1.3, "should")


# ------------------------------------------------------------------ Room 6

func test_sleeping_behind_bolts_steadies_the_hunter() -> void:
	var player := await _hunter()
	player.apply_form(player.forms[1])
	var lost: Array[float] = []
	for rested: bool in [false, true]:
		if rested:
			Effects.apply("today:slept_sound")
		Chronicle.control = 100.0
		player.affliction.wear(10.0)
		lost.append(100.0 - Chronicle.control)
	check(lost[1] < lost[0] * 0.8, "should wear slower: %.1f against %.1f" % [lost[1], lost[0]])
	check(Conditions.met("today:slept_sound"), "should hold today")
	Clock.pass_hours(24.0)
	check(not Conditions.met("today:slept_sound"), "and not tomorrow")


func test_room_6_changes_as_it_is_made_better() -> void:
	var map := (load(ROOM) as PackedScene).instantiate() as Node3D
	add_child(map)
	await frames(3)
	var bench := map.find_child("Workbench", true, false) as Node3D
	var box := map.find_child("WindowBox", true, false) as Node3D
	var bolts := map.find_child("Bolts", true, false) as Node3D
	var scanner := map.find_child("Scanner", true, false) as Node3D
	for thing: Node3D in [bench, box, bolts, scanner]:
		check(thing != null and not thing.visible, "nothing should be there to begin with")
	Effects.apply("room_bench room_box room_bolts room_scanner")
	await frames(3)
	for thing: Node3D in [bench, box, bolts, scanner]:
		check(thing.visible, "%s should be there once it is made" % thing.name)
	map.free()


# ------------------------------------------------------------------ papers

func test_there_are_twelve_papers_and_each_is_somewhere() -> void:
	check(Papers.all().size() == 12, "there are %d" % Papers.all().size())
	var found := {}
	for file in DirAccess.get_files_at("res://scenes/locations"):
		var state := (load("res://scenes/locations/" + file) as PackedScene).get_state()
		for i in state.get_node_count():
			for k in state.get_node_property_count(i):
				if state.get_node_property_name(i, k) == &"paper":
					found[state.get_node_property_value(i, k)] = file
	for paper in Papers.all():
		check(paper.text.length() > 60 and paper.field(&"title") != "", "%s should say something" % paper.name)
		check(found.has(paper.name), "%s should be on some map" % paper.name)


func test_every_fourth_paper_teaches_something() -> void:
	for i in 8:
		Papers.add(Papers.all()[i].name)
		check(Chronicle.points == (i + 1) / 4, "after %d there should be %d points, not %d" % [i + 1, (i + 1) / 4, Chronicle.points])
	Papers.add(Papers.all()[3].name)
	check(Chronicle.points == 2 and Papers.found().size() == 8, "the same one again should count for nothing")


func test_picking_up_a_paper() -> void:
	var player := await _hunter()
	var hud := add_hud()
	hud.follow(player)
	var paper := add_scene(PAPER, Vector3(0, 0, -1)) as PaperSpot
	paper.paper = Papers.all()[0].name
	await frames(3)
	(paper.get_node("Interactable") as Interactable).used.emit(player)
	await frames(3)
	check(hud.line_text() != "", "should be read there and then")
	while hud.is_open():
		hud._advance()
		await frames(1)
	await frames(2)
	check(Papers.found().size() == 1 and not paper.visible, "should be kept, and gone from there")
	hud.journal.open(player)
	hud.journal.turn_to(Journal.PAGES.find("Papers"))
	check(Papers.all()[0].field(&"title") in hud.journal.entries()[0].label, "should be in the journal")
	hud.journal.shut()


# --------------------------------------------------------- how the view turns

func test_look_speed_and_inverted_look() -> void:
	var file := Graphics.file
	Graphics.file = "user://test_look.cfg"
	DirAccess.remove_absolute(Graphics.file)
	LookSettings.recall()
	var player := await _hunter()
	var turned: Array[Vector2] = []
	for i in 2:
		player.camera.yaw = 0.0
		player.camera.pitch = 0.0
		player.camera.look_by(Vector2(0.1, 0.1))
		turned.append(Vector2(player.camera.yaw, player.camera.pitch))
		LookSettings.faster()
		LookSettings.turn_over()
	check(absf(turned[1].x) > absf(turned[0].x) * 1.1, "one step faster should turn farther")
	check(signf(turned[1].y) == -signf(turned[0].y), "up should be down")
	LookSettings.speed = 1.0
	LookSettings.inverted = false
	LookSettings.recall()
	check(LookSettings.speed > 1.0, "should be remembered")
	for i in LookSettings.STEPS.size():
		LookSettings.faster()
	check(LookSettings.speed > 1.0, "going round should come back to the same place")
	DirAccess.remove_absolute(Graphics.file)
	LookSettings.speed = 1.0
	LookSettings.inverted = false
	Graphics.file = file
