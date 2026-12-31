class_name Volume
extends RefCounted
## How loud the player wants it. Kept in the same file as the graphics.

const STEPS: Array[float] = [1.0, 0.75, 0.5, 0.25, 0.0]
const BUSES: Array[StringName] = [&"World", &"Music"]
const NAMES: Dictionary[StringName, String] = {&"World": "Sound", &"Music": "Music"}

static var _set: Dictionary[StringName, float] = {}


static func recall() -> void:
	var settings := ConfigFile.new()
	settings.load(Graphics.file)  # nothing saved yet is fine
	for bus in BUSES:
		_apply(bus, settings.get_value("volume", String(bus), 1.0))


## One step quieter, and from silence back to full.
static func turn(bus: StringName) -> void:
	_apply(bus, STEPS[(STEPS.find(of(bus)) + 1) % STEPS.size()])
	var settings := ConfigFile.new()
	settings.load(Graphics.file)
	settings.set_value("volume", String(bus), of(bus))
	settings.save(Graphics.file)


static func of(bus: StringName) -> float:
	return _set.get(bus, 1.0)


static func label(bus: StringName) -> String:
	return "%s: %s" % [NAMES[bus], "off" if of(bus) == 0.0 else "%d%%" % roundi(of(bus) * 100.0)]


static func _apply(bus: StringName, much: float) -> void:
	_set[bus] = much
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, much == 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(much * much, 0.0001)))
