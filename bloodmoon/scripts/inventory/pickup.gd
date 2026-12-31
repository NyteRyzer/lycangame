class_name Pickup
extends Node3D
## Something to take. Gone once taken, unless more of it grows.

## What it gives, as Effects.
@export var gives := ""
## Remembers that it was taken.
@export var flag := &""
## Days until there is more. 0 for never.
@export var days := 0
## Only there while this holds.
@export var condition := ""

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(_take)
	Chronicle.news.changed.connect(_refresh)
	_refresh()


func is_there() -> bool:
	if not Conditions.met(condition):
		return false
	return not Chronicle.has_flag(flag) or days > 0 and Clock.day() >= Chronicle.flags[flag] + days


func _refresh() -> void:
	visible = is_there()
	_interactable.enabled = visible


func _take(_player: Player) -> void:
	Chronicle.flags[flag] = maxi(Clock.day(), 0)
	Sounds.at(self, &"pick_up", -7.0)
	Effects.apply(gives)
	_refresh()
