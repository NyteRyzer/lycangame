class_name SpokenStart
extends Node
## A talk that begins by itself once its condition holds and the hunter is free, one time.

@export var talk := ""
@export var condition := ""
## Set once it has been heard out.
@export var flag := &""


func _ready() -> void:
	set_process(false)
	if owner == get_tree().current_scene:  # not in a map only put up to be looked at
		Chronicle.news.changed.connect(_look)
		_look.call_deferred()


func _look() -> void:
	set_process(not Chronicle.has_flag(flag) and Conditions.met(condition))


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var hud := Hud.of(self)
	if player == null or hud == null or not player.is_free() or hud.is_open() or player.is_hunted():
		return
	set_process(false)
	player.begin_busy(&"idle")
	await Talk.from("res://data/talk/%s.txt" % talk).play(hud)
	player.end_busy()
	Chronicle.set_flag(flag)
