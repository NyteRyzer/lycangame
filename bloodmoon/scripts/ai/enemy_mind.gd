class_name EnemyMind
extends Node
## Decides what an enemy does, from what it has noticed and how it is doing.

const WONDERS_AT := 0.35
## Out of sight this long, the hunter is no longer being fought but looked for.
const LOSES_AFTER := 1.0
const SEARCH_TIME := 11.0
const SEARCH_WIDTH := 5.0
const FLEE_TIME := 9.0

var _time := 0.0
var _stop := 0
var _rest := 0.0
var _leap_rest := 0.0
var _next := 0
var _in_a_row := 0
var _around := 1.0
var _turn_in := 0.0
var _spot := Vector3.INF
var _linger := 0.0
var _blink_in := 1.5

@onready var _enemy: Enemy = owner
@onready var _knows: Awareness = $"../Awareness"


func update(delta: float) -> void:
	_time += delta
	_leap_rest -= delta
	_change_mood()
	match _enemy.mood:
		Enemy.CALM:
			_walk_beat(delta)
		Enemy.CURIOUS:
			_go_and_look(delta)
		Enemy.HUNTING:
			_hunt(delta)
		Enemy.SEARCHING:
			_search(delta)
		Enemy.FLEEING:
			_flee()


## A strike has ended.
func has_struck(attack: AttackConfig, landed: bool) -> void:
	if attack == _enemy.form.running_attack:
		_leap_rest = _enemy.creature.leap_rest
		_begin_rest()
		return
	_next = (_next + 1) % _enemy.form.attacks.size()
	_in_a_row += 1
	if _in_a_row >= _enemy.creature.combo:
		_begin_rest()
		if not landed:
			_rest *= 0.8


## Struck back at sooner than it would have been.
func was_struck() -> void:
	_rest = minf(_rest, 0.7)


## Away from here, whatever it was doing.
func run() -> void:
	_enter(Enemy.FLEEING)


func _begin_rest() -> void:
	_in_a_row = 0
	_rest = randf_range(_enemy.creature.rest.x, _enemy.creature.rest.y)
	if _is_wary():
		_rest *= 1.5
	if _enemy.health.share() < _enemy.creature.rages_below:
		_rest *= 0.45


func _enter(mood: StringName) -> void:
	_enemy.mood = mood
	_time = 0.0
	_spot = Vector3.INF
	_linger = 0.0


func _change_mood() -> void:
	var prey := _knows.prey
	if prey == null or prey.health.is_spent():
		if _enemy.mood != Enemy.CALM:
			_knows.forget()
			_enter(Enemy.CALM)
		return
	if _enemy.mood == Enemy.FLEEING:
		if _time > FLEE_TIME and not _knows.seen:
			_knows.forget()
			_enter(Enemy.CALM)
		return
	if _knows.level >= 1.0 and _knows.lost_for < LOSES_AFTER:
		if _is_beaten_back():
			_enter(Enemy.FLEEING)
		elif _enemy.mood != Enemy.HUNTING:
			_enter(Enemy.HUNTING)
			_rest = 0.35  # a moment to take it in
	elif _enemy.mood == Enemy.HUNTING and _knows.lost_for > LOSES_AFTER:
		if _enemy.has_reached(_knows.last_known, 1.0) or _time > 4.0 and (_enemy.is_blocked() or _knows.lost_for > 7.0):
			_enter(Enemy.SEARCHING)
	elif _enemy.mood == Enemy.CALM and _knows.level >= WONDERS_AT:
		_enter(Enemy.CURIOUS)


func _is_wary() -> bool:
	return _enemy.creature.fears_beasts and _knows.prey != null and not _knows.prey.is_human()


func _is_beaten_back() -> bool:
	return _is_wary() and _enemy.health.share() < _enemy.creature.runs_below


# ------------------------------------------------------------------ moods

func _walk_beat(delta: float) -> void:
	var stops := _enemy.beat
	var spot := _enemy.home + (stops[_stop % stops.size()] if stops else Vector3.ZERO)
	if not _enemy.has_reached(spot) and not _enemy.is_blocked():
		_enemy.go_to(spot, _enemy.form.walk_speed)
		_linger = 0.0
		if _time > 6.0 and not _enemy.can_reach(spot):
			_time = 0.0
			if _knows.prey == null or _enemy.global_position.distance_to(_knows.prey.global_position) > 12.0:
				_enemy.go_home_at_once()  # fell somewhere it cannot walk out of, and nobody is looking
		return
	_linger += delta
	if stops.is_empty():
		_enemy.look_at_point(_enemy.global_position + Vector3(sin(_enemy.home_facing), 0, cos(_enemy.home_facing)))
	elif _linger > 2.5 + 1.7 * (_stop % 3):
		_stop += 1
		_linger = 0.0
		_time = 0.0


