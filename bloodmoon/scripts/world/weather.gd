class_name Weather
extends RefCounted
## What the sky is doing at any moment. Worked out from the time alone, so nothing has to be
## saved and the same night always has the same weather.

## Hours before it can turn.
const SPELL := 3.0
## Share of an hour it takes to turn.
const TURNS_IN := 0.7

enum Kind { CLEAR, FOG, RAIN, STORM }

## Set by tests and by nothing else.
static var forced := -1


static func kind_at(minutes: float) -> Kind:
	if forced >= 0:
		return forced as Kind
	if minutes < Clock.at(1, 1.0):
		return Kind.CLEAR  # the first night is as it was found
	var roll := absi(hash(int(minutes / (SPELL * 60.0)) * 7919 + 17)) % 100
	return Kind.CLEAR if roll < 50 else Kind.RAIN if roll < 68 else Kind.STORM if roll < 82 else Kind.FOG


## 0 to 1.
static func rain() -> float:
	return minf(_much(Kind.RAIN) + _much(Kind.STORM), 1.0)


## Rain with lightning in it.
static func storm() -> float:
	return _much(Kind.STORM)


static func fog() -> float:
	return _much(Kind.FOG)


## Eases from the last spell into this one.
static func _much(kind: Kind) -> float:
	var minutes := Chronicle.minutes
	var into := fmod(minutes, SPELL * 60.0) / 60.0
	var before := 1.0 if kind_at(minutes - SPELL * 60.0) == kind else 0.0
	var now := 1.0 if kind_at(minutes) == kind else 0.0
	return lerpf(before, now, smoothstep(0.0, TURNS_IN, into))


static func in_words() -> String:
	return "Storm" if storm() > 0.5 else "Rain" if rain() > 0.5 else "Fog" if fog() > 0.5 else "Clear"
