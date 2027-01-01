extends TestCase
## The watchman and the other werewolf: what they notice, how they fight, and how they lose.

const WATCHMAN := "res://scenes/enemies/watchman.tscn"
const WEREWOLF := "res://scenes/enemies/werewolf.tscn"


func _face_off(path: String, away: float, turn := 0.0) -> Array:
	add_floor()
	var player := await add_player()
	var enemy := add_scene(path, Vector3(0, 0.02, -away), turn) as Enemy
	await frames(5)
	return [player, enemy]


func _until(condition: Callable, limit: float) -> float:
	for i in ceili(limit * 60):
		if condition.call():
			return i / 60.0
		await frames(1)
	return INF


func test_sees_someone_in_front_and_comes() -> void:
	for path: String in [WATCHMAN, WEREWOLF]:
		var two := await _face_off(path, 8.0)
		var enemy := two[1] as Enemy
		check(await _until(func() -> bool: return enemy.is_hunting(), 4.0) < 4.0, "%s should notice" % enemy.creature.display_name)
		check(await _until(func() -> bool: return enemy.global_position.z > -3.0, 6.0) < 6.0, "should come close, is at %.1f" % enemy.global_position.z)
		for child in get_children():
			child.free()


func test_does_not_notice_someone_standing_behind() -> void:
	var two := await _face_off(WATCHMAN, 6.0, 180.0)
	await seconds(4.0)
	check((two[1] as Enemy).mood == Enemy.CALM, "should not know")


func test_hears_running_and_comes_to_look() -> void:
	var two := await _face_off(WATCHMAN, 9.0, 180.0)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	player.input_source.sprint = true
	player.input_source.move = Vector2(1, 0)
	check(await _until(func() -> bool: return enemy.mood != Enemy.CALM, 3.0) < 3.0, "should hear running")


func test_walls_hide() -> void:
	add_box(Vector3(12, 4, 0.4), Vector3(0, 0, -4))
	var two := await _face_off(WATCHMAN, 8.0)
	await seconds(4.0)
	check((two[1] as Enemy).mood == Enemy.CALM, "should not see through a wall")


func test_hurts_whoever_stands_still() -> void:
	for path: String in [WATCHMAN, WEREWOLF]:
		var two := await _face_off(path, 4.0)
		var player := two[0] as Player
		var took := await _until(func() -> bool: return player.health.amount < Health.FULL, 9.0)
		check(took < 9.0, "%s should land a blow" % (two[1] as Enemy).creature.display_name)
		check(took > 0.8, "not without warning: %.2f s" % took)
		for child in get_children():
			child.free()


func test_a_swing_can_be_seen_coming() -> void:
	for path: String in [WATCHMAN, WEREWOLF]:
		var enemy := add_scene(path, Vector3(0, 0, -50)) as Enemy
		for attack in enemy.creature.body.attacks:
			check(attack.hit_from >= 0.33, "%s lands after %.2f s" % [attack.clip, attack.hit_from])


func test_goes_down_and_stays_down() -> void:
	for path: String in [WATCHMAN, WEREWOLF]:
		var two := await _face_off(path, 1.5)
		var player := two[0] as Player
		var enemy := two[1] as Enemy
		for i in 60:
			if enemy.is_down():
				break
			(enemy.get_node("Hittable") as Hittable).struck.emit(Blow.new(3.0, Vector3.FORWARD, player, 2.0))
			await frames(4)
		check(enemy.is_down(), "should be beaten")
		var health := player.health.amount
		await seconds(3.0)
		check(enemy.is_down() and player.health.amount >= health, "should stay down")
		check(enemy.collision_layer == 0, "should not be in the way")
		for child in get_children():
			child.free()


func test_blows_from_the_player_count() -> void:
	var two := await _face_off(WATCHMAN, 1.1)  # from behind it would be over at once
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	player.input_source.attack = true
	await seconds(0.6)
	near(enemy.health.amount, enemy.health.full - 1.0, 0.01, "a punch should land once")
	check(enemy.is_hunting(), "and be noticed")


func test_a_heavy_blow_interrupts_a_swing() -> void:
	var two := await _face_off(WEREWOLF, 1.6)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	check(await _until(func() -> bool: return enemy.is_striking(), 9.0) < 9.0, "should swing")
	(enemy.get_node("Hittable") as Hittable).struck.emit(Blow.new(3.5, Vector3.FORWARD, player, 2.0))
	await frames(2)
	check(not enemy.is_striking() and enemy.is_staggered(), "should be thrown off")


func test_loses_someone_who_hides_and_goes_back() -> void:
	var two := await _face_off(WATCHMAN, 7.0)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	await _until(func() -> bool: return enemy.is_hunting(), 4.0)
	add_box(Vector3(14, 4, 0.4), player.global_position + Vector3(0, 0, -2.0))
	player.global_position += Vector3(30, 0, 20)
	check(await _until(func() -> bool: return enemy.mood == Enemy.CALM, 40.0) < 40.0, "should give up, is %s" % enemy.mood)
	check(await _until(func() -> bool: return enemy.global_position.distance_to(Vector3(0, 0, -7)) < 1.5, 30.0) < 30.0, "should go home, is at %s" % enemy.global_position)


func test_the_watchman_fears_beasts() -> void:
	var two := await _face_off(WATCHMAN, 6.0)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	player.apply_form(player.forms[1])
	enemy.health.amount = enemy.health.full * 0.3
	await _until(func() -> bool: return enemy.is_hunting(), 4.0)
	check(await _until(func() -> bool: return enemy.mood == Enemy.FLEEING, 5.0) < 5.0, "badly hurt, should run from a beast, is %s" % enemy.mood)
	await seconds(2.0)
	check(enemy.global_position.distance_to(player.global_position) > 8.0, "should get away")


func test_does_not_fight_someone_who_is_down() -> void:
	var two := await _face_off(WATCHMAN, 2.0)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	await _until(func() -> bool: return enemy.is_hunting(), 4.0)
	player.health.take(Blow.new(99.0, Vector3.BACK, enemy))
	await seconds(2.0)
	check(not enemy.is_striking() and not enemy.is_hunting(), "should stop, is %s" % enemy.mood)


## Struck down in the middle of a leap, it must not come to rest on the hunter's head.
func test_the_beaten_do_not_land_on_anyone() -> void:
	var two := await _face_off(WEREWOLF, 6.0)
	var player := two[0] as Player
	var enemy := two[1] as Enemy
	enemy.global_position = player.global_position + Vector3(0, 2.6, 0.0)
	enemy.velocity = Vector3.ZERO
	enemy.health.take(Blow.new(99.0, Vector3.ZERO, player))
	await seconds(1.5)
	check(enemy.is_down(), "should be beaten")
	near(enemy.global_position.y, 0.0, 0.1, "should lie on the ground")
