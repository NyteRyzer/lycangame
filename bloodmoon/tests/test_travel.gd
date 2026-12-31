extends TestCase
## Between Ashford and Blackwood and back, in whatever form.

const ASHFORD := "res://scenes/locations/ashford_block.tscn"


## Opens a map the way the game does, so that it can be left for another.
func _start(map: String) -> void:
	Chronicle.set_flag(&"heard_opening")
	get_tree().change_scene_to_file(map)
	await seconds(0.6)


func _player() -> Player:
	var player := get_tree().current_scene.get_node("Player") as Player
	if not player.input_source is ScriptedInput:
		player.input_source = ScriptedInput.new()
	return player


## Stands at this map's way out, uses it, and waits to arrive.
func _leave() -> void:
	var from := get_tree().current_scene.name
	var way_out := get_tree().current_scene.find_child("WayOut*", true, false) as MapExit
	var player := _player()
	var hud := get_tree().current_scene.get_node("Hud") as Hud
	player.global_position = way_out.global_position + way_out.global_basis.z * -0.9 + Vector3.UP * 0.05
	player.facing = atan2(way_out.global_basis.z.x, way_out.global_basis.z.z)
	await seconds(0.3)
	check(hud.prompt_text().begins_with("[E] "), "prompt is '%s'" % hud.prompt_text())
	player.input_source.interact = true
	await seconds(2.0)
	check(get_tree().current_scene.name != from, "should have left " + from)


func _finish() -> void:
	var map := get_tree().current_scene
	get_tree().current_scene = null
	map.queue_free()
	await frames(2)


func test_there_and_back_as_a_wolf() -> void:
	await _start(ASHFORD)
	_player().apply_form(_player().forms[2])
	_player().instinct.amount = 70.0
	await _leave()
	check(get_tree().current_scene.name == "BlackwoodYard", "should be in Blackwood")
	var player := _player()
	check(player.form == player.forms[2], "should still be a wolf")
	check(player.instinct.amount < 70.0 and player.instinct.amount > 60.0, "Instinct is %.1f" % player.instinct.amount)
	check(player.is_on_floor() and player.is_free(), "should have control")
	await _leave()
	player = _player()
	check(get_tree().current_scene.name == "AshfordBlock", "should be back in Ashford")
	var marker := get_tree().current_scene.get_node("FromBlackwood") as Marker3D
	check(player.global_position.distance_to(marker.global_position) < 0.3, "should arrive at the trail, is at %s" % player.global_position)
	near(angle_difference(player.camera.yaw, marker.rotation.y), 0.0, 0.05, "should look into town")
	await _finish()


func test_a_new_game_starts_fresh() -> void:
	await _start(ASHFORD)
	check(_player().is_human(), "should be human")
	near(_player().global_position.x, -21.0, 0.2, "should be at the usual start")
	await _finish()


func test_pausing_on_the_way_out_does_not_freeze_the_next_map() -> void:
	await _start(ASHFORD)
	var map := get_tree().current_scene
	var way_out := map.find_child("WayOut*", true, false) as MapExit
	way_out.get_node("Interactable").interact(_player())
	await frames(5)
	(map.get_node("Hud") as Hud).set_paused(true)
	await get_tree().create_timer(2.0, true).timeout
	check(get_tree().paused == (get_tree().current_scene.get_node("Hud") as Hud).is_paused(), "the game is paused with no pause menu showing")
	(get_tree().current_scene.get_node("Hud") as Hud).set_paused(false)
	await seconds(1.0)
	check(get_tree().current_scene.name == "BlackwoodYard", "should still arrive")
	await _finish()
