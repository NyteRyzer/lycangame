class_name CarSounds
extends Node
## Engine, tyres and knocks. Runs only while somebody is at the wheel.

const IDLE := 0.85
const FLAT_OUT := 2.35

var _engine: AudioStreamPlayer3D
var _tyres: AudioStreamPlayer3D
var _skid: AudioStreamPlayer3D
var _driven := false
var _revs := IDLE

@onready var _car: Car = owner


func _process(delta: float) -> void:
	var driven := _car.driver != null
	if driven != _driven:
		_driven = driven
		_get_in() if driven else _get_out()
	if not driven:
		return
	var fast := absf(_car.speed) / Car.TOP
	# Three gears: the engine climbs, drops back and climbs again.
	var gear := fmod(fast * 3.0, 1.0) if fast < 0.98 else 1.0
	_revs = lerpf(_revs, IDLE + (FLAT_OUT - IDLE) * (0.25 * fast + 0.75 * gear * clampf(fast * 6.0, 0.0, 1.0)), 1.0 - exp(-5.0 * delta))
	_engine.pitch_scale = _revs
	_engine.volume_db = lerpf(-14.0, -7.0, clampf(fast * 1.6, 0.0, 1.0))
	_tyres.volume_db = linear_to_db(maxf(fast * 0.5, 0.001))
	_tyres.pitch_scale = 0.7 + fast * 0.6
	var slipping := _car.is_braking_hard() or absf(_car.steer) * fast > 0.12
	_skid.volume_db = move_toward(_skid.volume_db, -10.0 if slipping else -60.0, delta * 160.0)


func _get_in() -> void:
	Sounds.at(_car, &"car_door", -6.0)
	Sounds.from(_car, &"ignition", -6.0)
	_revs = IDLE
	_engine = Sounds.going_on(_car, &"engine", -30.0, 70.0)
	_tyres = Sounds.going_on(_car, &"tyres", -60.0, 50.0)
	_skid = Sounds.going_on(_car, &"skid", -60.0, 60.0)


func _get_out() -> void:
	Sounds.at(_car, &"car_door", -6.0)
	for speaker: Node in [_engine, _tyres, _skid]:
		speaker.queue_free()
