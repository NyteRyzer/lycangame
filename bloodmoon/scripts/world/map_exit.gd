class_name MapExit
extends Node3D
## A way out of this map. Any form can take it.

@export_file("*.tscn") var destination: String
## Name of the arrival marker in the other map.
@export var arrive_at: StringName
## Shut unless this holds.
@export var open_when := ""
## Said when it is shut.
@export var shut := "Locked"

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(_leave)


func _leave(player: Player) -> void:
	if not Conditions.met(open_when):
		Hud.of(self).say(shut)
		return
	player.begin_busy(&"idle")
	await Hud.of(self).fade_out()
	Travel.go(player, destination, arrive_at)
