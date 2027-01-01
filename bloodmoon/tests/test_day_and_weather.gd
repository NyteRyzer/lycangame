extends TestCase
## The clock runs, light follows it, and weather comes and goes the same way every time.

const ASHFORD := "res://scenes/locations/ashford_block.tscn"


func test_an_hour_takes_a_minute() -> void:
	Chronicle.reset()
	add_floor()
	await add_player()
	var before := Chronicle.minutes
	await seconds(10.0)
	near(Chronicle.minutes - before, 10.0, 0.2, "ten seconds should be ten minutes")


func test_light_follows_the_clock() -> void:
	Chronicle.reset()
	Weather.forced = Weather.Kind.CLEAR
	var map := (load(ASHFORD) as PackedScene).instantiate()
	empty_of_enemies(map)
	add_child(map)
	await frames(5)
	var sky := map.find_children("*", "DayNight", true, false)
	check(sky.size() == 1, "Ashford should have a sky that moves")
	if sky.is_empty():
		Weather.forced = -1
		return
	var light := sky[0] as DayNight
	var night := light.air.environment.ambient_light_energy
	var moon := light.moon.light_energy
	check(not light.sun.visible, "no sun at nine in the evening")
	Chronicle.minutes = Clock.at(1, 12.0)
	await get_tree().process_frame
	await get_tree().process_frame
	check(light.sun.visible and light.sun.light_energy > 1.0, "the sun should be up at noon")
	check(light.moon.light_energy < 0.05, "and the moon down")
	Weather.forced = Weather.Kind.FOG
	await get_tree().process_frame
	await get_tree().process_frame
	check(light.air.environment.fog_density > 0.03, "fog should be thick")
	Weather.forced = Weather.Kind.CLEAR
	Chronicle.minutes = Clock.START
	await get_tree().process_frame
	await get_tree().process_frame
	near(light.moon.light_energy, moon, 0.01, "night should look as it was built")
	near(light.air.environment.ambient_light_energy, night, 0.01, "and be as dark")
	Weather.forced = -1


func test_weather_is_the_same_every_time_and_there_is_some_of_each() -> void:
	var seen := {}
	for hour in range(0, 24 * 14, 3):
		var kind := Weather.kind_at(hour * 60.0)
		check(kind == Weather.kind_at(hour * 60.0), "should not change its mind")
		seen[kind] = seen.get(kind, 0) + 1
	check(seen.size() == 4, "two weeks should have clear skies, fog, rain and storms, had %s" % seen)
	check(Weather.kind_at(Clock.START) == Weather.Kind.CLEAR, "the first night is clear")
