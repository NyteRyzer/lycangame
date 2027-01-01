class_name TestCase
extends Node
## Base for test files. Methods named test_* run one after another.

var failures: Array[String] = []
var checks: int = 0


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
			"%s (expected %.3f +/- %.3f, got %.3f)" % [message, expected, tolerance, actual])


## Waits for whole physics steps.
func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func seconds(time: float) -> void:
	await frames(ceili(time * Engine.physics_ticks_per_second))


const ScriptedInput := preload("res://tests/helpers/scripted_input.gd")

## Adds a solid box. Position is the centre of its base.
func add_box(size: Vector3, base: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = base + Vector3.UP * size.y * 0.5
	add_child(body)
	return body


func add_floor() -> StaticBody3D:
	return add_box(Vector3(80, 1, 80), Vector3(0, -1, 0))


## Adds the hunter with scripted controls, facing -Z, and lets it settle on the floor.
func add_player(at: Vector3 = Vector3.ZERO) -> Player:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	player.position = at + Vector3.UP * 0.02
	add_child(player)
	player.input_source = ScriptedInput.new()
	await frames(5)
	return player


## Presses and releases an action the way a real key does, so the HUD and the hunter both see it.
func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func add_hud() -> Hud:
	var hud: Hud = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	return hud


func add_scene(path: String, at: Vector3, turn_degrees: float = 0.0) -> Node3D:
	var node: Node3D = (load(path) as PackedScene).instantiate()
	node.position = at
	node.rotation_degrees.y = turn_degrees
	add_child(node)
	return node


## Takes whoever would attack out of a map, for tests about the place itself.
func empty_of_enemies(map: Node) -> void:
	for node in map.get_children():
		if node is Enemy:
			map.remove_child(node)
			node.queue_free()


## Listens to data/talk/<talk>.txt to its end, picking these answers in turn.
func talk_through(hud: Hud, talk: String, answers: Array[String] = []) -> void:
	var over := [false]
	(func() -> void:
		await Talk.from("res://data/talk/%s.txt" % talk).play(hud)
		over[0] = true).call()
	for i in 120:
		await frames(2)
		if over[0]:
			break
		var words := hud.choices().words() if hud.choices().visible else ([] as Array[String])
		if words.is_empty():
			await press(&"interact")
			continue
		var wanted: String = answers.pop_front() if answers else ""
		if not wanted in words:
			check(false, "%s should offer '%s', not only %s" % [talk, wanted, str(words)])
			hud.take_interruption()
			return
		for down in words.size():
			if words[hud.choices().picked] == wanted:
				break
			await press(&"move_back")
		await press(&"interact")
	check(over[0], "%s should come to an end" % talk)
	check(answers.is_empty(), "%s never asked for %s" % [talk, str(answers)])
