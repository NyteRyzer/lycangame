extends TestCase
## The watchman and the werewolf in the yard itself: their paths, their rounds, and getting
## about after someone.

const YARD := "res://scenes/locations/blackwood_yard.tscn"
const BakePaths := preload("res://tools/bake_paths.gd")

var _yard: Node3D
var _player: Player


func _open() -> void:
	Chronicle.reset()
	Chronicle.set_case(&"hollow_creek", &"hunt")
	_yard = (load(YARD) as PackedScene).instantiate()
	add_child(_yard)
	_player = _yard.get_node("Player")
	_player.input_source = ScriptedInput.new()
	await seconds(0.3)


func _enemy(who: String) -> Enemy:
	return (_yard.get_node("Story/JoannaHunt") as Encounter).foe if who == "Werewolf" else _yard.get_node(who) as Enemy


## Everything the walkable area is made of must be where it was when it was worked out.
func test_paths_match_the_map() -> void:
	await _open()
	var saved := (_yard.get_node("Paths") as NavigationRegion3D).navigation_mesh
	var fresh := BakePaths.ways_through(_yard)
	check(saved.get_polygon_count() == fresh.get_polygon_count() and saved.vertices == fresh.vertices,
			"solid things have moved: run tools/bake_paths.gd again")


func test_rounds_can_be_walked() -> void:
	await _open()
	for who: String in ["Watchman", "Werewolf"]:
		var enemy := _enemy(who)
		check(enemy.beat.size() > 2, who + " should have a round")
		for stop in enemy.beat:
			var path := enemy.find_path(enemy.home + stop)
			check(not path.is_empty() and path[-1].distance_to(enemy.home + stop) < 0.6, "%s cannot reach %s" % [who, enemy.home + stop])


func test_nobody_notices_an_arrival_at_once() -> void:
	await _open()
	await seconds(5.0)
	for who: String in ["Watchman", "Werewolf"]:
		check(_enemy(who).mood == Enemy.CALM, "%s is %s" % [who, _enemy(who).mood])


func test_walk_their_rounds() -> void:
	await _open()
	_player.global_position = Vector3(20, 0.05, 26)
	var far := {"Watchman": 0.0, "Werewolf": 0.0}
	for i in 60 * 40:
		await frames(1)
		for who: String in far:
			far[who] = maxf(far[who], _enemy(who).global_position.distance_to(_enemy(who).home))
	for who: String in far:
		check(far[who] > 7.0, "%s only went %.1f m" % [who, far[who]])


func test_comes_around_a_log_pile() -> void:
	await _open()
	var watchman := _enemy("Watchman")
	watchman.global_position = Vector3(20, 0.05, 14)
	_player.global_position = Vector3(6, 0.05, 11)
	watchman.awareness.alert(_player.global_position)
	var took := 0.0
	for i in 60 * 14:
		await frames(1)
		watchman.awareness.level = 1.0  # as if told where to go
		watchman.awareness.last_known = _player.global_position
		watchman.awareness.lost_for = 0.0
		took += 1 / 60.0
		if watchman.gap_to(_player) < 2.0:
			break
	check(took < 13.0, "never got there, is at %s" % watchman.global_position)


func test_the_werewolf_stays_on_its_side() -> void:
	await _open()
	var werewolf := _enemy("Werewolf")
	werewolf.global_position = Vector3(0, 0.05, -12.5)
	_player.global_position = Vector3(0, 0.05, 5)
	for i in 60 * 12:
		await frames(1)
		werewolf.awareness.alert(_player.global_position)
	check(werewolf.global_position.y > -7.0 and werewolf.global_position.z < 1.5, "is at %s" % werewolf.global_position)
