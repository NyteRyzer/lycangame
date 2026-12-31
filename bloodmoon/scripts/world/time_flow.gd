class_name TimeFlow
extends RefCounted
## Slows time for whoever asks. The slowest wish counts, and time runs normally again once
## everybody has let go.

static var _wishes: Dictionary[StringName, float] = {}


static func slow(who: StringName, speed: float) -> void:
	_wishes[who] = speed
	_settle()


static func let_go(who: StringName) -> void:
	_wishes.erase(who)
	_settle()


static func _settle() -> void:
	var speed := 1.0
	for who in _wishes:
		speed = minf(speed, _wishes[who])
	Engine.time_scale = speed
