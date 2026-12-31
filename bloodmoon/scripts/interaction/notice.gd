class_name Notice
extends Node3D
## Something pinned up that can be read close to.

@export var page: Texture2D
## Effects of having read it.
@export var also := ""
## Shown when told this, from `tell:` in a conversation, as well as when used.
@export var shown_on := &""

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.used.connect(_read)
	if shown_on:
		Chronicle.news.told.connect(_on_told)


func _read(player: Player) -> void:
	var hud := Hud.of(self)
	player.begin_busy(&"read", global_position)
	Sounds.here(get_tree(), &"page", -8.0)
	hud.show_document(page)
	await hud.closed
	player.end_busy()
	if not hud.take_interruption():
		Effects.apply(also)


func _on_told(what: StringName) -> void:
	if what != shown_on:
		return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	while is_inside_tree() and not player.is_free():  # whoever said so may not be done talking
		await get_tree().physics_frame
	if is_inside_tree():
		_read(player)
