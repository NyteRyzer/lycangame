extends TestCase
## Easy terms: a bank that lends against names, and who is wearing the manager.

const BANK := "res://scenes/locations/bank.tscn"
const HUNT := "met_dale case:hollow_creek=closed bridge_open infection=2 met_vane case:easy_terms=open case:easy_terms=hunt"

var _map: Node3D
var _player: Player


func _open(effects: String, map := BANK) -> void:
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


func _foe() -> Enemy:
	return get_tree().get_first_node_in_group(Enemy.GROUP) as Enemy


func _beat(foe: Enemy) -> void:
	for i in 60:
		if foe.is_down():
			break
		foe.hittable().struck.emit(Blow.new(4.0, Vector3.FORWARD, _player, 1.0))
		await frames(2)
	check(foe.is_down(), "should go down")
	await frames(140)


func _shown(name_: String) -> bool:
	return (_map.find_child(name_, true, false) as Node3D).is_visible_in_tree()


func test_ruby_starts_it() -> void:
	await _open("met_ruby case:hollow_creek=closed")
	await _say("ruby", ["What's the matter with Walt?", "Just the coffee"])
	check(Conditions.met("case:easy_terms=open clue:lost_names"), "should be a case, with something to go on")


func test_there_is_enough_to_go_on_before_the_vault() -> void:
	await _open("met_dale case:easy_terms=open")
	var placed := {}
	for spot: ClueSpot in _map.find_children("*", "ClueSpot", true, false):
		placed[spot.clue] = spot.global_position
	for clue: StringName in [&"hot_door", &"price_diary", &"loan_1946"]:
		check(placed.has(clue), "%s should be in the bank" % clue)
	check(placed[&"loan_1946"].z < -9.5, "the deed should be in the vault")
	check(_shown("Grille"), "and the vault shut")
	await _say("vault_gate")
	check(_shown("Grille"), "nobody should get in without the key")
	Chronicle.set_flag(&"vault_key")
	await _say("vault_gate")
	await frames(4)
	check(not _shown("Grille"), "the key should open it")


func test_his_name_is_only_there_to_say_once_it_is_read() -> void:
	for read: bool in [false, true]:
		await _open(HUNT + (" clue:loan_1946" if read else ""))
		var hud := Hud.of(_map)
		Talk.from("res://data/talk/vane.txt").play(hud)
		for i in 60:
			if hud.choices().visible:
				break
			await press(&"interact")
		check(("Your name is Orrin Sallow" in hud.choices().words()) == read, "with the deed read: %s" % read)
		hud.take_interruption()
		_map.free()


func test_named_he_has_to_stand_up_by_himself() -> void:
	await _open(HUNT + " clue:loan_1946")
	await _say("vane", ["Your name is Orrin Sallow", "Get out of him"])
	await frames(40)
	check(_foe() != null and _foe().creature.display_name == "Orrin Sallow", "should be himself")
	check(_shown("Whitcomb") and not _shown("Vane"), "and the manager should be on the floor")
	await _beat(_foe())
	check(Conditions.met("sallow_gone whitcomb_saved !whitcomb_dead"), "the manager should live")
	await _say("whitcomb", ["Open them"])
	check(Conditions.met("names_read"), "and they should go back")


func test_his_own_paper_can_be_called_in() -> void:
	await _open(HUNT + " clue:loan_1946 clue:price_diary")
	await _say("vane", ["What do you do with the names?", "Your name is Orrin Sallow", "You signed it too. It's due", "Paid in full"])
	await frames(60)
	check(_foe() == null, "should not be a fight")
	check(Conditions.met("sallow_gone whitcomb_saved"), "should be settled")
	check(_shown("Whitcomb") and not _shown("Vane"), "with the manager on the floor")


func test_unnamed_he_takes_the_manager_with_him() -> void:
	await _open(HUNT)
	await _say("vane", ["I'm closing your account"])
	await frames(6)
	check(_foe() != null and _foe().creature.display_name == "Mr. Vane", "should still be wearing him")
	await _beat(_foe())
	check(Conditions.met("sallow_gone whitcomb_dead !whitcomb_saved"), "the manager should be dead")
	check(not _shown("Whitcomb"), "and not sitting there")


func test_salt_and_a_name_both_matter() -> void:
	var vane: CreatureConfig = load("res://data/creatures/vane.tres")
	var sallow: CreatureConfig = load("res://data/creatures/sallow.tres")
	for creature: CreatureConfig in [vane, sallow]:
		for other: StringName in [&"", &"iron", &"lead", &"silver"]:
			check(creature.takes[&"salt"] > creature.takes[other], "salt should hurt %s most" % creature.display_name)
	check(vane.health / vane.takes[&""] > sallow.health / sallow.takes[&""] * 1.5, "he should be far harder to beat unnamed")


func test_he_burns_under_his_skin() -> void:
	var look: Node3D = (load("res://assets/characters/people/sallow.tscn") as PackedScene).instantiate()
	add_child(look)
	await frames(2)
	var body := look.find_child("Body", true, false) as MeshInstance3D
	check((body.material_override as BaseMaterial3D).emission_enabled, "should glow")


func test_signing_says_what_it_is_and_then_is_the_end() -> void:
	await _open(HUNT)
	var heard := [&""]
	Chronicle.news.told.connect(func(what: StringName) -> void: heard[0] = what)
	await _say("vane", ["What would you give me for mine?", "Sign it", "Put the pen down", "Not today"])
	check(not Chronicle.has_flag(&"ending_paid") and heard[0] == &"", "should be able to put it down")


func test_ruby_ends_it() -> void:
	for how: String in ["whitcomb_saved", "whitcomb_dead"]:
		await _open("met_ruby heard_terms sallow_gone %s %s" % [how, HUNT])
		await _say("ruby", ["Just the coffee"])
		check(Conditions.met("case:easy_terms=closed"), "should be closed, %s" % how)
		_map.free()
