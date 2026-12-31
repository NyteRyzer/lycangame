extends TestCase
## What a fight shows on screen, and starting again after losing one.

const YARD := "res://scenes/locations/blackwood_yard.tscn"


func test_health_shows_only_when_it_matters() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	await seconds(1.0)
	check(hud.health_shown() < 0.05, "should be hidden at full health")
	player.health.take(Blow.new(3.0, Vector3.BACK, null))
	await seconds(0.6)
	check(hud.health_shown() > 0.9, "should show once hurt")
	near(hud.health_share(), player.health.share(), 0.02, "should match")


func test_names_whoever_is_being_fought() -> void:
	add_floor()
	var hud := add_hud()
	var player := await add_player()
	var enemy := add_scene("res://scenes/enemies/watchman.tscn", Vector3(0, 0.02, -5)) as Enemy
	await seconds(0.2)
	check(hud.foe_name() == "", "nobody yet, shows '%s'" % hud.foe_name())
	for i in 60 * 4:
		await frames(1)
		if enemy.is_hunting():
			break
	await seconds(0.3)
	check(hud.foe_name() == "Watchman", "shows '%s'" % hud.foe_name())
	enemy.health.take(Blow.new(99.0, Vector3.FORWARD, player))
	await seconds(3.0)
	check(hud.foe_name() == "", "should go once beaten, shows '%s'" % hud.foe_name())


func test_starts_the_map_again_after_falling() -> void:
	get_tree().change_scene_to_file("res://scenes/locations/ashford_block.tscn")
	await seconds(0.6)
	Travel.go(get_tree().current_scene.get_node("Player") as Player, YARD, &"FromAshford")
	await seconds(1.0)
	var first := get_tree().current_scene
	check(first.name == "BlackwoodYard", "should be in the yard")
	var player := first.get_node("Player") as Player
	var arrived_at := player.global_position
	player.apply_form(player.forms[1])
	player.instinct.amount = 30.0
	player.global_position += Vector3(2, 0, -3)
	player.health.take(Blow.new(99.0, Vector3.BACK, null))
	for i in 60 * 8:
		await frames(1)
		if is_instance_valid(get_tree().current_scene) and get_tree().current_scene != first:
			break
	await seconds(1.2)
	var again := get_tree().current_scene.get_node("Player") as Player
	check(get_tree().current_scene.name == "BlackwoodYard" and again != player, "should start again")
	check(again.global_position.distance_to(arrived_at) < 0.5, "where they came in, is at %s" % again.global_position)
	check(again.is_human() and again.is_free(), "as a person, in control")
	near(again.health.share(), 1.0, 0.01, "whole again")
	near(again.instinct.amount, Instinct.FULL, 0.5, "with full Instinct")
	check((again.get_tree().get_first_node_in_group(&"hud") as Hud).is_clear(), "and able to see")
	get_tree().current_scene.queue_free()
	get_tree().current_scene = null
	await frames(2)
