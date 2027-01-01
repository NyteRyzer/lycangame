class_name PoundState
extends PlayerState
## Everything close is struck and thrown back at once: both fists into the ground, or a howl.
## People who fear beasts run from it.

var _time := 0.0
var _done := false


static func can_start(player: Player) -> bool:
	return player.form.around != null


func enter(_data: Variant) -> void:
	_time = 0.0
	_done = false
	var blow := player.form.around
	player.instinct.amount -= player.form.around_cost
	player.animator.play_clip(blow.clip, 0.08, player.animator.length_of(blow.clip) / blow.time)


func update(delta: float) -> void:
	_time += delta
	var blow := player.form.around
	player.steer(Vector3.ZERO, player.form.deceleration, delta)
	player.fall(delta)
	player.move(delta)
	if not _done and _time >= blow.hit_from:
		_done = true
		_land(blow)
	if _time >= blow.time:
		player.change_state(&"ground")


func _land(blow: AttackConfig) -> void:
	player.pounded.emit()
	player.camera.shake(0.2)
	if player.burst_effect and player.form.throws:
		OneShot.play(player.burst_effect, player.get_parent(), player.global_position)
	for target in Sweep.around(player, &"hunter", player.global_position + Vector3.UP * blow.height, blow.reach):
		if not player.can_see(target):
			continue
		var away := target.global_position - player.global_position
		away.y = 0.0
		target.struck.emit(Blow.new(blow.power, away.normalized() if away.length() > 0.05 else Vector3.FORWARD, player, blow.weight))
		player.affliction.has_struck()
	for enemy: Enemy in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.global_position.distance_to(player.global_position) < player.form.frightens:
			enemy.take_fright(player.global_position)
