class_name Health
extends Node
## How much more a body can take, and whether a blow throws it off its feet.

signal changed
## Something landed. `staggered` when it was more than the body could stand up to.
signal struck(blow: Blow, staggered: bool)
## Nothing is left.
signal spent(blow: Blow)

const FULL := 10.0
## The strain of a blow is forgotten at this rate each second, so quick ones add up.
const STRAIN_FADES := 1.8
## After a stagger, another cannot happen for this long.
const STEADY_TIME := 1.5

@export var full := FULL
## Share of each blow that gets through.
@export var softness := 1.0
## Strain it takes to stagger. A punch is 1.
@export var footing := 2.0
## Won back every second, once nothing has landed for `quiet` seconds.
@export var healing := 0.0
@export var quiet := 4.0

var amount := FULL:
	set(value):
		value = clampf(value, 0.0, full)
		if value != amount:
			amount = value
			changed.emit()

var _strain := 0.0
var _steady_for := 0.0
var _quiet_for := 0.0


func _ready() -> void:
	amount = full


func is_spent() -> bool:
	return amount <= 0.0


func share() -> float:
	return amount / full


## `share` is how much of it gets through to this body, on top of its softness.
func take(blow: Blow, share_through := 1.0) -> void:
	if is_spent():
		return
	_quiet_for = 0.0
	_strain += blow.power * blow.weight
	amount -= blow.power * softness * share_through
	if is_spent():
		spent.emit(blow)
		return
	var staggered := _strain >= footing and _steady_for <= 0.0
	if staggered:
		_strain = 0.0
		_steady_for = STEADY_TIME
	struck.emit(blow, staggered)


func _physics_process(delta: float) -> void:
	_strain = maxf(_strain - STRAIN_FADES * delta, 0.0)
	_steady_for -= delta
	_quiet_for += delta
	if _quiet_for > quiet and healing > 0.0 and not is_spent():
		amount += healing * delta
