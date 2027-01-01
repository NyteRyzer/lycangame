extends TestCase
## The Order's director, who waits in the hall once the files have been read, and what it
## takes to lead a pack.

const STATION := "res://scenes/locations/station.tscn"
const READ := "met_wade case:hollow_creek=closed order_called case:north_ridge=open has_files files_done heard_cure infection=2"

var _map: Node3D
var _player: Player


func _open(effects: String, map := STATION) -> void:
	Chronicle.reset()
	Effects.apply(effects)
	Chronicle.minutes = Clock.at(2, 12.0)
	Weather.forced = 0
	_map = (load(map) as PackedScene).instantiate()
	add_child(_map)
	_player = _map.get_node("Player")
	_player.input_source = ScriptedInput.new()
	await frames(6)


func _say(talk: String, answers: Array[String] = []) -> void:
	await talk_through(Hud.of(_map), talk, answers)


func _shown(name_: String) -> bool:
	return (_map.find_child(name_, true, false) as Node3D).is_visible_in_tree()


func _foe() -> Enemy:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.creature.display_name == "Marian Stroud":
			return enemy
	return null


func test_she_is_only_there_once_the_files_are_read() -> void:
	await _open("met_wade case:north_ridge=open")
	check(not _shown("Stroud") and _shown("WayOut"), "nobody should be in the way before")
	_map.free()
	await _open(READ)
	check(_shown("Stroud") and not _shown("WayOut") and _shown("HeldDoor"), "she should be in front of the door after")
	check(_shown("Vent"), "and the vent should still be a way out")
	_map.free()
	await _open(READ + " heard_plan")
	check(not _shown("Stroud") and _shown("WayOut"), "and she doesn't stand there for ever")


func test_she_can_be_argued_round_by_someone_who_read_everything() -> void:
	for all: bool in [false, true]:
		await _open(READ + (" read_mercer read_tracker" if all else ""))
		var hud := Hud.of(_map)
		Talk.from("res://data/talk/stroud.txt").play(hud)
		for i in 60:
			if hud.choices().visible:
				break
			await press(&"interact")
		check(("I read Elias's file as well" in hud.choices().words()) == all, "with everything read: %s" % all)
		hud.take_interruption()
		_map.free()
	await _open(READ + " read_mercer read_tracker")
	await _say("stroud", ["I read Elias's file as well", "Then stop counting for them"])
	await frames(4)
	check(Conditions.met("stroud_turned stroud_done"), "should be won over")
	check(_shown("WayOut"), "and the door should open")


func test_the_page_can_be_given_back() -> void:
	await _open(READ)
	await _say("stroud", ["What do you want?", "Take it"])
	await frames(4)
	check(Conditions.met("stroud_page stroud_done standing.order>5"), "she should have it")
	check(_shown("WayOut"), "and the door should open")


func test_her_word_is_good_outside_too() -> void:
	for how: String in ["stroud_page", "stroud_turned", "stroud_beaten"]:
		await _open(READ + " stroud_done " + how, "res://scenes/locations/county.tscn")
		for guard: String in ["GateGuard", "RoadGuard"]:
			check(_shown(guard) == (how == "stroud_beaten"), "%s, after %s" % [guard, how])
		_map.free()


func test_she_can_be_fought() -> void:
	await _open(READ)
	await _say("stroud", ["Get out of my way"])
	await frames(6)
	var foe := _foe()
	check(foe != null and not _shown("Stroud"), "should be a fight")
	if foe == null:
		return
	for i in 60:
		if foe.is_down():
			break
		foe.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, _player, 1.0))
		await frames(2)
	await frames(140)
	check(Conditions.met("stroud_beaten stroud_done"), "and that should be that")
	check(_shown("WayOut"), "and the door should open")


func test_a_pack_follows_someone_it_has_a_reason_to() -> void:
	var words := FileAccess.get_file_as_string("res://data/talk/mercer.txt")
	check("{in_control standing.pack>5}" in words, "should need both a grip and a good name")
	await _open("met_wade has_files heard_plan mercer_beaten standing.pack+10 humanity+25", "res://scenes/locations/flume_tunnels.tscn")
	check(Conditions.met("in_control"), "should be in control by now")
	await _say("mercer", ["Get up. From now on they follow me", "We go home. All of us"])
	check(Conditions.met("ending_lead case:north_ridge=closed"), "should lead them")


func test_what_was_done_about_her_is_told_at_the_end() -> void:
	for how: String in ["stroud_turned", "stroud_page", "stroud_beaten"]:
		for ending: String in ["ending_cured", "ending_both", "ending_lead"]:
			Chronicle.reset()
			Effects.apply("case:north_ridge=closed %s %s" % [how, ending])
			var told := "\n".join(Ending.pages())
			check("Marian Stroud" in told, "%s should be told after %s" % [how, ending])
			check(("county paper printed" in told) == (how != "stroud_page"), "the page, after %s and %s" % [how, ending])
