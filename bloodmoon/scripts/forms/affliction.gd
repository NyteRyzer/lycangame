class_name Affliction
extends Node
## The hunter's hold on the beast. It wears down with pain and violence, faster the further
## the infection has gone, and comes back with rest. At nothing, the beast takes over until
## it has calmed down.
##
## How far the infection has gone and what is left of the hunter's humanity are separate, and
## only the story moves those.

signal lost
signal regained

const PER_BLOW_TAKEN := 5.0
## What is thrown by somebody who knows the words goes for the grip, not for the body.
const PER_HEX := 16.0
const PER_BLOW_THROWN := 1.6
const PER_SECOND_CHANGED := 0.22
const REST := 1.6
const CALMING := 7.0
## The beast lets go again from here.
const CALM_AT := 35.0
const LOW := 30.0
const WEARS: Array[float] = [1.0, 1.0, 1.45, 1.9]

var is_lost := false
var suppressed_for := 0.0

## Of the usual rest, on the nights it pulls hardest.
const FULL_MOON_REST := 0.25

@onready var _player: Player = owner


func _ready() -> void:
	var health := owner.get_node("Health") as Health
	health.struck.connect(func(blow: Blow, _staggered: bool) -> void: wear(PER_HEX if blow.kind == &"hex" else PER_BLOW_TAKEN * minf(blow.power, 3.0) * 0.6))


## Loses some of it. More when the infection is further along.
func wear(much: float) -> void:
	if suppressed_for > 0.0 or is_lost or is_cured():
		return
	Chronicle.control -= much * WEARS[Chronicle.infection] * _help()
	if Chronicle.control <= 0.0 and not Chronicle.knows(&"still_me"):
		is_lost = true
		lost.emit()


## What keeps it from wearing down as fast, multiplied together.
func _help() -> float:
	var out := 0.55 if Chronicle.knows(&"firm_hold") else 1.0
	if Conditions.met("today:slept_sound"):
		out *= 0.7
	return out * (0.75 if Chronicle.has_flag(&"red_thread") else 1.0)


func has_struck() -> void:
	if not _player.is_human():
		wear(PER_BLOW_THROWN)


func suppress(seconds: float) -> void:
	suppressed_for = maxf(suppressed_for, seconds)
	Chronicle.control = Instinct.FULL
	_let_go()


func is_suppressed() -> bool:
	return suppressed_for > 0.0


## Nothing to hold back any more.
func is_cured() -> bool:
	return Chronicle.has_flag(&"cured")


func _physics_process(delta: float) -> void:
	suppressed_for = maxf(suppressed_for - delta, 0.0)
	if is_cured():
		Chronicle.control = 100.0
		return
	if is_lost:
		Chronicle.control += CALMING * delta
		if Chronicle.control >= CALM_AT:
			_let_go()
	elif _player.is_human():
		if not _player.is_hunted():
			Chronicle.control += REST * delta * (FULL_MOON_REST if Clock.is_full_moon() else 1.0)
	elif _player.state_name() != &"change":
		wear(PER_SECOND_CHANGED * delta)


func _let_go() -> void:
	if is_lost:
		is_lost = false
		regained.emit()
