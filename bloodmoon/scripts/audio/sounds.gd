class_name Sounds
extends RefCounted
## Plays the game's sounds by name. A name is a file in assets/sounds without its ending. When
## there are several takes (step_wood_1, step_wood_2) one is picked, never the same twice over.
##
## The buses are World (Effects, Ambience and Screen go into it) and Music.

const FOLDER := "res://assets/sounds/"
## Past this many at once nobody could tell them apart.
const AT_ONCE := 36
## Repeated this soon a sound is only noise, in thousandths of a second.
const APART := 35

## How often each has been played. Tests look here.
static var played: Dictionary[StringName, int] = {}

static var _takes: Dictionary[StringName, Array] = {}
static var _last: Dictionary[StringName, int] = {}
static var _when: Dictionary[StringName, int] = {}
static var _going := 0
## Its own dice, so that a sound never changes what happens in the game.
static var _dice := RandomNumberGenerator.new()


## At a spot in the world, where it stays. `reach` is how far off it can still be heard.
static func at(node: Node3D, name: StringName, loud := 0.0, reach := 40.0, pitch := 1.0) -> void:
	if name == &"" or node == null or not node.is_inside_tree() or not _may(name):
		return
	var speaker := _speaker(name, loud, reach, pitch)
	speaker.finished.connect(speaker.queue_free)
	speaker.position = node.global_position + Vector3.UP * 0.8
	_put(node.get_tree(), speaker)


## Coming from something, and moving along with it.
static func from(node: Node3D, name: StringName, loud := 0.0, reach := 45.0, pitch := 1.0, up := 1.2) -> void:
	if name == &"" or node == null or not node.is_inside_tree() or not _may(name):
		return
	var speaker := _speaker(name, loud, reach, pitch)
	speaker.finished.connect(speaker.queue_free)
	speaker.position = Vector3.UP * up
	node.add_child(speaker)


## In the hunter's own head, or on the screen.
static func here(tree: SceneTree, name: StringName, loud := 0.0, pitch := 1.0, bus := &"Screen") -> void:
	if name == &"" or tree == null or not _may(name):
		return
	var speaker := AudioStreamPlayer.new()
	speaker.stream = take(name)
	speaker.volume_db = loud
	speaker.pitch_scale = pitch
	speaker.bus = bus
	speaker.autoplay = true
	speaker.process_mode = Node.PROCESS_MODE_ALWAYS
	speaker.finished.connect(speaker.queue_free)
	_count(speaker)
	_put(tree, speaker)


## Something that goes on and on, held by whoever asks for it.
static func going_on(node: Node3D, name: StringName, loud := 0.0, reach := 30.0) -> AudioStreamPlayer3D:
	var speaker := _speaker(name, loud, reach, 1.0)
	speaker.stream = looped(name)
	node.add_child(speaker)
	return speaker


## The same, but everywhere at once.
static func all_around(node: Node, name: StringName, loud := -60.0, bus := &"Ambience") -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = looped(name)
	speaker.volume_db = loud
	speaker.bus = bus
	speaker.autoplay = true
	node.add_child(speaker)
	return speaker


## Any of the takes but the last one.
static func take(name: StringName) -> AudioStream:
	var all := takes(name)
	if all.is_empty():
		push_error("There is no sound called %s" % name)
		return null
	var which := _dice.randi() % all.size()
	if all.size() > 1 and which == _last.get(name, -1):
		which = (which + 1) % all.size()
	_last[name] = which
	return all[which]


static func takes(name: StringName) -> Array:
	if name not in _takes:
		var all: Array[AudioStream] = []
		for ending: String in [".wav", ".ogg"]:
			if ResourceLoader.exists(FOLDER + name + ending):
				all.append(load(FOLDER + name + ending))
			var number := 1
			while ResourceLoader.exists("%s%s_%d%s" % [FOLDER, name, number, ending]):
				all.append(load("%s%s_%d%s" % [FOLDER, name, number, ending]))
				number += 1
		_takes[name] = all
	return _takes[name]


## Reads every sound there is, so that none has to be fetched in the middle of a fight.
static func get_ready() -> void:
	var ending := RegEx.create_from_string("(_\\d+)?\\.\\w+$")
	for file in ResourceLoader.list_directory(FOLDER):
		takes(StringName(ending.sub(file, "")))


static func looped(name: StringName) -> AudioStream:
	var stream := take(name)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream


## A little higher or lower each time.
static func about(pitch := 1.0, much := 0.06) -> float:
	return pitch * _dice.randf_range(1.0 - much, 1.0 + much)


static func chance(share: float) -> bool:
	return _dice.randf() < share


static func between(low: float, high: float) -> float:
	return _dice.randf_range(low, high)


## A small sound as each button is reached and pressed.
static func on_buttons(root: Node) -> void:
	var tree := root.get_tree()  # pressing one may take it out of the tree
	for button: Button in root.find_children("*", "Button", true, false):
		button.focus_entered.connect(func() -> void: here(tree, &"tick"))
		button.pressed.connect(func() -> void: here(tree, &"choose"))


static func _speaker(name: StringName, loud: float, reach: float, pitch: float) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = take(name)
	speaker.volume_db = loud
	speaker.pitch_scale = pitch
	speaker.max_distance = reach
	speaker.unit_size = maxf(reach * 0.14, 2.0)
	speaker.max_db = 0.0
	speaker.bus = &"Effects"
	speaker.autoplay = true
	_count(speaker)
	return speaker


static func _may(name: StringName) -> bool:
	played[name] = played.get(name, 0) + 1
	var now := Time.get_ticks_msec()
	if _going >= AT_ONCE or now - _when.get(name, -APART) < APART:
		return false
	_when[name] = now
	return true


static func _count(speaker: Node) -> void:
	_going += 1
	speaker.tree_exited.connect(func() -> void: _going -= 1, CONNECT_ONE_SHOT)


## Kept apart from the maps, so that a door is still heard closing behind.
static func _put(tree: SceneTree, speaker: Node) -> void:
	tree.root.add_child.call_deferred(speaker)
