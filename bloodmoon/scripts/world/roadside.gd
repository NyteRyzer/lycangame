class_name Roadside
extends RefCounted
## What stands on the county road, one thing a night. Worked out from the date, like the weather,
## and asked about with `road:driver` in Conditions.

## Each thing, and the flag that says it is over for good. Without one it comes again.
const THINGS: Dictionary[StringName, StringName] = {
	&"hitcher": &"hitcher_gone",
	&"driver": &"driver_gone",
	&"feeding": &"",
	&"empty_car": &"empty_car_over",
	&"roadblock": &"",
}
const AGAIN: Array[StringName] = [&"feeding", &"roadblock"]


static func tonight() -> StringName:
	var night := maxi(Clock.night(), 0)
	var thing: StringName = THINGS.keys()[night % THINGS.size()]
	return AGAIN[night % AGAIN.size()] if Chronicle.has_flag(THINGS[thing]) else thing
