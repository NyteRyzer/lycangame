class_name Awareness
extends Node
## What an enemy has seen and heard of the hunter. The rest of it knows only what is here.

## Closer than this somebody is noticed from any side, or much closer if they are careful.
const TOUCH := 1.5
const TOUCH_CAREFUL := 0.85
## Sounds alone make it this sure, and no more.
const HEARSAY := 0.8
const FORGETS := 0.14

## 0 knows nothing, 1 is certain.
var level := 0.0
## Where the hunter was when last seen or heard. INF if never.
var last_known := Vector3.INF
var seen := false
## Seconds since the hunter was last seen or heard.
var lost_for := INF
var prey: Player

@onready var _enemy: Enemy = owner


## Certain, from being struck.
func alert(at: Vector3) -> void:
	level = 1.0
	last_known = at
	lost_for = 0.0


## A shot, or something else nobody could mistake.
func hear(at: Vector3) -> void:
	level = maxf(level, HEARSAY)
	last_known = at
	lost_for = 0.0


func forget() -> void:
	level = 0.0
	seen = false
	lost_for = INF


func update(delta: float) -> void:
	prey = get_tree().get_first_node_in_group(Player.GROUP) as Player
	lost_for += delta
	seen = false
	if prey == null or prey.health.is_spent():
		level = 0.0
		return
	var creature := _enemy.creature
	var away := _enemy.global_position.distance_to(prey.global_position)
	var reach := creature.sight * prey.showing() * lerpf(1.0, 1.5, Clock.daylight()) * (1.0 - 0.4 * Weather.fog())
	if _in_view(away, reach):
		seen = true
		level += delta / lerpf(0.2, creature.notice_time * 2.0, clampf(away / reach, 0.0, 1.0))
	var heard := away < prey.loudness() * creature.hearing * (1.0 - 0.3 * Weather.rain() - 0.2 * Weather.storm())
	if heard and level < HEARSAY:
		level = minf(level + delta * 1.4, HEARSAY)
	level = clampf(level, 0.0, 1.0)
	if seen or heard:
		last_known = prey.global_position
		lost_for = 0.0
	else:
		level = maxf(level - FORGETS * delta, 0.0)


func _in_view(away: float, reach: float) -> bool:
	if away > reach:
		return false
	var to := prey.global_position - _enemy.global_position
	to.y = 0.0
	var aside := rad_to_deg(_enemy.facing_direction().angle_to(to)) if to.length() > 0.01 else 0.0
	var touch := TOUCH if prey.horizontal_speed() > prey.form.walk_speed * 1.15 else TOUCH_CAREFUL
	return (away < touch or aside < _enemy.creature.sight_angle) and _enemy.can_see(prey)
