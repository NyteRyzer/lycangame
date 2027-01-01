class_name AimState
extends PlayerState
## Aiming something held in the hand: the revolver, or the camera. Slow on the feet, looking
## where the view looks, until the button is let go.

const WALK := 1.3
const BETWEEN_SHOTS := 0.55
const BETWEEN_PICTURES := 1.1
const RANGE := 45.0
const DAMAGE := 3.0
const BETWEEN_BLASTS := 0.95
const SHOT := 9
const SHOT_RANGE := 22.0
const SHOT_SPREAD := 0.075
const SHOT_DAMAGE := 0.95

## How close the brighter lens can be looked into.
const DAZZLES := 6.0

var _wait := 0.0
var _unsteady := 0.0


static func can_start(player: Player) -> bool:
	return player.is_human() and player.toolbelt.is_aimed() and player.is_on_floor() and not player.is_low()


func enter(_data: Variant) -> void:
	_wait = 0.25
	_unsteady = 0.6
	player.camera.aiming = true
	player.show_tool(player.toolbelt.current())


func exit() -> void:
	player.camera.aiming = false
	player.show_tool(&"")
	var hud := Hud.of(player)
	if hud:
		hud.show_sight(false)


func update(delta: float) -> void:
	_wait -= delta
	var speed := player.horizontal_speed()
	_unsteady = move_toward(_unsteady, clampf(speed / WALK, 0.0, 1.0) * 0.5, delta * 2.4)
	player.steer(player.wish() * WALK, player.form.acceleration, delta)
	player.facing = lerp_angle(player.facing, player.view_yaw + PI, 1.0 - exp(-18.0 * delta))
	player.fall(delta) if not player.is_on_floor() else null
	player.move(delta)
	player.animator.show_locomotion(player.horizontal_speed())
	var camera := player.toolbelt.current() == &"camera"
	var hud := Hud.of(player)
	if hud:
		hud.show_sight(true, camera, _unsteady)
	if player.intent.attack and _wait <= 0.0:
		if camera:
			_wait = BETWEEN_PICTURES
			player.picture_taken.emit(Photograph.take(player))
			dazzle(player)
		elif player.toolbelt.current() == &"shotgun":
			_blast()
		else:
			_shoot()
	if not player.intent.aim or not can_start(player):
		player.change_state(&"ground")


## A brighter flash than a camera should have: whoever is close in front loses their balance.
static func dazzle(player: Player) -> void:
	if not Chronicle.has_flag(&"bright_lens"):
		return
	for enemy: Enemy in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var to := enemy.global_position - player.global_position
		if to.length() < DAZZLES and player.facing_direction().angle_to(Vector3(to.x, 0, to.z)) < 0.9 and player.can_see(enemy.hittable()):
			enemy.lose_balance(1.6)


func _shoot() -> void:
	_wait = BETWEEN_SHOTS
	var silver := Chronicle.count(&"silver_rounds") > 0
	if player.toolbelt.rounds() == 0:
		player.clicked_empty.emit()
		if Hud.of(player):
			Hud.of(player).say("No rounds left")
		return
	Chronicle.give(&"silver_rounds" if silver else &"rounds", -1)
	var from := player.camera.camera.global_position
	var astray := _unsteady * (0.018 if Chronicle.has_flag(&"long_barrel") else 0.035)
	var way := (-player.camera.camera.global_basis.z).rotated(Vector3.UP, randf_range(-astray, astray))
	_unsteady = 1.0
	player.camera.shake(0.07)
	player.shot.emit(player.global_position)
	var hit := _along(from, way, RANGE)
	if hit.is_empty():
		return
	var target := hit.collider as Hittable
	if target and target.side != &"hunter":
		target.struck.emit(Blow.new(DAMAGE * _skill(), Vector3(way.x, 0, way.z).normalized(), player, 0.7, &"silver" if silver else &"lead"))
	elif player.hit_effect:
		OneShot.play(player.hit_effect, player.get_parent(), hit.position)


## Iron, and a great deal of it, close by.
func _blast() -> void:
	_wait = BETWEEN_BLASTS
	if Chronicle.count(&"shells") == 0:
		player.clicked_empty.emit()
		if Hud.of(player):
			Hud.of(player).say("No shells left")
		return
	Chronicle.give(&"shells", -1)
	var from := player.camera.camera.global_position
	var view := player.camera.camera.global_basis
	_unsteady = 1.0
	player.camera.shake(0.16)
	player.shot.emit(player.global_position)
	var spread := SHOT_SPREAD * (0.6 if Chronicle.has_flag(&"long_barrel") else 1.0)
	var struck: Dictionary[Hittable, float] = {}
	for i in SHOT:
		var out := sqrt(float(i) / SHOT) * spread
		var way := (view * Vector3(cos(i * 2.4) * out, sin(i * 2.4) * out, -1.0)).normalized()
		var hit := _along(from, way, SHOT_RANGE)
		if hit.is_empty():
			continue
		var target := hit.collider as Hittable
		if target and target.side != &"hunter":
			struck[target] = struck.get(target, 0.0) + SHOT_DAMAGE * _skill() * clampf(1.4 - (hit.position as Vector3).distance_to(player.global_position) / 14.0, 0.25, 1.0)
		elif player.hit_effect and i % 3 == 0:
			OneShot.play(player.hit_effect, player.get_parent(), hit.position)
	var push := -Vector3(view.z.x, 0, view.z.z).normalized()
	for target in struck:
		target.struck.emit(Blow.new(struck[target], push, player, 1.0, &"iron"))


func _skill() -> float:
	return 1.33 if Chronicle.knows(&"steady_hand") else 1.0


func _along(from: Vector3, way: Vector3, far: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * far, Sweep.WORLD | Sweep.HITTABLE)
	query.collide_with_areas = true
	query.exclude = [player.get_rid(), player.hittable().get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(query)
