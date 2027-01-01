class_name Clock
extends RefCounted
## The time and date in the game, and what sun and moon make of them.
##
## Days count from Thursday, November 2, 2006. The moon was really full on November 5.

const DAY := 24.0 * 60.0
## The first evening.
const START := 21.0 * 60.0 + 10.0
const SUNRISE := 7.0
const SUNSET := 17.0
## Nights belong to the evening they began on.
const FULL_MOON_NIGHT := 3.0
const MOON_CYCLE := 29.53
## Game minutes for each real second.
const PACE := 1.0
const WEEKDAYS: Array[String] = ["Thursday", "Friday", "Saturday", "Sunday", "Monday", "Tuesday", "Wednesday"]


## Minutes for an hour of a day, where day 0 is November 2.
static func at(which_day: int, hours: float) -> float:
	return which_day * DAY + hours * 60.0


static func day() -> int:
	return int(Chronicle.minutes / DAY)


## Counts nights the way people do: one belongs to the day it began on, and lasts until noon.
static func night() -> int:
	return floori((Chronicle.minutes - 12.0 * 60.0) / DAY)


## 0.0 to 24.0.
static func hours() -> float:
	return fmod(Chronicle.minutes, DAY) / 60.0


static func hour() -> int:
	return int(hours() + 0.0001)


static func is_day() -> bool:
	return hours() >= SUNRISE and hours() < SUNSET


static func is_night() -> bool:
	return not is_day()


## 0 at night, 1 in full day, in between at either end of it.
static func daylight() -> float:
	return smoothstep(SUNRISE - 0.8, SUNRISE + 1.0, hours()) * (1.0 - smoothstep(SUNSET - 0.6, SUNSET + 1.0, hours()))


## How far from the nearest full moon this night is, in days.
static func nights_from_full() -> float:
	var night := (Chronicle.minutes - 12.0 * 60.0) / DAY  # noon to noon
	var since := fposmod(floorf(night) - FULL_MOON_NIGHT + MOON_CYCLE * 0.5, MOON_CYCLE) - MOON_CYCLE * 0.5
	return absf(since)


static func is_full_moon() -> bool:
	return is_night() and nights_from_full() < 0.75


static func date_text() -> String:
	var date := Time.get_datetime_dict_from_unix_time(1162425600 + day() * 86400)  # November 2, 2006
	var months: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return "%s, %s %d" % [WEEKDAYS[day() % 7], months[(date.month as int) - 1], date.day]


static func time_text() -> String:
	var minute := int(fmod(Chronicle.minutes, 60.0))
	var noon_based := hour() % 12
	return "%d:%02d %s" % [12 if noon_based == 0 else noon_based, minute, "a.m." if hour() < 12 else "p.m."]


## Lets this many real seconds go by. Tells everybody when the hour strikes.
static func tick(seconds: float) -> void:
	var before := int(Chronicle.minutes / 60.0)
	Chronicle.minutes += seconds * PACE
	if int(Chronicle.minutes / 60.0) != before:
		Chronicle.news.changed.emit()


static func pass_hours(count: float) -> void:
	Chronicle.minutes += count * 60.0
	Chronicle.news.changed.emit()


## Sleeps until the next time it is this hour.
static func sleep_until(wanted: float) -> void:
	var wait := wanted - hours()
	pass_hours(wait if wait > 0.01 else wait + 24.0)


static func sleep_to_full_moon() -> void:
	sleep_until(20.0)
	for i in 40:
		if is_full_moon():
			return
		pass_hours(24.0)
