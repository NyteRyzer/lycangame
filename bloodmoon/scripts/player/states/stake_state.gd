class_name StakeState
extends PlayerState
## Down on one knee over something that would otherwise get up again.

const TIME := 1.25
const LANDS := 0.55
const REACH := 2.6
## How far to one side it kneels.
const BESIDE := 0.5

var _time := 0.0
var _under: Enemy
var _done := false


## Somebody lying close by whom a stake would finish.
static func beside(player: Player) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var away := enemy.global_position.distance_to(player.global_position)
		if away < REACH and enemy.would_be_finished_by(&"wood") and (best == null or away < best.global_position.distance_to(player.global_position)):
			best = enemy
	return best


func enter(whom: Variant) -> void:
	_under = whom
	_time = 0.0
	_done = false
	player.velocity = Vector3.ZERO
	player.animator.play(&"stake", 0.1, player.animator.clip_length(&"stake") / TIME)
	player.show_tool(&"stake")


func exit() -> void:
	player.show_tool(&"")


func update(delta: float) -> void:
	_time += delta
	var heart := _under.lying_chest() if is_instance_valid(_under) else player.global_position + player.facing_direction()
	var to := heart - player.global_position
	to.y = 0.0
	if not _done:
		player.facing = lerp_angle(player.facing, atan2(to.x, to.z), 1.0 - exp(-16.0 * delta))
	var go := (to.length() - BESIDE) * 9.0 if _time < LANDS else 0.0
	player.velocity = Vector3(0, player.velocity.y, 0) + to.normalized() * clampf(go, -3.0, 5.0)
	player.fall(delta)
	player.move(delta)
	if not _done and _time >= LANDS:
		_done = true
		player.show_tool(&"")
		player.camera.shake(0.15)
		if is_instance_valid(_under):
			Chronicle.give(&"stake", -1)
			_under.finish(&"wood")
	if _time >= TIME:
		player.change_state(&"ground")
