class_name Travel
extends RefCounted
## Takes the hunter from one map to another, keeping form and Instinct.
##
## A map marks where people arrive with Marker3D nodes in the "arrivals" group. The hunter
## faces the way the marker's blue arrow points away from, like any camera.

const ARRIVALS := &"arrivals"

static var _arrive_at := &""
static var _form := 0
static var _instinct := Instinct.FULL


static func go(player: Player, map: String, arrive_at: StringName) -> void:
	_arrive_at = arrive_at
	_form = player.forms.find(player.form)
	_instinct = player.instinct.amount
	player.get_tree().change_scene_to_file(map)


## Called by the hunter on appearing. True if they came from another map.
static func arrive(player: Player) -> bool:
	if _arrive_at == &"":
		return false
	for marker: Marker3D in player.get_tree().get_nodes_in_group(ARRIVALS):
		if marker.name == _arrive_at:
			player.global_position = marker.global_position
			player.rotation.y = marker.global_rotation.y
	_arrive_at = &""
	player.apply_form(player.forms[_form])
	player.instinct.amount = _instinct
	return true
