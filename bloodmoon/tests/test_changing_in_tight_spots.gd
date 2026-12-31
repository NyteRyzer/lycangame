extends TestCase
## Changes between every pair of forms in the narrowest places of both maps. Whatever happens,
## the body never ends up inside a wall, through one, or far from where it was.

const ASHFORD := "res://scenes/locations/ashford_block.tscn"
const YARD := "res://scenes/locations/blackwood_yard.tscn"
const DEEPEST := 0.05
const FURTHEST := 1.3

var _player: Player
var _changed := 0


func _open(map: String) -> void:
	var level := (load(map) as PackedScene).instantiate()
	empty_of_enemies(level)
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


func _settle() -> void:
	for i in 240:
		await frames(1)
		if _player.is_free() and _player.is_on_floor():
			break
	await seconds(0.1)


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
			await _settle()
			var said := _player.request_form(_player.forms[to])
			check(said in [&"", &"cramped"], "%s, %d to %d: refused as %s" % [where, from, to, said])
			_changed += int(said == &"")
			await _settle()
			var label := "%s, %d to %d" % [where, from, to]
			check(_depth() < DEEPEST, "%s: %.2f m inside something" % [label, _depth()])
			var moved := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
			check(moved < FURTHEST, "%s: moved %.2f m" % [label, moved])
			check(absf(_player.global_position.y - at.y) < 0.3, "%s: height went from %.2f to %.2f" % [label, at.y, _player.global_position.y])


## Without this, a broken measurement would let everything else here pass.
func test_would_notice_a_body_in_a_wall() -> void:
	await _open(YARD)
	_player.set_physics_process(false)
	_player.global_position = Vector3(-6.0, 0.05, -18.0)
	await frames(2)
	near(_depth(), 0.0, 0.01, "in the open")
	_player.global_position = Vector3(-6.0, 0.05, -20.1)
	await frames(2)
	check(_depth() > 0.1, "in the mill wall, measured %.2f m" % _depth())


func test_in_ashford() -> void:
	await _open(ASHFORD)
	await _try("alley wall", Vector3(-9.6, 0.02, -8.0), PI * 0.5)
	await _try("storeroom door", Vector3(-5.7, 0.02, -17.0), PI * 0.5)
	await _try("alley crates", Vector3(-9.2, 0.02, -11.95), PI)
	await _try("on the crate", Vector3(-9.2, 0.97, -12.75), PI)
	await _try("scaffold edge", Vector3(-8.7, 0.02, -18.3), PI)
	check(_changed >= 25, "only %d of 30 changes went ahead" % _changed)


func test_in_the_yard() -> void:
	await _open(YARD)
	await _try("mill front", Vector3(0.0, 0.02, -19.5), PI)
	await _try("loft edge", Vector3(0.0, 3.92, -20.5), 0.0)
	await _try("office boards", Vector3(4.0, 3.92, -25.3), PI)
	await _try("office corner", Vector3(8.4, 3.92, -30.4), PI * 0.25)
	await _try("foot of the ramp", Vector3(10.5, -5.55, 3.0), PI * 0.5)
	await _try("ravine wall", Vector3(-12.0, -5.55, -9.6), PI)
	check(_changed >= 30, "only %d of 36 changes went ahead" % _changed)
