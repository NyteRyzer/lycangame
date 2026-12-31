class_name SpokenWords
extends Node
## Shows a conversation when the Interactable beside it is used.

@export var conversation: Conversation


func _ready() -> void:
	(get_node("../Interactable") as Interactable).used.connect(_show)


func _show(player: Player) -> void:
	var hud := Hud.of(self)
	player.begin_busy(&"idle", (get_parent() as Node3D).global_position)
	hud.show_lines(conversation.lines)
	await hud.closed
	player.end_busy()
