class_name Payphone
extends Node3D
## Plays a conversation while the hunter holds the handset.

@export var conversation: Conversation
## Where the handset sits in the hunter's palm.
@export var grip := Transform3D.IDENTITY

@onready var _handset: Node3D = $Handset
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(_call)


func _call(player: Player) -> void:
	var hud := Hud.of(self)
	player.begin_busy(&"phone", global_position)
	var in_hand := _handset.duplicate() as Node3D
	player.hold(in_hand, grip)
	_handset.visible = false
	hud.show_lines(conversation.lines)
	await hud.closed
	in_hand.queue_free()
	_handset.visible = true
	player.end_busy()
