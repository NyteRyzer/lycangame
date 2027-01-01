class_name Breakable
extends StaticBody3D
## Something that can be smashed. Blows weaker than `toughness` only rattle it.
##
## Expects a Hittable child, and a Pieces child holding the bits that fly off. A crate also
## has a Model, shown until it breaks, with its Pieces hidden. Without a Model the pieces
## are what is seen, and some come away with each blow.

signal broken

## Debris touches the world but never the player.
const DEBRIS_MASK := 1
const DEBRIS_TIME := 6.0
const FADE_TIME := 1.2
## Those that keep a `warded` creature from harm for as long as they are whole.
const WARDS := &"wards"

## Power needed before a blow does anything.
@export var toughness := 0.0
@export var health := 1.8
## Said when a blow is too weak.
@export var too_tough := "It needs something stronger"
@export var breaks_like := &"break_wood"

var _left: float
var _rattle := 0.0
var _rest: Dictionary[Node3D, Vector3] = {}

@onready var _pieces: Node3D = $Pieces
@onready var _model: Node3D = get_node_or_null("Model")
@onready var _hittable: Hittable = $Hittable


func _ready() -> void:
	_left = health
	_hittable.struck.connect(_on_struck)
	for part: Node3D in [_pieces, _model]:
		if part:
			_rest[part] = part.position
	_pieces.visible = _model == null
	set_process(false)


func is_broken() -> bool:
	return _left <= 0.0


func _process(delta: float) -> void:
	_rattle = move_toward(_rattle, 0.0, delta * 0.25)
	for part in _rest:
		part.position = _rest[part] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _rattle
	if _rattle == 0.0:
		set_process(false)


func _on_struck(blow: Blow) -> void:
	if is_broken():
		return
	_rattle = 0.02
	set_process(true)
	Sounds.at(self, &"hit", -9.0, 35.0, 1.3)
	if blow.power < toughness:
		var hud := Hud.of(self)
		if hud:
			hud.say(too_tough)
		return
	_left -= blow.power
	if is_broken():
		_break(blow)
	elif _model == null:
		_shed(ceili(_pieces.get_child_count() * 0.35), blow)


func _break(blow: Blow) -> void:
	collision_layer = 0
	Sounds.at(self, breaks_like, -2.0, 60.0)
	remove_from_group(WARDS)
	_hittable.queue_free()
	if _model:
		_model.queue_free()
		_rest.erase(_model)
		_pieces.visible = true
	_shed(_pieces.get_child_count(), blow)
	broken.emit()


## Knocks some of the pieces loose.
func _shed(count: int, blow: Blow) -> void:
	for piece: MeshInstance3D in _pieces.get_children().slice(0, count):
		_throw(piece, blow)


func _throw(piece: MeshInstance3D, blow: Blow) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = DEBRIS_MASK
	body.mass = 2.0
	body.add_collision_exception_with(self)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = piece.get_aabb().size
	shape.shape = box
	body.add_child(shape)
	get_parent().add_child(body)
	body.global_transform = piece.global_transform
	piece.reparent(body)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out := (piece.global_position - blow.from.global_position).normalized()
	body.linear_velocity = blow.direction * randf_range(1.5, 4.5) + out * 1.2 + Vector3.UP * randf_range(0.6, 2.6)
	body.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
	var fade := body.create_tween()
	fade.tween_interval(DEBRIS_TIME + randf())
	fade.tween_property(piece, "transparency", 1.0, FADE_TIME)
	fade.tween_callback(body.queue_free)
