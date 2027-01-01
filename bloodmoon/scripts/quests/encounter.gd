class_name Encounter
extends Node3D
## A fight the story needs: who turns up, when, and what follows from how it ended.

signal settled

enum Settles {
	## Going down is enough.
	FALLING,
	## Has to be finished with what it can't get up from.
	ENDING,
	## Either that, or brought back to itself while it is down.
	ENDING_OR_CALMING,
}

@export var enemy: PackedScene
## It is about while this holds.
@export var condition := ""
## Has to hold already when the hunter comes into this map, so that nobody appears out of
## thin air a moment after something is decided.
@export var already := ""
## Waits to be told this, from `tell:` in a conversation, before turning up.
@export var starts_on := &""
## Somebody it takes the place of when it starts.
@export var stands_for: NodePath
@export var settles := Settles.FALLING
## Effects once settled, and more if it was ended for good.
@export var then := ""
@export var then_ended := ""
## A Resident moved to where it fell, once settled. Their own condition says whether they
## are there at all.
@export var brings: NodePath
## Beaten this often, it has nothing left either way. 0 for never.
@export var gives_up_after := 0
## The one it stood for comes back this long after, or never.
@export var returns_after := 0.0
## Once this holds it drops where it stands: whatever held it up is gone.
@export var drops_when := ""
@export var beat := PackedVector3Array()

var foe: Enemy

var _done := false
var _falls := 0


func _ready() -> void:
	if not Conditions.met(already):
		return
	Chronicle.news.changed.connect(_look)
	Chronicle.news.told.connect(_on_told)
	_look.call_deferred()


func is_on() -> bool:
	return is_instance_valid(foe)


func _look() -> void:
	if is_on() and drops_when and Conditions.met(drops_when):
		foe.give_out()
		return
	if is_on() and foe.creature.fades and not foe.is_down() and not Conditions.met(condition):
		foe.queue_free()  # its hour is over
		return
	if _done or starts_on != &"" or is_on() or not is_inside_tree():
		return
	if Conditions.met(condition):
		_begin.call_deferred()


func _on_told(what: StringName) -> void:
	if what == starts_on and starts_on != &"" and not is_on() and Conditions.met(condition):
		_done = false
		_begin.call_deferred()


func _begin() -> void:
	if is_on() or _done:
		return
	_falls = 0
	var instead := get_node_or_null(stands_for) as Node3D
	foe = enemy.instantiate() as Enemy
	foe.beat = beat
	get_parent().add_child(foe)
	foe.global_position = instead.global_position if instead else global_position
	foe.home = foe.global_position
	foe.facing = global_rotation.y
	foe.reset_physics_interpolation()
	if instead:
		_set_there(instead, false)
	var hunter := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if starts_on != &"" and hunter:
		foe.awareness.alert(hunter.global_position)
	foe.fell.connect(_on_fell)
	foe.calmed.connect(_on_calmed)


func _on_fell() -> void:
	_falls += 1
	if settles == Settles.FALLING or foe.ended or gives_up_after > 0 and _falls >= gives_up_after:
		_settle(foe.ended)


func _on_calmed() -> void:
	if settles == Settles.ENDING_OR_CALMING:
		_settle(false)


func _settle(for_good: bool) -> void:
	if _done:
		return
	_done = true
	foe.stays_down = true
	await get_tree().create_timer(1.6, false).timeout
	if not is_instance_valid(foe):
		return
	Effects.apply(then)
	if for_good:
		Effects.apply(then_ended)
	var next := get_node_or_null(brings) as Resident
	if next:
		_set_there(next, true)
		next.settle_at(foe.global_position, foe.facing)
	if next or foe.creature.fades:
		if foe.change_effect:
			OneShot.play(foe.change_effect, get_parent(), foe.global_position)
		foe.queue_free()
	settled.emit()
	if returns_after > 0.0:
		await get_tree().create_timer(returns_after, false).timeout
		_done = false
		var instead := get_node_or_null(stands_for) as Node3D
		if instead and Conditions.met(condition):
			_set_there(instead, true)


func _set_there(who: Node3D, there: bool) -> void:
	who.visible = there
	who.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED
