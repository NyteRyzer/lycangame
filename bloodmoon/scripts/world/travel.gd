class_name Travel
extends RefCounted
## Takes the hunter from one map to another, keeping form and Instinct.
##
## A map marks where people arrive with Marker3D nodes in the "arrivals" group. The hunter
## faces the way the marker's blue arrow points away from, like any camera.

const ARRIVALS := &"arrivals"
## Stands for the place a map puts the hunter by itself.
const ITS_OWN := &"its own"

static var _arrive_at := &""
static var _form := 0
static var _instinct := Instinct.FULL
static var _health := Health.FULL
## Where the hunter came into the map they are in. Empty for its own starting place.
static var _came_by := &""


static func go(player: Player, map: String, arrive_at: StringName) -> void:
	_arrive_at = arrive_at
	_form = player.forms.find(player.form)
	_instinct = player.instinct.amount
	_health = player.health.amount
	player.get_tree().change_scene_to_file(map)


## Begins the current map again from where the hunter came in, whole and human.
static func again(player: Player) -> void:
	_arrive_at = _came_by if _came_by != &"" else ITS_OWN
	_form = 0
	_instinct = Instinct.FULL
	_health = Health.FULL
	player.get_tree().change_scene_to_file(player.get_tree().current_scene.scene_file_path)


## Called by the hunter on appearing. True if they came from another map.
static func arrive(player: Player) -> bool:
	if _arrive_at == &"":
		_came_by = &""
		return false
	_came_by = _arrive_at if _arrive_at != ITS_OWN else &""
	for marker: Marker3D in player.get_tree().get_nodes_in_group(ARRIVALS):
		if marker.name == _arrive_at:
			player.global_position = marker.global_position
			player.rotation.y = marker.global_rotation.y
	_arrive_at = &""
	player.apply_form(player.forms[_form])
	player.instinct.amount = _instinct
	player.health.amount = _health
	return true