func _go_and_look(delta: float) -> void:
	if _knows.level >= WONDERS_AT and _knows.lost_for < 0.2:
		_spot = _knows.last_known
	elif _spot == Vector3.INF:
		_spot = _knows.last_known
	if _time < 0.8 or _enemy.has_reached(_spot, 1.4) or _enemy.is_blocked():
		_enemy.look_at_point(_spot if _time < 0.8 else _enemy.global_position + _glance())
		_linger += delta
	else:
		_enemy.go_to(_spot, _enemy.form.walk_speed * 1.25)
	if _linger > 4.0 or _time > 20.0:
		_knows.forget()
		_enter(Enemy.CALM)


func _hunt(delta: float) -> void:
	var prey := _knows.prey
	var form := _enemy.form
	if not _knows.seen:
		_enemy.go_to(_knows.last_known, form.sprint_speed)
		return
	var gap := _enemy.gap_to(prey)
	_enemy.look_at_point(prey.global_position)
	_blink_in -= delta
	if _enemy.creature.blinks_every > 0.0 and _blink_in <= 0.0 and gap > 2.5:
		_blink_in = _enemy.creature.blinks_every * randf_range(0.8, 1.3)
		var spot := prey.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 2.4
		var way := _enemy.find_path(spot)
		_enemy.blink_to(way[-1] if way else Vector3(spot.x, _enemy.global_position.y, spot.z))
		return
	if _rest > 0.0:
		_rest -= delta
		_keep_away(prey, gap, delta)
		return
	var leaps := _enemy.creature.leaps_from
	if form.running_attack and _leap_rest <= 0.0 and gap > leaps.x and gap < leaps.y and _enemy.is_on_floor():
		_enemy.strike(form.running_attack)
		return
	var attack := form.attacks[_next % form.attacks.size()]
	if gap < attack.reach - form.radius + attack.step * 0.8 and absf(prey.global_position.y - _enemy.global_position.y) < 1.8:
		_enemy.strike(attack)
		return
	_in_a_row = 0
	_enemy.go_to(prey.global_position, form.sprint_speed * (0.55 if _is_wary() else 1.0))


## Between attacks: circling, or backing off to where it can swing again.
func _keep_away(prey: Player, gap: float, delta: float) -> void:
	var form := _enemy.form
	var from := _enemy.global_position - prey.global_position
	from.y = 0.0
	if from.length() < 0.1:
		return
	var circle := _enemy.creature.circles_at
	if circle > 0.0:
		_turn_in -= delta
		if _turn_in <= 0.0 or _enemy.is_blocked():
			_turn_in = randf_range(1.4, 3.0)
			_around = -_around
		_enemy.go_to(prey.global_position + from.normalized().rotated(Vector3.UP, _around * 0.7) * circle, form.walk_speed * 1.6)
	elif gap < (2.4 if _is_wary() else 1.1):
		_enemy.go_to(_enemy.global_position + from.normalized() * 1.5, form.walk_speed)
	elif gap > 3.0:
		_enemy.go_to(prey.global_position, form.walk_speed * 1.5)


func _search(delta: float) -> void:
	if _spot == Vector3.INF or _enemy.has_reached(_spot, 0.9) or _enemy.is_blocked():
		_enemy.look_at_point(_enemy.global_position + _glance())
		_linger += delta
		if _spot == Vector3.INF or _linger > 1.8:
			_linger = 0.0
			var aside := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(2.0, SEARCH_WIDTH)
			_spot = _knows.last_known + aside
	else:
		_enemy.go_to(_spot, _enemy.form.walk_speed * 1.4)
	if _time > SEARCH_TIME:
		_knows.forget()
		_enter(Enemy.CALM)


func _flee() -> void:
	var from := _enemy.global_position - _knows.prey.global_position
	from.y = 0.0
	if _spot == Vector3.INF or _enemy.has_reached(_spot, 1.0) or _enemy.is_blocked():
		var best := -INF
		for i in 9:
			var way := from.normalized().rotated(Vector3.UP, (i - 4) * 0.35) if from.length() > 0.1 else Vector3.BACK.rotated(Vector3.UP, i)
			var spot := _enemy.global_position + way * 12.0
			var path := _enemy.find_path(spot)
			if path:
				spot = path[-1]
			var worth := spot.distance_to(_knows.prey.global_position) - absf(i - 4) * 0.3
			if worth > best:
				best = worth
				_spot = spot
	_enemy.go_to(_spot, _enemy.form.sprint_speed)


## Looks one way and then the other.
func _glance() -> Vector3:
	var turn := _enemy.facing + sin(_time * 1.6) * 0.5
	return Vector3(sin(turn), 0.0, cos(turn))
