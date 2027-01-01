class_name EnemySounds
extends Node
## What an enemy is heard doing. Every blow is announced: a throat just before the claws.

## What each kind of throat does when.
const THROATS: Dictionary[StringName, Dictionary] = {
	&"man": {&"hurt": &"hurt", &"down": &"hurt"},
	&"beast": {&"curious": &"growl", &"hunting": &"roar", &"searching": &"growl", &"strike": &"snarl", &"hurt": &"yelp", &"down": &"yelp", &"idle": &"growl"},
	&"ghost": {&"curious": &"cold", &"hunting": &"wail", &"strike": &"wail", &"hurt": &"cold", &"down": &"wail", &"idle": &"cold"},
	&"pale": {&"curious": &"hiss", &"hunting": &"hiss", &"searching": &"hiss", &"strike": &"hiss", &"hurt": &"hiss", &"down": &"wail"},
	&"witch": {&"curious": &"whisper", &"hunting": &"hex", &"searching": &"whisper", &"hurt": &"hurt", &"down": &"hurt", &"idle": &"whisper"},
	&"deep": {&"curious": &"deep", &"hunting": &"deep", &"searching": &"deep", &"strike": &"deep", &"hurt": &"deep", &"down": &"deep", &"idle": &"deep"},
	&"skin": {&"curious": &"skin", &"hunting": &"skin", &"strike": &"skin", &"hurt": &"skin", &"down": &"skin", &"idle": &"flesh"},
}

var _steps: Steps
var _throat: Dictionary = {}
var _claws_in := -1.0
var _idle_in := 4.0
var _said := 0.0

@onready var _enemy: Enemy = owner


func _ready() -> void:
	var creature := _enemy.creature
	_throat = THROATS[creature.throat]
	var beast := creature.throat == &"beast"
	_steps = Steps.new(_enemy, 0.9 if beast else 0.72, 1.7 if beast else 1.35, 5.0 if beast else 2.0)
	_enemy.mood_changed.connect(_on_mood)
	_enemy.strikes.connect(_on_strikes)
	_enemy.shot.connect(func(_at: Vector3) -> void: Sounds.at(_enemy, creature.gun, 0.0, 140.0))
	_enemy.fell.connect(_on_fell)
	_enemy.rose.connect(func() -> void: _say(&"idle", -4.0))
	_enemy.moved_at_once.connect(func() -> void: Sounds.at(_enemy, &"cold", -4.0, 50.0))
	(_enemy.get_node("Health") as Health).struck.connect(_on_hurt)


func _physics_process(delta: float) -> void:
	_said -= delta
	if _enemy.is_down():
		return
	if _enemy.creature.throat != &"ghost":
		_steps.update(delta, _enemy.horizontal_speed(), _enemy.form.sprint_speed, _enemy.is_on_floor())
	if _claws_in > 0.0:
		_claws_in -= delta
		if _claws_in <= 0.0 and _enemy.is_striking():
			Sounds.at(_enemy, &"claw" if _enemy.creature.throat == &"beast" else &"swing", -5.0, 30.0, Sounds.about())
	_idle_in -= delta
	if _idle_in <= 0.0:
		_idle_in = Sounds.between(4.0, 9.0)
		_say(&"idle", -11.0)


func _say(moment: StringName, loud: float, pitch := 1.0) -> void:
	if _said > 0.0 or moment not in _throat:
		return
	_said = 0.35
	Sounds.from(_enemy, _throat[moment], loud, 60.0, Sounds.about(pitch))


func _on_mood(mood: StringName) -> void:
	_say(mood, -3.0 if mood == Enemy.HUNTING else -7.0)


func _on_strikes(attack: AttackConfig) -> void:
	_said = 0.0
	_say(&"strike", -6.0)
	_claws_in = -1.0 if attack.shoots else maxf(attack.hit_from - 0.05, 0.02)
	if attack.leaps():
		_claws_in = attack.leap_at + 0.2


func _on_hurt(blow: Blow, _staggered: bool) -> void:
	if blow.kind == &"salt" or blow.kind == &"wolfsbane":
		Sounds.at(_enemy, &"sizzle", -5.0)
	elif _enemy.creature.throat != &"ghost":
		Sounds.at(_enemy, &"hit_heavy" if blow.power > 2.4 else &"hit", -4.0, 40.0, Sounds.about())
	_say(&"hurt", -7.0, 1.35 if _enemy.creature.throat == &"witch" else 1.0)


func _on_fell() -> void:
	_said = 0.0
	_say(&"down", -3.0, 0.82)
	if _enemy.creature.throat != &"ghost":
		Sounds.at(_enemy, &"body_fall", -4.0)
