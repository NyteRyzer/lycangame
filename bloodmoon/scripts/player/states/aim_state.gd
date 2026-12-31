class_name AimState
extends PlayerState
## Aiming something held in the hand: the revolver, or the camera. Slow on the feet, looking
## where the view looks, until the button is let go.

const WALK := 1.3
const BETWEEN_SHOTS := 0.55
const BETWEEN_PICTURES := 1.1
const RANGE := 45.0
const DAMAGE := 3.0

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
		else:
			_shoot()
	if not player.intent.aim or not can_start(player):
		player.change_state(&"ground")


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
	var astray := _unsteady * 0.035
	var way := (-player.camera.camera.global_basis.z).rotated(Vector3.UP, randf_range(-astray, astray))
	_unsteady = 1.0
	player.camera.shake(0.07)
	player.shot.emit(player.global_position)
	var query := PhysicsRayQueryParameters3D.create(from, from + way * RANGE, Sweep.WORLD | Sweep.HITTABLE)
	query.collide_with_areas = true
	query.exclude = [player.get_rid(), player.hittable().get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target := hit.collider as Hittable
	if target and target.side != &"hunter":
		var power := DAMAGE * (1.33 if Chronicle.knows(&"steady_hand") else 1.0)
		target.struck.emit(Blow.new(power, Vector3(way.x, 0, way.z).normalized(), player, 0.7, &"silver" if silver else &"lead"))
	elif player.hit_effect:
		OneShot.play(player.hit_effect, player.get_parent(), hit.position)
