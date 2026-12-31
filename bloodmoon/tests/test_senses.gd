extends TestCase
## One sense per form, each on a single button, each gone when the form is.


func _wearing(index: int) -> Player:
	add_floor()
	var player := await add_player()
	player.apply_form(player.forms[index])
	await seconds(0.3)
	return player


func _use(player: Player) -> void:
	player.input_source.sense = true
	await seconds(0.5)


func _add_noise(at: Vector3, carries: float) -> NoiseSource:
	var source := NoiseSource.new()
	source.carries = carries
	add_child(source)
	source.global_position = at
	return source


func test_flashlight_follows_the_view() -> void:
	var player := await _wearing(0)
	var beam := player.sense().get_node("Beam") as SpotLight3D
	check(not beam.visible, "should start off")
	await _use(player)
	check(beam.visible, "should turn on")
	player.camera.yaw = PI * 0.5
	player.camera.pitch = -0.3
	await seconds(0.8)
	var off := (-beam.global_basis.z).angle_to(-player.camera.camera.global_basis.z)
	check(off < 0.03, "beam is %.2f rad off the view" % off)
	check(beam.global_position.distance_to(player.chest()) < 0.7, "should shine from the hunter")
	await _use(player)
	check(not beam.visible, "should turn off")


func test_hears_only_what_is_near() -> void:
	var player := await _wearing(1)
	add_box(Vector3(20, 5, 0.3), Vector3(0, 0, -4))
	var near_by := _add_noise(Vector3(0, 1, -8), 12.0)
	_add_noise(Vector3(0, 1, -30), 12.0)
	var hearing := player.sense() as Hearing
	await seconds(0.3)
	check(hearing.heard().is_empty(), "should hear nothing until listening")
	await _use(player)
	check(hearing.heard() == [near_by], "should hear only the near one, through the wall")
	player.global_position.z = 9.0
	await seconds(0.3)
	check(hearing.heard().is_empty(), "should lose it on walking away")
	player.global_position.z = 0.0
	await seconds(0.3)
	near_by.queue_free()
	await seconds(0.3)
	check(hearing.heard().is_empty(), "should cope with the source going away")
	await _use(player)


func test_scent_shows_for_the_wolf_and_goes_with_it() -> void:
	var trail := add_scene("res://scenes/world/scent_trail.tscn", Vector3.ZERO) as ScentTrail
	var player := await _wearing(2)
	check(not trail.is_showing(), "should start hidden")
	await _use(player)
	check(trail.is_showing(), "should show")
	player.request_form(player.forms[0])
	await seconds(2.0)
	check(player.is_human(), "should be human")
	check(not trail.is_showing(), "should go with the wolf")


func test_each_form_has_its_own_sense() -> void:
	var player := await _wearing(0)
	var labels: Array[String] = []
	for form in player.forms:
		player.apply_form(form)
		check(player.sense() != null, form.display_name + " has no sense")
		labels.append(player.sense().label)
	check(labels == ["Flashlight", "Listen", "Smell"], "labels are %s" % [labels])
	await frames(3)
	check(player.find_children("*", "Sense", true, false).size() <= 1, "old senses should be gone")


func test_can_be_used_on_the_move_but_not_while_changing() -> void:
	var player := await _wearing(0)
	player.input_source.jump = true
	await frames(6)
	player.input_source.sense = true
	await frames(3)
	check(player.sense().active, "should work mid-jump")
	await seconds(1.0)
	player.request_form(player.forms[1])
	await frames(4)
	player.input_source.sense = true
	await seconds(3.0)
	check(not player.sense().active, "a press while changing should not switch the next one on")
