class_name Travel
extends RefCounted
## Takes the hunter from one map to another, keeping form and Instinct.
##
## A map marks where people arrive with Marker3D nodes in the "arrivals" group. The hunter
## faces the way the marker's blue arrow points away from, like any camera.

const ARRIVALS := &"arrivals"
## Stands for the place a map puts the hunter by itself.
const ITS_OWN := &"its own"
## Stands for where the Chronicle says the hunter was.
const REMEMBERED := &"remembered"

static var _arrive_at := &""
static var _form := 0
static var _instinct := Instinct.FULL
static var _health := Health.FULL
static var _driving := false
## Where the hunter came into the map they are in. Empty for its own starting place.
static var _came_by := &""


## The map the hunter is in, by its file's name.
static func here() -> String:
	var map := (Engine.get_main_loop() as SceneTree).current_scene
	return map.scene_file_path.get_file().get_basename() if map else ""


static func go(player: Player, map: String, arrive_at: StringName) -> void:
	_arrive_at = arrive_at
	_form = player.forms.find(player.form)
	_instinct = player.instinct.amount
	_health = player.health.amount
	_driving = player.state_name() == &"drive"
	LoadingScreen.open(player.get_tree(), map)


## Begins the current map again from where the hunter came in, whole and human.
static func again(player: Player) -> void:
	_arrive_at = _came_by if _came_by != &"" else ITS_OWN
	_form = 0
	_instinct = Instinct.FULL
	_health = Health.FULL
	_driving = false
	LoadingScreen.open(player.get_tree(), player.get_tree().current_scene.scene_file_path)


## Whoever drove into the map is still at the wheel.
static func _bring_car(player: Player) -> void:
	for car: Car in player.get_tree().get_nodes_in_group(Car.GROUP):
		car.put_at(player.global_position, player.facing)
		player.change_state(&"drive", car)


## Starts over from nothing.
static func begin(tree: SceneTree, map: String) -> void:
	Chronicle.reset()
	Radio.forget()
	Hud.list_controls()
	_arrive_at = &""
	_came_by = &""
	_driving = false
	LoadingScreen.open(tree, map)


## Carries on from the save. False if there is none that can be read.
static func carry_on(tree: SceneTree) -> bool:
	if not SaveFile.read() or not ResourceLoader.exists(Chronicle.map):
		return false
	Hud.list_controls()
	_arrive_at = REMEMBERED
	_driving = Chronicle.driving
	_form = 0
	_instinct = Chronicle.instinct
	_health = maxf(Chronicle.health, Health.FULL * 0.3)
	LoadingScreen.open(tree, Chronicle.map)
	return true


## Saves the game with the hunter where they are now. Does nothing outside real play, or
## while something is after them.
static func keep(player: Player) -> bool:
	var map := player.get_tree().current_scene
	if map == null or not map.is_ancestor_of(player) or player.is_hunted() or player.health.is_spent():
		return false
	Chronicle.map = map.scene_file_path
	Chronicle.position = player.global_position
	Chronicle.turned = player.view_yaw
	Chronicle.driving = player.state_name() == &"drive"
	if Chronicle.driving:
		Chronicle.turned = player.facing + PI  # which way the car points
	Chronicle.instinct = player.instinct.amount
	Chronicle.health = player.health.amount
	return SaveFile.write()


## Called by the hunter on appearing. True if they came from another map.
static func arrive(player: Player) -> bool:
	if _arrive_at == &"":
		_came_by = &""
		return false
	_came_by = _arrive_at if _arrive_at != ITS_OWN else &""
	if _arrive_at == REMEMBERED:
		player.global_position = Chronicle.position + Vector3.UP * 0.05
		player.rotation.y = Chronicle.turned
	for marker: Marker3D in player.get_tree().get_nodes_in_group(ARRIVALS):
		if marker.name == _arrive_at:
			player.global_position = marker.global_position
			player.rotation.y = marker.global_rotation.y
	_arrive_at = &""
	player.apply_form(player.forms[_form])
	player.instinct.amount = _instinct
	if _driving:
		_driving = false
		_bring_car.call_deferred(player)
	player.health.amount = _health
	return true
