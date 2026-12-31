class_name Payphone
extends Node3D
## Plays a conversation while the hunter holds something to an ear: a payphone's handset, or
## a whole mobile phone.

@export var conversation: Conversation
## A talk from data/talk/ in place of the conversation, while `talk_when` holds.
@export var talk := ""
@export var talk_when := ""
## Effects of having listened.
@export var also := ""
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
	Sounds.at(self, &"light", -8.0, 20.0, 0.7)
	var ringing := get_node_or_null("Noise")  # picked up, so it stops
	if ringing:
		ringing.queue_free()
	if talk and Conditions.met(talk_when):
		await Talk.from("res://data/talk/%s.txt" % talk).play(hud)
	else:
		hud.show_lines(conversation.lines)
		await hud.closed
	in_hand.queue_free()
	_handset.visible = true
	player.end_busy()
	if not hud.take_interruption():
		Effects.apply(also)
