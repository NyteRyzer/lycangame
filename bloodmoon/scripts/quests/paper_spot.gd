class_name PaperSpot
extends Node3D
## One of the twelve papers, lying where somebody left it. Read on the spot, then kept.

@export var paper := &""

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.used.connect(_read)
	_refresh()


func _refresh() -> void:
	visible = not Papers.has(paper)
	_interactable.enabled = visible


func _read(player: Player) -> void:
	var hud := Hud.of(self)
	var known := Papers.named(paper)
	player.begin_busy(&"read", global_position)
	Sounds.here(get_tree(), &"page", -8.0)
	var lines: Array[SpokenLine] = []
	for part in known.text.split("\n\n", false):
		var line := SpokenLine.new()
		line.speaker = known.field(&"title") if lines.is_empty() else ""
		line.text = part.replace("\n", " ")
		lines.append(line)
	hud.show_lines(lines)
	await hud.closed
	player.end_busy()
	if hud.take_interruption():
		return
	Papers.add(paper)
	hud.news().tell("Paper %d of %d" % [Papers.found().size(), Papers.all().size()], known.field(&"title"))
	_refresh()
	Travel.keep(player)
