class_name ClueSpot
extends Node3D
## Something worth a closer look. Looking at it tells its story and adds the clue. What has
## been found stays found.

@export var clue := &""
## Told the first time instead of the clue's own words, when what is seen here is less or more
## than what ends up in the notes.
@export_multiline var first_look := ""
## Something written, held up to be read before anything is said about it.
@export var page: Texture2D
## Other things that happen on finding it, as Effects.
@export var also := ""
@export var pose := &"read"

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(_look)
	_refresh()


func is_found() -> bool:
	return clue in Chronicle.clues


func _refresh() -> void:
	if is_found():
		_interactable.prompt = "Look again"


func _look(player: Player) -> void:
	var hud := Hud.of(self)
	player.begin_busy(pose, global_position)
	if page:
		Sounds.here(get_tree(), &"page", -8.0)
		hud.show_document(page)
		await hud.closed
		if hud.take_interruption():
			player.end_busy()
			return
	var known := CaseFile.clue_named(clue)
	var line := SpokenLine.new()
	line.text = first_look if first_look and not is_found() else known.text
	hud.show_lines([line] as Array[SpokenLine])
	await hud.closed
	player.end_busy()
	if hud.take_interruption() or is_found():
		return
	Chronicle.add_clue(clue)
	Effects.apply(also)
	_refresh()
