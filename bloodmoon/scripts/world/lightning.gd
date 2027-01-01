class_name Lightning
extends DirectionalLight3D
## Lights up an outdoor map now and then during a storm, and lets the thunder come after at the
## speed of sound. DayNight puts one in every map that has a sky.

## The sound of it, when it gets here.
signal thundered(sound: StringName)

const GROUP := &"lightning"
const SPEED_OF_SOUND := 343.0
## Nearer than this it cracks rather than rolls.
const CLOSE := 450.0
const LASTS := 0.75
const BRIGHT := 7.0
## How much brighter the sky gets.
const SKY := 2.4

var air: WorldEnvironment

var _since := LASTS
var _share := 1.0
var _next := 6.0
## Seconds until each clap still on its way, and how far off it was.
var _coming: Array[Vector2] = []


func _ready() -> void:
	add_to_group(GROUP)
	light_color = Color(0.74, 0.82, 1.0)
	light_energy = 0.0
	sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # or the sky is drawn anew every frame
	light_volumetric_fog_energy = 0.4
	shadow_enabled = not Graphics.low
	directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	directional_shadow_max_distance = 60.0
	visible = false


func _physics_process(delta: float) -> void:
	if Weather.storm() > 0.5:
		_next -= delta
		if _next <= 0.0:
			_next = Sounds.between(7.0, 26.0)
			strike(Sounds.between(150.0, 1900.0))
	_light(delta)
	for clap in _coming.duplicate():
		_coming.erase(clap)
		if clap.x > delta:
			_coming.append(clap - Vector2(delta, 0.0))
		else:
			_sound(clap.y)


func strike(away: float) -> void:
	rotation = Vector3(-Sounds.between(0.6, 1.2), Sounds.between(-PI, PI), 0.0)
	_share = lerpf(1.0, 0.35, clampf(away / 1900.0, 0.0, 1.0))
	_since = 0.0
	_coming.append(Vector2(away / SPEED_OF_SOUND, away))


## Twice, and then it dies away.
func _light(delta: float) -> void:
	if _since >= LASTS and not visible:
		return
	_since += delta
	var much := maxf(_pulse(_since, 0.0, 0.16), _pulse(_since, 0.17, LASTS - 0.17)) * _share if LookSettings.flashes else 0.0
	light_energy = BRIGHT * much
	visible = much > 0.01
	if air:
		air.environment.background_energy_multiplier = 1.0 + SKY * much


static func _pulse(now: float, from: float, lasts: float) -> float:
	var into := (now - from) / lasts
	return 0.0 if into < 0.0 or into >= 1.0 else pow(1.0 - into, 2.0)


func _sound(away: float) -> void:
	var sound: StringName = &"thunder" if away < CLOSE else &"thunder_far"
	Sounds.here(get_tree(), sound, lerpf(-3.0, -15.0, clampf(away / 1900.0, 0.0, 1.0)))
	thundered.emit(sound)
