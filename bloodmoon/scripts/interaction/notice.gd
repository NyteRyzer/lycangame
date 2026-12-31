class_name Notice
extends Node3D
## Something pinned up that can be read close to.

@export var page: Texture2D

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.used.connect(_read)


func _read(player: Player) -> void:
	var hud := Hud.of(self)
	player.begin_busy(&"read", global_position)
	hud.show_document(page)
	await hud.closed
	player.end_busy()
