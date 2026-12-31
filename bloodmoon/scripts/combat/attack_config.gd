class_name AttackConfig
extends Resource
## One blow: which clip shows it, when it lands, how far it reaches and how hard it hits.

## Name of the clip in the form's model.
@export var clip: StringName
## Seconds from start to finish. The clip is stretched to fit.
@export var time := 0.5
## The blow can land between these two times.
@export var hit_from := 0.18
@export var hit_until := 0.3
@export var power := 1.0

@export_group("Reach")
## The blow lands on anything from the body to this far ahead, this far off the ground, and
## this far to either side.
@export var reach := 0.9
@export var height := 1.2
@export var width := 0.6

@export_group("Movement")
## Metres carried forward by the blow.
@export var step := 0.7
## A leaping attack launches at these speeds, forward and up, and lasts until it lands.
@export var leap := Vector2.ZERO


func leaps() -> bool:
	return leap != Vector2.ZERO
