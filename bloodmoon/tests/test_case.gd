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
