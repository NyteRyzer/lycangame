extends TestCase
## The night shift at the ice house: where the case starts, what shows it, and its ways out.

const MILL_ROW := "res://scenes/locations/mill_row.tscn"
const ICE_HOUSE := "res://scenes/locations/ice_house.tscn"
const HUNT := "case:hollow_creek=closed heard_gus case:night_shift=open case:night_shift=hunt"

var _map: Node3D
var _player: Player


func _open(map: String, effects: String, hour: float) -> void:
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


func _foe() -> Enemy:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		return enemy
	return null


func test_the_sheriff_starts_it() -> void:
	await _open("res://scenes/locations/ashford_block.tscn", "met_dale joanna_down case:hollow_creek=open case:hollow_creek=closed", 12.0)
	await _say("dale", ["What's keeping you up?", "Good night, Sheriff"])
	check(Conditions.met("heard_gus case:night_shift=open"), "should have opened the case")


func test_there_is_enough_to_go_on() -> void:
	var placed := {}
	for map: String in ["mill_row", "ice_house", "county"]:
		var scene := (load("res://scenes/locations/%s.tscn" % map) as PackedScene).instantiate()
		for spot: ClueSpot in scene.find_children("*", "ClueSpot", true, false):
			placed[spot.clue] = map
		scene.free()
	for clue: StringName in [&"dug_out", &"time_card", &"painted_mirror", &"blood_ledger"]:
		check(clue in placed, "%s should be somewhere" % clue)
	await _open(MILL_ROW, "case:night_shift=open", 12.0)
	await _say("benny", ["Who stands there?", "Show me your neck", "Take care of yourself"])
	check(Conditions.met("clue:two_marks"), "should have seen Benny's neck")


func test_they_only_work_nights() -> void:
	for hour: float in [12.0, 23.0]:
		await _open(ICE_HOUSE, HUNT, hour)
		for who: String in ["Ash", "HandA", "HandB"]:
			check((_map.get_node(who) as Node3D).is_visible_in_tree() == (hour > 20), "%s at %d o'clock" % [who, hour])
		_map.free()


func test_terms() -> void:
	await _open(ICE_HOUSE, HUNT, 23.0)
	await _say("ash", ["No", "I know what you are", "What do you want?", "I'll see to Gus"])
	check(Conditions.met("met_ash ash_terms item:stake !ash_invited"), "should have come to terms")
	Effects.apply("pike_ended")
	await _say("ash", [])
	check(Conditions.met("case:night_shift=closed !ash_dead"), "should be settled")


func test_gus_can_be_sent_home() -> void:
	await _open(MILL_ROW, HUNT + " clue:time_card ash_terms", 22.5)
	check((_map.get_node("Pike") as Node3D).is_visible_in_tree(), "should be by the siding")
	await _say("pike", ["It's six, Gus. Clock out"])
	check(Conditions.met("pike_ended pike_clocked_out"), "should have gone home")
	await frames(4)
	check(Clock.is_day() and not (_map.get_node("Pike") as Node3D).is_visible_in_tree(), "with the sun")


func test_gus_only_stays_down_for_wood() -> void:
	await _open(MILL_ROW, HUNT, 22.5)
	await _say("pike", ["Get away from him"])
	await frames(6)
	var gus := _foe()
	check(gus != null and gus.creature.display_name == "Gus Pike", "should have turned on the hunter")
	if gus == null:
		return
	for i in 40:
		if gus.is_down():
			break
		gus.hittable().struck.emit(Blow.new(8.0, Vector3.FORWARD, null, 1.0))
		await frames(2)
	check(gus.is_down() and not Conditions.met("pike_ended"), "should be down, and no more than that")
	gus.finish(&"wood")
	await frames(120)
	check(Conditions.met("pike_ended"), "should be over")


func test_fighting_the_foreman() -> void:
	await _open(ICE_HOUSE, HUNT, 23.0)
	await _say("ash", ["It's your building", "I know what you are", "You're done here"])
	check(Conditions.met("ash_invited"), "was asked in")
	await frames(6)
	var foes := get_tree().get_nodes_in_group(Enemy.GROUP)
	check(foes.size() == 3, "being asked in, they should all come, not %d" % foes.size())
	for foe: Enemy in foes:
		if foe.creature.display_name == "Conrad Ash":
			for i in 60:
				if foe.is_down():
					break
				foe.hittable().struck.emit(Blow.new(8.0, Vector3.FORWARD, null, 1.0))
				await frames(2)
			foe.finish(&"wood")
	await frames(160)
	check(Conditions.met("ash_dead"), "should be dead")
	check(Conditions.met("case:night_shift=closed pike_ended"), "and everything he made with him")
	check(get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(each: Enemy) -> bool: return not each.is_down() and not each.is_queued_for_deletion()).is_empty(), "nobody left standing")


func test_by_day_they_sleep() -> void:
	await _open(ICE_HOUSE, HUNT + " item:stake+2", 12.0)
	var before := Chronicle.humanity
	await _say("lockers", ["Number 41", "Leave them"])
	check(Conditions.met("pike_ended") and Chronicle.count(&"stake") == 1 and Chronicle.humanity < before, "that should cost something")
	await _say("lockers", ["Number 1"])
	await frames(6)
	check(_foe() != null and not Conditions.met("ash_dead"), "the second one should wake him")


func test_asleep_he_never_wakes() -> void:
	await _open(ICE_HOUSE, HUNT + " item:stake", 12.0)
	await _say("lockers", ["Number 1"])
	check(Conditions.met("ash_dead"), "should be dead")
