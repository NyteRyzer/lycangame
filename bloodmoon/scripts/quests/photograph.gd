class_name Photograph
extends Node3D
## Put one of these where a picture would show something. The hunter's camera finds it when it
## is close enough, in the frame and in sight.

signal taken

const GROUP := &"photographs"
## Half the frame, as a share of the half screen.
const FRAME := 0.68

## A clue the picture gives, and other Effects.
@export var clue := &""
@export var also := ""
@export var condition := ""
@export var from_within := 9.0
## Said when it has been taken.
@export_multiline var shows := ""


func _enter_tree() -> void:
	add_to_group(GROUP)


## Takes a picture. Returns what it caught, or nothing.
static func take(player: Player) -> Photograph:
	var hud := Hud.of(player)
	if hud:
		hud.flash()
	var view := player.camera.camera
	var best: Photograph = null
	var nearest := INF
	for subject: Photograph in player.get_tree().get_nodes_in_group(GROUP):
		if not subject.is_visible_in_tree() or subject.process_mode == Node.PROCESS_MODE_DISABLED or not Conditions.met(subject.condition):
			continue
		var away := subject.global_position.distance_to(player.global_position)
		if away > subject.from_within or away > nearest or not _in_frame(view, subject.global_position) or not player.can_see(subject):
			continue
		best = subject
		nearest = away
	if best:
		best.taken.emit()
		if best.shows and hud:
			hud.say(best.shows)
		if best.clue:
			Chronicle.add_clue(best.clue)
		Effects.apply(best.also)
	return best


static func _in_frame(view: Camera3D, point: Vector3) -> bool:
	var local := view.global_transform.affine_inverse() * point
	if local.z > -0.2:
		return false
	var half_height := tan(deg_to_rad(view.fov * 0.5))
	var size := view.get_viewport().get_visible_rect().size
	return absf(local.y / local.z) < half_height * FRAME and absf(local.x / local.z) < half_height * size.x / size.y * FRAME
