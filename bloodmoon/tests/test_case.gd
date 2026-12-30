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
