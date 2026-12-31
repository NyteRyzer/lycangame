extends TestCase
## Changes between every pair of forms in the narrowest places of both maps. Whatever happens,
## the body never ends up inside a wall, through one, or far from where it was.

const ASHFORD := "res://scenes/locations/ashford_block.tscn"
const YARD := "res://scenes/locations/blackwood_yard.tscn"
const DEEPEST := 0.05
const FURTHEST := 1.3

var _player: Player


func _open(map: String) -> void:
	var level := (load(map) as PackedScene).instantiate()
	add_child(level)
	_player = level.get_node("Player")
	_player.input_source = ScriptedInput.new()
	await seconds(0.4)


## How far the body is inside something solid.
func _depth() -> float:
	var deepest := 0.0
	var space := _player.get_world_3d().direct_space_state
	for shape: CollisionShape3D in _player.find_children("*", "CollisionShape3D", true, false):
		if shape.disabled:
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape.shape
		query.transform = shape.global_transform
		query.collision_mask = 1
		query.exclude = [_player.get_rid()]
		var points := space.collide_shape(query, 16)
		for i in range(0, points.size(), 2):
			deepest = maxf(deepest, points[i].distance_to(points[i + 1]))
	return deepest


func _try(where: String, at: Vector3, facing: float) -> void:
	for from in 3:
		for to in 3:
			if from == to:
				continue
			_player.apply_form(_player.forms[0])
			_player.global_position = at
			_player.velocity = Vector3.ZERO
			_player.facing = facing
			_player.change_state(&"ground")
			_player.instinct.amount = 100.0
			await seconds(0.1)
			if from > 0 and _player.request_form(_player.forms[from]) != &"":
				continue  # no room for the first form here, so nothing to change from
			await seconds(1.5)
			_player.request_form(_player.forms[to])
			await seconds(1.5)
			var label := "%s, %d to %d" % [where, from, to]
			check(_depth() < DEEPEST, "%s: %.2f m inside something" % [label, _depth()])
			var moved := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
			check(moved < FURTHEST, "%s: moved %.2f m" % [label, moved])
			check(absf(_player.global_position.y - at.y) < 0.3, "%s: height went from %.2f to %.2f" % [label, at.y, _player.global_position.y])


func test_in_ashford() -> void:
	await _open(ASHFORD)
	await _try("alley wall", Vector3(-9.6, 0.02, -8.0), PI * 0.5)
	await _try("storeroom door", Vector3(-5.7, 0.02, -17.0), PI * 0.5)
	await _try("alley crates", Vector3(-9.2, 0.02, -11.95), PI)
	await _try("on the crate", Vector3(-9.2, 0.97, -12.75), PI)
	await _try("scaffold edge", Vector3(-8.7, 0.02, -18.3), PI)


func test_in_the_yard() -> void:
	await _open(YARD)
	await _try("mill front", Vector3(0.0, 0.02, -19.5), PI)
	await _try("loft edge", Vector3(0.0, 3.92, -20.5), 0.0)
	await _try("office boards", Vector3(4.0, 3.92, -25.3), PI)
	await _try("office corner", Vector3(8.4, 3.92, -30.4), PI * 0.25)
	await _try("foot of the ramp", Vector3(10.5, -5.55, 3.0), PI * 0.5)
	await _try("ravine wall", Vector3(-12.0, -5.55, -9.6), PI)
