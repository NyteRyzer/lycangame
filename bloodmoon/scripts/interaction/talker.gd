class_name Talker
extends Node
## Starts a conversation when the Interactable beside it is used.

## A file in data/talk/, without the ending.
@export var talk := ""
## What the hunter does meanwhile.
@export var pose := &"idle"

signal finished(heard_out: bool)


func _ready() -> void:
	(get_node("../Interactable") as Interactable).used.connect(start)


func start(player: Player) -> void:
	Chronicle.set_flag(&"hunted_now", player.is_hunted())  # nobody sleeps through that
	var news := [false]
	var hear := func() -> void: news[0] = true
	Chronicle.news.changed.connect(hear)
	player.begin_busy(pose, (get_parent() as Node3D).global_position)
	var heard_out: bool = await Talk.from("res://data/talk/%s.txt" % talk).play(Hud.of(self))
	Chronicle.news.changed.disconnect(hear)
	player.end_busy()
	if heard_out and news[0]:
		Travel.keep(player)
	finished.emit(heard_out)
