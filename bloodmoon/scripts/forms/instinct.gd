class_name Instinct
extends Node
## What changing form is paid with. Separate from infection and from control, which are not
## in the game yet.

signal changed

const FULL := 100.0

## Won back by each blow that lands.
@export var per_hit := 6.0
## Below this the meter warns that a turn back is coming.
@export var low := 18.0

var amount := FULL:
	set(value):
		value = clampf(value, 0.0, FULL)
		if value != amount:
			amount = value
			changed.emit()


func covers(cost: float) -> bool:
	return amount >= cost


func is_empty() -> bool:
	return amount <= 0.0


func is_low() -> bool:
	return amount <= low
