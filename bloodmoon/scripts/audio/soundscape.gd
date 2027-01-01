class_name Soundscape
extends Node
## What the map around the hunter sounds like: its air, its echo, what is underfoot, and which
## music fits what is going on. Each map's part is in data/soundscapes.txt.

const WORDS := "res://data/soundscapes.txt"
const FALLS := 5.0
## How long the fight goes on in the music after it is over.
const LINGERS := 5.0
const NEAR := 32.0
## The night's music plays this long, then leaves the night to itself.
const PLAYS := 118.0
const RESTS := 95.0

static var _now: Soundscape

var _map: Sections.Section
var _loops: Array[Loop] = []
var _road: Dictionary[Vector2i, StringName] = {}
var _fight_for := 0.0
var _watched_for := 0.0
var _since := 0.0
var _look_in := 0.0
var _rumble_in := 8.0
var _far_in := 0.0
var _duck := 0.0
var _heart_in := 0.0

@onready var _player: Player = owner


class Loop:
	extends RefCounted
	var speaker: AudioStreamPlayer
	var loud := 0.0
	var when := &"always"


func _ready() -> void:
	_now = self
	_read.call_deferred()


func _exit_tree() -> void:
	if _now == self:
		_now = null


## What feet land on here: stone, wood, earth, gravel or water.
static func ground_at(point: Vector3) -> String:
	if not is_instance_valid(_now) or _now._map == null:
		return "stone"
	return String(_now._road.get(Vector2i(floori(point.x), floori(point.z)), _now._map.field(&"ground", "stone")))


func _read() -> void:
	var map := _player.owner if _player.owner else _player.get_parent()
	for section in Sections.of(WORDS):
		if section.name == map.name:
			_map = section
	if _map == null:
		return
	for when: StringName in [&"always", &"night", &"day", &"rain"]:
		for each in _map.field(when).split(",", false):
			var words := each.strip_edges().split(" ", false)
			var loop := Loop.new()
			loop.when = when
			loop.loud = words[1].to_float()
			loop.speaker = Sounds.all_around(self, StringName(words[0]))
			_loops.append(loop)
	var room := _map.field(&"room", "0.1 0.04").split(" ", false)
	var echo := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Effects"), 0) as AudioEffectReverb
	echo.room_size = room[0].to_float()
	echo.wet = room[1].to_float()
	_far_in = Sounds.between(20.0, 60.0)
	_lay(map, "Roads/Road", &"stone")
	_lay(map, "Roads/Creek", &"water")


## Remembers which square metres a strip of road covers.
func _lay(map: Node, path: String, ground: StringName) -> void:
	var strip := map.get_node_or_null(path) as MeshInstance3D
	if strip == null:
		return
	var faces := strip.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		for a in 7:
			for b in 7 - a:
				var p := strip.global_transform * (faces[i] + (faces[i + 1] - faces[i]) * a / 6.0 + (faces[i + 2] - faces[i]) * b / 6.0)
				var square := Vector2i(floori(p.x), floori(p.z))
				if square not in _road:
					_road[square] = ground


func _process(delta: float) -> void:
	_since += delta
	_duck = move_toward(_duck, 1.0 if _is_listening() else 0.0, delta * 2.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Ambience"), 3.0 - 18.0 * _duck)
	for loop in _loops:
		var much := _share(loop.when)
		var level := move_toward(db_to_linear(loop.speaker.volume_db), db_to_linear(loop.loud) * much, delta * 0.12)
		loop.speaker.volume_db = linear_to_db(maxf(level, 0.0005))
	_beat(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_choose_music(0.2)
		_call_from_far(0.2)
		_rumble(0.2)


func _share(when: StringName) -> float:
	match when:
		&"night": return 1.0 if Conditions.met("night") else 0.0
		&"day": return 0.0 if Conditions.met("night") else 1.0
		&"rain": return Weather.rain()
	return 1.0


func _is_listening() -> bool:
	return is_instance_valid(_player) and _player.sense() != null and _player.sense().active and not _player.is_human()


## The hunter's own heart: when badly hurt, and when listening for others'.
func _beat(delta: float) -> void:
	_heart_in -= delta
	if _heart_in > 0.0 or not is_instance_valid(_player) or _player.health.is_spent():
		return
	var worry := clampf(1.0 - _player.health.share() / 0.4, 0.0, 1.0)
	if worry > 0.0 or _is_listening():
		_heart_in = lerpf(1.05, 0.62, worry)
		Sounds.here(get_tree(), &"heart", lerpf(-16.0, -5.0, worry), 1.0, &"Effects")


func _choose_music(delta: float) -> void:
	if not is_instance_valid(_player) or _map == null:
		return
	_fight_for -= delta
	_watched_for -= delta
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if enemy.is_down() or enemy.global_position.distance_to(_player.global_position) > NEAR:
			continue
		if enemy.is_hunting():
			if _fight_for <= 0.0 and Score.now() != &"music_fight":
				Sounds.here(get_tree(), &"noticed", -7.0, 1.0, &"Effects")
			_fight_for = LINGERS
		elif enemy.mood in [Enemy.CURIOUS, Enemy.SEARCHING]:
			_watched_for = LINGERS
	if _player.health.is_spent():
		Score.want(get_tree(), &"", -8.0, 0.8)
	elif _fight_for > 0.0:
		Score.want(get_tree(), &"music_fight", -9.0, 0.7)
	elif _watched_for > 0.0:
		Score.want(get_tree(), &"music_watched", -10.0, 1.6)
	elif _map.field(&"music") and Conditions.met(_map.field(&"music_when")) and fmod(_since, PLAYS + RESTS) < PLAYS and _player.state_name() != &"drive":
		Score.want(get_tree(), StringName(_map.field(&"music")), -13.0, 6.0)
	else:
		Score.want(get_tree(), &"", -8.0, 5.0)


## Every so often, something a long way away.
## Thunder, heard from under a roof. Outdoors it comes with its Lightning.
func _rumble(delta: float) -> void:
	if Weather.storm() < 0.5 or get_tree().get_first_node_in_group(Lightning.GROUP):
		return
	_rumble_in -= delta
	if _rumble_in <= 0.0:
		_rumble_in = Sounds.between(12.0, 40.0)
		Sounds.here(get_tree(), &"thunder_far", Sounds.between(-20.0, -12.0), 0.9, &"Ambience")


func _call_from_far(delta: float) -> void:
	_far_in -= delta
	if _far_in > 0.0 or _map == null or _map.field(&"far") == "":
		return
	_far_in = Sounds.between(70.0, 200.0)
	if Conditions.met("night"):
		Sounds.here(get_tree(), StringName(_map.field(&"far")), Sounds.between(-22.0, -14.0), Sounds.about(1.0, 0.1), &"Ambience")
