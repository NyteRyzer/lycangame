extends TestCase

const FORWARD := Vector2(0, 1)
const BACK := Vector2(0, -1)


func test_walks_and_sprints_and_stops() -> void:
	add_floor()
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(1.0)
	near(player.horizontal_speed(), player.form.walk_speed, 0.05, "walk speed")
	check(player.global_position.z < -1.0, "forward should be -Z when the camera has not turned")
	player.input_source.sprint = true
	await seconds(1.0)
	near(player.horizontal_speed(), player.form.sprint_speed, 0.05, "sprint speed")
	player.input_source.move = Vector2.ZERO
	await seconds(0.6)
	near(player.horizontal_speed(), 0.0, 0.01, "speed after letting go")


func test_half_tilted_stick_walks_slower() -> void:
	add_floor()
	var player := await add_player()
	player.input_source.move = FORWARD * 0.5
	await seconds(1.0)
	near(player.horizontal_speed(), player.form.walk_speed * 0.5, 0.05, "half stick speed")


func test_movement_follows_the_camera() -> void:
	add_floor()
	var player := await add_player()
	player.camera.yaw = PI / 2.0  # turned left, so forward is -X
	player.input_source.move = FORWARD
	await seconds(1.0)
	check(player.global_position.x < -1.0 and absf(player.global_position.z) < 0.2, "should walk toward -X")


func test_jump_reaches_its_height() -> void:
	add_floor()
	var player := await add_player()
	var start := player.global_position.y
	var top := start
	player.input_source.jump = true
	for i in 90:
		await frames(1)
		top = maxf(top, player.global_position.y)
	near(top - start, player.form.jump_height, 0.1, "jump height")
	check(player.is_on_floor(), "should have landed")
	check(player.state_name() == &"ground", "should be back on the ground")


func test_jump_just_after_leaving_an_edge() -> void:
	add_box(Vector3(4, 3, 4), Vector3(0, 0, 0))
	add_floor()
	var player := await add_player(Vector3(0, 3, -1.5))
	player.input_source.move = FORWARD
	for i in 120:
		await frames(1)
		if not player.is_on_floor():
			break
	await frames(4)
	player.input_source.jump = true
	await frames(3)
	check(player.velocity.y > 2.0, "a jump a moment too late should still count")


func test_jump_pressed_just_before_landing() -> void:
	add_floor()
	var player := await add_player(Vector3(0, 1.2, 0))
	for i in 120:
		if player.global_position.y < 0.45:
			break
		await frames(1)
	player.input_source.jump = true
	await frames(12)
	check(player.velocity.y > 1.0, "a jump a moment too early should still count")


func test_slide_covers_ground_and_cools_down() -> void:
	add_floor()
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.5)
	var start := player.global_position
	player.input_source.dodge = true
	await frames(2)
	check(player.state_name() == &"slide", "should be sliding")
	while player.state_name() == &"slide":
		await frames(1)
	var distance := start.distance_to(player.global_position)
	check(distance > 3.0 and distance < 6.0, "slide went %.2f m" % distance)
	player.input_source.dodge = true
	await frames(2)
	check(player.state_name() == &"ground", "should not slide again straight away")
	await seconds(player.form.slide_cooldown)
	player.input_source.dodge = true
	await frames(2)
	check(player.state_name() == &"slide", "should slide again after the cooldown")


func test_slide_without_moving_goes_where_the_hunter_faces() -> void:
	add_floor()
	var player := await add_player()
	player.input_source.dodge = true
	await seconds(1.5)
	check(player.global_position.z < -2.0, "should slide forward from a standstill")


func test_climbs_a_crate() -> void:
	add_floor()
	add_box(Vector3(2, 1.5, 2), Vector3(0, 0, -2))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.8)
	player.input_source.jump = true
	await frames(2)
	check(player.state_name() == &"climb", "should start climbing")
	player.input_source.move = Vector2.ZERO
	await seconds(1.2)
	near(player.global_position.y, 1.5, 0.05, "height after climbing")
	check(player.is_on_floor() and player.state_name() == &"ground", "should stand on the crate")


func test_catches_a_ledge_in_the_air() -> void:
	add_floor()
	add_box(Vector3(3, 2.3, 3), Vector3(0, 0, -3.5))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.7)
	player.input_source.jump = true
	await seconds(2.0)
	near(player.global_position.y, 2.3, 0.05, "should catch a ledge too high to climb from standing")


func test_does_not_climb_a_tall_wall() -> void:
	add_floor()
	add_box(Vector3(4, 4, 1), Vector3(0, 0, -1.5))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.6)
	player.input_source.jump = true
	await frames(3)
	check(player.state_name() == &"air", "should just jump")
	await seconds(2.0)
	near(player.global_position.y, 0.0, 0.05, "should come back down")


func test_does_not_climb_without_headroom() -> void:
	add_floor()
	add_box(Vector3(2, 1.2, 2), Vector3(0, 0, -2))
	add_box(Vector3(2, 1, 2), Vector3(0, 2.2, -2))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.6)
	player.input_source.jump = true
	await seconds(1.5)
	near(player.global_position.y, 0.0, 0.05, "should not squeeze into a 1 m gap")


