class_name Workbench
extends Node3D
## Opens the journal at what the bench can make.


func _ready() -> void:
	($Interactable as Interactable).used.connect(_work)


func _work(player: Player) -> void:
	Hud.of(self).journal.open_at_bench(player)
