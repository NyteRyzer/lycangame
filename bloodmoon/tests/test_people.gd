extends TestCase
## Residents keep their hours, stop to talk, run from beasts and leave when their part is over.


func _hud_and_player(at := Vector3(0, 0, 4)) -> Player:
	Chronicle.reset()
	add_floor()
	add_hud()
	return await add_player(at)


func _marker(title: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = title
	marker.position = at
	marker.add_to_group(Resident.PLACES)
	add_child(marker)


func _resident(who := "mabel", times := "", at := Vector3.ZERO) -> Resident:
	var person := (load("res://scenes/people/%s.tscn" % who) as PackedScene).instantiate() as Resident
	person.timetable = times
	person.position = at
	add_child(person)
	return person


func test_goes_where_the_hour_says() -> void:
	await _hud_and_player()
	_marker("Counter", Vector3(-3, 0, 0))
	_marker("Porch", Vector3(5, 0, 0))
	Chronicle.minutes = Clock.at(1, 9.0)
	var mabel := _resident("mabel", "8 Counter Work\n12 Porch Lean\n21 away")
	await seconds(0.3)
	check(mabel.global_position.distance_to(Vector3(-3, 0, 0)) < 0.6, "should start at the counter, is at %s" % mabel.global_position)
	Chronicle.minutes = Clock.at(1, 12.1)
	await seconds(8.5)
	check(mabel.global_position.distance_to(Vector3(5, 0, 0)) < 0.8, "should have walked to the porch, is at %s" % mabel.global_position)
	Chronicle.minutes = Clock.at(1, 21.5)
	await seconds(0.3)
	check(not mabel.is_away(), "shouldn't vanish in plain sight")
	(get_tree().get_first_node_in_group(Player.GROUP) as Player).global_position = Vector3(5, 0.05, 39)
	await seconds(0.3)
	check(mabel.is_away() and not mabel.visible, "should have gone in once nobody was near")


func test_talks_when_spoken_to() -> void:
	var player := await _hud_and_player(Vector3(0, 0, 1.4))
	var mabel := _resident()
	await seconds(0.3)
	check(player.interactor.current != null and "Mabel" in player.interactor.current.prompt, "should offer to talk")
	player.input_source.interact = true
	await seconds(0.3)
	check(Hud.of(self).line_text() != "", "should say something")
	check(Chronicle.has_flag(&"met_mabel") or player.state_name() == &"busy", "should be talking")
	mabel.queue_free()


func test_runs_from_a_beast_and_tells() -> void:
	var player := await _hud_and_player(Vector3(0, 0, 5))
	var mabel := _resident()
	await seconds(0.2)
	player.apply_form(player.forms[1])
	await seconds(3.0)
	check(mabel.is_scared(), "should be frightened")
	check(mabel.global_position.distance_to(player.global_position) > 9.0, "should have run")
	check(Chronicle.standing.get(&"hollow_creek", 0) < 0, "the town should hear of it")
	check(player.interactor.current == null, "nobody stops to talk to that")


func test_someone_whose_condition_ends_is_gone() -> void:
	await _hud_and_player()
	Chronicle.set_flag(&"joanna_beaten")
	var joanna := _resident("joanna")
	await seconds(0.2)
	check(joanna.visible, "should be there while beaten")
	Chronicle.set_flag(&"joanna_down")
	await seconds(0.2)
	check(not joanna.visible and joanna.is_away(), "should be gone once it is decided")
