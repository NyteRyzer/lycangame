class_name PlayerSounds
extends Node
## Everything heard from the hunter's own body, whichever body that is.

const VOICES: Array[StringName] = [&"hurt", &"snarl", &"yelp"]

var _steps: Array[Steps] = []
var _state := &"ground"
var _falling := 0.0
var _blow_in := -1.0
var _breath_in := 8.0
var _sensing := false

@onready var _player: Player = owner


func _ready() -> void:
	_steps = [Steps.new(_player), Steps.new(_player, 0.95, 1.75, 3.0), Steps.new(_player, 0.5, 1.05, -2.0)]
	_player.state_changed.connect(_on_state)
	_player.form_changed.connect(func(_form: FormConfig) -> void: _sensing = false)
	_player.wrenched.connect(_on_wrenched)
	_player.shot.connect(func(_at: Vector3) -> void: Sounds.at(_player, &"shotgun" if _player.toolbelt.current() == &"shotgun" else &"revolver", 0.0, 120.0))
	_player.pounded.connect(_on_pounded)
	_player.turned_aside.connect(func() -> void: Sounds.at(_player, &"hit_heavy", -2.0, 40.0, 1.3))
	_player.clicked_empty.connect(func() -> void: Sounds.at(_player, &"empty", -8.0))
	_player.picture_taken.connect(func(_what: Photograph) -> void: Sounds.at(_player, &"camera", -9.0))
	_player.fell.connect(_on_fell)
	(_player.get_node("Health") as Health).struck.connect(_on_hurt)
	(_player.get_node("Affliction") as Affliction).lost.connect(func() -> void: Sounds.from(_player, &"roar", -2.0, 80.0))


func _which() -> int:
	return maxi(_player.forms.find(_player.form), 0)


func _physics_process(delta: float) -> void:
	var state := _player.state_name()
	if state == &"ground" or state == &"aim":
		_steps[_which()].update(delta, _player.horizontal_speed(), _player.form.sprint_speed, _player.is_on_floor(), _player.is_low())
	if not _player.is_on_floor():
		_falling = maxf(_falling, -_player.velocity.y)
	elif _falling > 3.5:
		Sounds.at(_player, &"land", lerpf(-14.0, -3.0, clampf(_falling / 14.0, 0.0, 1.0)))
		Sounds.at(_player, StringName("step_" + Soundscape.ground_at(_player.global_position)), -7.0)
		_falling = 0.0
	else:
		_falling = 0.0
	if _blow_in > 0.0:
		_blow_in -= delta
		if _blow_in <= 0.0:
			Sounds.at(_player, &"swing" if _player.is_human() else &"claw", -7.0, 30.0, Sounds.about())
	_breathe(delta)
	_listen()


## A beast is never quite silent.
func _breathe(delta: float) -> void:
	_breath_in -= delta
	if _breath_in > 0.0 or _player.is_human() or _player.state_name() == &"change":
		return
	_breath_in = Sounds.between(3.5, 7.0)
	if Sounds.chance(0.3):
		Sounds.from(_player, &"growl", -19.0, 20.0, Sounds.about(0.95))
	else:
		Sounds.from(_player, &"breath", -15.0, 18.0, Sounds.about(0.9))


func _listen() -> void:
	var on := _player.sense() != null and _player.sense().active
	if on == _sensing:
		return
	_sensing = on
	if _player.is_human():
		Sounds.at(_player, &"light", -14.0)
	elif on:
		Sounds.from(_player, &"breath", -9.0, 18.0, 0.85)


func _on_state(state: StringName) -> void:
	var before := _state
	_state = state
	match state:
		&"attack":
			_blow_in = 0.07
			if not _player.is_human() and Sounds.chance(0.45):
				Sounds.from(_player, &"snarl", -11.0, 40.0, Sounds.about(1.0))
		&"air":
			if _player.velocity.y > 1.0 and before != &"attack":
				Sounds.at(_player, &"cloth", -12.0)
		&"slide":
			Sounds.at(_player, &"cloth", -8.0, 25.0, 0.8)
			Sounds.at(_player, &"step_gravel", -12.0, 25.0, 0.85)
		&"climb":
			Sounds.at(_player, &"cloth", -9.0, 25.0, 0.9)
		&"grab":
			Sounds.from(_player, &"snarl", -8.0, 40.0, Sounds.about())
		&"change":
			_begin_change()


func _on_pounded() -> void:
	if _which() == 2:
		Sounds.from(_player, &"howl", -2.0, 120.0)
		return
	Sounds.at(_player, &"hit_heavy", 0.0, 60.0, 0.7)
	Sounds.at(_player, &"land", -2.0, 60.0, 0.7)
	Sounds.from(_player, &"roar", -5.0, 90.0, Sounds.about())


func _begin_change() -> void:
	# Asked for by the time this runs: turning back is the only change a beast makes to a man.
	if _player.is_human():
		Sounds.from(_player, &"flesh", -6.0, 40.0)
		Sounds.from(_player, &"hurt", -8.0, 40.0, 0.9)
	else:
		Sounds.from(_player, &"change_back", -7.0, 40.0)


func _on_wrenched(which: int) -> void:
	Sounds.from(_player, &"bone", -9.0 + which, 45.0, Sounds.about(1.05 - 0.05 * which))
	if which == 2 or which == 4:
		Sounds.from(_player, &"tear", -11.0, 35.0)
	if which == 3:
		Sounds.from(_player, &"flesh", -5.0, 40.0, 0.85)
	if which == 5:
		Sounds.from(_player, &"growl", -4.0, 50.0, 0.9)
	if which == 6:
		Sounds.from(_player, &"roar", -1.0, 110.0, Sounds.about(1.0, 0.04))


func _on_hurt(blow: Blow, _staggered: bool) -> void:
	Sounds.at(_player, &"hit_heavy" if blow.power > 2.0 else &"hit", -4.0)
	Sounds.from(_player, VOICES[_which()], -6.0, 40.0, Sounds.about())


func _on_fell() -> void:
	Sounds.from(_player, VOICES[_which()], -3.0, 40.0, 0.8)
	Sounds.at(_player, &"body_fall", -4.0)
	Sounds.here(get_tree(), &"down", -5.0)