func test_crosses_a_curb_at_any_speed() -> void:
	add_floor()
	add_box(Vector3(20, 0.15, 4), Vector3(0, 0, -5))
	for sprinting: bool in [false, true]:
		for start: float in [0.0, -10.0]:
			var player := await add_player(Vector3(0, 0, start))
			player.input_source.move = FORWARD if start == 0.0 else BACK
			player.input_source.sprint = sprinting
			var speed := player.form.sprint_speed if sprinting else player.form.walk_speed
			var slowest := INF
			var highest := 0.0
			var time := 9.0 / speed
			for i in ceili((time + 0.3) * 60.0):
				await frames(1)
				highest = maxf(highest, player.global_position.y)
				if i > 25:
					slowest = minf(slowest, Vector2(player.get_real_velocity().x, player.get_real_velocity().z).length())
			var label := "%s from %d" % ["sprint" if sprinting else "walk", start]
			near(highest, 0.15, 0.03, label + ": height on the curb")
			check(slowest > speed * 0.6, "%s: snagged, slowed to %.2f m/s" % [label, slowest])
			near(player.global_position.y, 0.0, 0.03, label + ": height after the curb")
			check(player.state_name() == &"ground", label + ": should stay in the ground state")
			player.queue_free()
			await frames(2)


func test_does_not_step_onto_knee_high_things() -> void:
	add_floor()
	add_box(Vector3(4, 0.5, 2), Vector3(0, 0, -2))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(1.5)
	near(player.global_position.y, 0.0, 0.03, "half a metre is a climb, not a step")


func test_slide_under_something_low() -> void:
	add_floor()
	add_box(Vector3(6, 1, 9), Vector3(0, 1.1, -7))
	var player := await add_player()
	player.input_source.move = FORWARD
	await seconds(0.6)
	player.input_source.dodge = true
	await seconds(1.5)
	check(player.global_position.z < -2.8, "should be under the slab")
	check(player.is_low(), "should stay low while there is no room to stand")
	near(player.global_position.y, 0.0, 0.03, "should not be pushed up or down")
	player.input_source.jump = true
	await frames(5)
	near(player.global_position.y, 0.0, 0.03, "should not jump into the slab")
	player.input_source.move = BACK
	await seconds(8.0)
	check(player.global_position.z > -2.4, "should be able to crawl back out")
	check(not player.is_low() and player.state_name() == &"ground", "should stand up once clear")


func test_does_not_fall_for_ever() -> void:
	add_box(Vector3(4, 1, 4), Vector3(0, -1, 0))
	var player := await add_player()
	await seconds(0.7)
	# Ground that turned out not to be safe at all.
	player._safe_position = Vector3(30, 0, 0)
	player.global_position = Vector3(30, -11, 0)
	for i in 600:
		await frames(1)
		if player.is_on_floor():
			break
	near(player.global_position.x, 0.0, 0.1, "should be back where they came in")
	near(player.global_position.y, 0.0, 0.05, "should be on the platform")


func test_returns_after_falling_out_of_the_world() -> void:
	add_box(Vector3(4, 1, 4), Vector3(0, -1, 0))
	var player := await add_player()
	await seconds(0.7)
	player.input_source.move = FORWARD
	player.input_source.sprint = true
	await seconds(0.8)
	player.input_source.move = Vector2.ZERO
	for i in 300:
		await frames(1)
		if i > 30 and player.is_on_floor():
			break
	near(player.global_position.y, 0.0, 0.05, "should be back on the platform")
	check(player.state_name() == &"ground", "should have control again")


func test_busy_ignores_controls() -> void:
	add_floor()
	var player := await add_player()
	player.begin_busy(&"read")
	player.input_source.move = FORWARD
	player.input_source.jump = true
	player.input_source.dodge = true
	await seconds(0.5)
	check(player.state_name() == &"busy", "should still be busy")
	check(player.global_position.length() < 0.05, "should not move while busy")
	player.end_busy()
	await seconds(0.5)
	check(player.global_position.z < -0.3, "should walk again")


func test_every_role_has_a_clip() -> void:
	add_floor()
	var player := await add_player()
	for role in player.form.clips:
		check(player.animator.has_role(role), "no clip for role " + role)


func test_starts_facing_the_way_the_scene_turns_it() -> void:
	add_floor()
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	player.rotation_degrees.y = -90.0  # forward is now +X
	add_child(player)
	await frames(3)
	near(player.facing_direction().x, 1.0, 0.01, "should face +X")
	near((-player.camera.global_basis.z).x, 1.0, 0.05, "should look along +X")
	near(player.rotation.y, 0.0, 0.001, "the body itself stays unturned")


## A ledge on the far side of a ceiling is no ledge.
func test_does_not_climb_through_a_ceiling() -> void:
	add_floor()
	add_box(Vector3(6, 2.6, 0.2), Vector3(0, 0, -1.5))
	add_box(Vector3(6, 0.2, 6), Vector3(0, 2.6, 0))
	var player := await add_player()
	for form in player.forms:
		player.apply_form(form)
		player.global_position = Vector3(0, 0.02, -0.4)
		for i in 60 * 4:
			player.input_source.move = Vector2(0, 1)
			player.input_source.jump = i % 20 == 0
			await frames(1)
			if player.global_position.y > 2.0:
				break
		check(player.global_position.y < 2.0, "the %s climbed through the ceiling" % form.display_name)
