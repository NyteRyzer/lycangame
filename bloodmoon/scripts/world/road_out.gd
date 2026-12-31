class_name RoadOut
extends Area3D
## Where a road leaves the map. Walking or driving into it goes on to the next one.

@export_file("*.tscn") var destination: String
@export var arrive_at: StringName
## Nobody goes this way until this holds.
@export var condition := ""
@export var shut := "Not that way. Not yet"

var _told_ago := 100.0


func _init() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false


## Looks for the hunter by itself, because at the wheel their body is not in the physics world.
func _physics_process(delta: float) -> void:
	_told_ago += delta
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null or not _holds(player.global_position):
		return
	if not Conditions.met(condition):
		if _told_ago > 5.0 and Hud.of(self):
			_told_ago = 0.0
			Hud.of(self).say(shut)
		return
	if player.state_name() not in [&"ground", &"air", &"drive", &"slide"]:
		return
	set_physics_process(false)
	var driving := player.state_name() == &"drive"
	if not driving:
		player.begin_busy(&"idle")
	await Hud.of(self).fade_out()
	Travel.go(player, destination, arrive_at)


func _holds(point: Vector3) -> bool:
	for child in get_children():
		var part := child as CollisionShape3D
		if part and part.shape is BoxShape3D:
			var here := part.global_transform.affine_inverse() * point
			if AABB(-(part.shape as BoxShape3D).size * 0.5, (part.shape as BoxShape3D).size).has_point(here):
				return true
	return false
