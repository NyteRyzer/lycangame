extends TestCase
## The long sleep: three people who won't wake, and who tied the doors.

const CHURCH := "res://scenes/locations/church.tscn"
const COUNTY := "res://scenes/locations/county.tscn"
const CELLAR := "res://scenes/locations/root_cellar.tscn"
const HUNT := "met_moss case:hollow_creek=closed bridge_open infection=2 case:long_sleep=open case:long_sleep=hunt"

var _map: Node3D
var _player: Player


func _open(map: String, effects: String, hour := 12.0) -> void:
	Chronicle.reset()
	Effects.apply(effects)
	Chronicle.minutes = Clock.at(2, hour)
	Weather.forced = 0
	_map = (load(map) as PackedScene).instantiate()
	add_child(_map)
	_player = _map.get_node("Player")
	_player.input_source = ScriptedInput.new()
	await frames(6)


func _say(talk: String, answers: Array[String] = []) -> void:
	await talk_through(Hud.of(_map), talk, answers)


func _edith() -> Enemy:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.creature.warded:
			return enemy
	return null


func test_father_moss_starts_it() -> void:
	await _open(CHURCH, "met_moss bridge_open")
	check(_map.find_children("Sleeper*", "Resident", true, false).size() == 3, "three of them should be lying there")
	await _say("moss", ["Who are they, on the cots?", "Good night, Father"])
	check(Conditions.met("case:long_sleep=open"), "should have opened the case")


func test_there_is_enough_to_go_on() -> void:
	var placed := {}
	for map: String in ["church", "county", "root_cellar"]:
		var scene := (load("res://scenes/locations/%s.tscn" % map) as PackedScene).instantiate()
		for spot: ClueSpot in scene.find_children("*", "ClueSpot", true, false):
			placed[spot.clue] = map
		scene.free()
	for clue: StringName in [&"sleepers", &"nine_knots", &"witch_bottle", &"school_register"]:
		check(placed.get(clue, "root_cellar") != "root_cellar", "%s should be found before the cellar is" % clue)
	await _open("res://scenes/locations/store.tscn", "met_mabel case:long_sleep=open")
	await _say("mabel", ["Sold any red wool?", "Nothing, thanks"])
	check(Conditions.met("clue:red_wool"), "Mabel should remember who bought it")


func test_the_hatch_opens_once_it_is_known() -> void:
	for known: bool in [false, true]:
		await _open(COUNTY, HUNT if known else "bridge_open case:long_sleep=open")
		check((_map.find_child("DoorToCellar", true, false) as Node3D).is_visible_in_tree() == known, "the hatch, with the case %s" % ["open", "on"][int(known)])
		_map.free()


func test_showing_her_undoes_it() -> void:
	await _open(CELLAR, HUNT + " humanity+5")
	await _say("edith", ["Look at my shoulder", "I could have come through any of them", "Then let's undo them"])
	check(Conditions.met("sleepers_awake red_thread edith_untied"), "should be undone")
	check(_edith() == null, "and nobody should fight")


func test_somebody_hard_has_to_fight() -> void:
	await _open(CELLAR, HUNT + " humanity-30")
	await _say("edith", ["Look at my shoulder", "I could have come through any of them", "Then I'll cut them"])
	await frames(6)
	check(_edith() != null, "she shouldn't believe someone like that")


func test_nothing_hurts_her_while_the_bottles_hang() -> void:
	await _open(CELLAR, HUNT)
	await _say("edith", ["I'm going to cut the wool"])
	await frames(6)
	var her := _edith()
	check(her != null, "should have turned")
	if her == null:
		return
	var whole := her.health.amount
	her.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, _player, 1.0))
	await frames(2)
	near(her.health.amount, whole, 0.01, "should have done nothing")
	var bottles := get_tree().get_nodes_in_group(Breakable.WARDS)
	check(bottles.size() == 4, "should be four, not %d" % bottles.size())
	for bottle: Breakable in bottles:
		(bottle.get_node("Hittable") as Hittable).struck.emit(Blow.new(2.0, Vector3.FORWARD, _player))
	await frames(2)
	for i in 20:
		if her.is_down():
			break
		her.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, _player, 1.0))
		await frames(2)
	check(her.is_down(), "should be beaten without them")
	await frames(140)
	check(Conditions.met("sleepers_awake edith_beaten"), "and it should be over")


func test_a_hex_wears_at_the_beast() -> void:
	add_floor()
	var player := await add_player()
	player.hittable().struck.emit(Blow.new(1.0, Vector3.FORWARD, null, 1.0, &"hex"))
	await frames(2)
	check(Chronicle.control < 90.0, "should wear at control far more than a blow does: %.0f" % Chronicle.control)
	check(player.health.share() > 0.85, "and hurt less")


func test_father_moss_ends_it() -> void:
	await _open(CHURCH, HUNT + " sleepers_awake edith_untied")
	check(_map.find_children("Sleeper*", "Resident", true, false).all(func(each: Resident) -> bool: return not each.is_visible_in_tree()), "nobody should be lying there")
	await _say("moss", ["Good night, Father"])
	check(Conditions.met("case:long_sleep=closed"), "should be closed")
