class_name JawTrap
extends Area3D
## Waits on the ground and holds whatever steps in it. Only creatures set it off: the hunter
## knows where they put it.

signal sprung(enemy: Enemy)

const HOLDS := 6.0
const POWER := 2.0
## Time to step clear before it is live.
const ARMING := 0.6

var _live := false
var _done := false

@onready var _open: Node3D = $Open
@onready var _shut: Node3D = $Shut


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(ARMING, false, true).timeout.connect(_arm)


func _arm() -> void:
	_live = true
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node3D) -> void:
	var enemy := body as Enemy
	if enemy == null or not _live or _done or enemy.is_down():
		return
	_done = true
	_open.visible = false
	_shut.visible = true
	Sounds.at(self, &"trap", -2.0, 60.0)
	enemy.hittable().struck.emit(Blow.new(POWER, Vector3.UP, self, 0.0, &"iron"))
	var trapper := Chronicle.knows(&"trapper")
	enemy.hold_fast(HOLDS * (1.5 if trapper else 1.0))
	enemy.global_position = Vector3(global_position.x, enemy.global_position.y, global_position.z)
	sprung.emit(enemy)
	if trapper:
		await get_tree().create_timer(HOLDS * 1.5, false, true).timeout
		Chronicle.give(&"trap")
		queue_free()
