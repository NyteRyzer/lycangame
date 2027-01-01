class_name DayNight
extends Node
## Moves an outdoor map's light through the day. The map is built at night, and what it looks
## like then is kept: this only adds the sun, the weather and the full moon.

const DAY_AMBIENT := Color(0.62, 0.66, 0.72)
const DAY_FOG := Color(0.42, 0.46, 0.50)
const DUSK := Color(1.0, 0.62, 0.38)
const NOON := Color(1.0, 0.95, 0.88)
const RED_MOON := Color(1.0, 0.42, 0.30)
## Lamps are not turned off by day, only outshone.
const LAMPS_BY_DAY := 0.12
## The sky is drawn again only when the light has moved this much.
const SKY_STEP := 0.02

@export var air: WorldEnvironment
@export var moon: DirectionalLight3D
## How thick the air is on a clear day. Large maps need some to hide how far they go.
@export var haze := 0.004

var sun: DirectionalLight3D

var _night: Environment
var _now: Environment
var _moon_energy := 0.0
var _moon_colour := Color.WHITE
var _lamps: Dictionary[Light3D, float] = {}
var _drawn := -1.0
var _rain: GPUParticles3D


func _ready() -> void:
	_night = air.environment.duplicate(true)
	_now = air.environment
	_moon_energy = moon.light_energy
	_moon_colour = moon.light_color
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # or the sky is drawn anew every frame
	sun.directional_shadow_max_distance = 90.0
	sun.light_volumetric_fog_energy = 0.3
	sun.shadow_blur = 1.6
	moon.get_parent().add_child.call_deferred(sun)
	for lamp: Light3D in owner.find_children("*", "Light3D", true, false):
		if not lamp is DirectionalLight3D and not _is_somebodys(lamp):
			_lamps[lamp] = lamp.light_energy
	_rain = _make_rain()
	add_child(_rain)
	var lightning := Lightning.new()
	lightning.name = "Lightning"
	lightning.air = air
	add_child(lightning)
	lightning.owner = owner
	_light(true)


func _process(_delta: float) -> void:
	_light(false)
	var view := get_viewport().get_camera_3d()
	if _rain.emitting and view:
		_rain.global_position = view.global_position + Vector3(0, 7, 0) - view.global_basis.z * Vector3(4, 0, 4)


func _is_somebodys(lamp: Node) -> bool:
	var at := lamp
	while at and at != owner:
		if at is CharacterBody3D or at is CanvasLayer:
			return true
		at = at.get_parent()
	return false


func _light(at_once: bool) -> void:
	var day := Clock.daylight()
	var rain := Weather.rain()
	var fog := Weather.fog()
	var full := Clock.is_full_moon()
	var cloud := maxf(rain, fog * 0.8)

	var hours := Clock.hours()
	var climb := clampf((hours - Clock.SUNRISE) / (Clock.SUNSET - Clock.SUNRISE), 0.0, 1.0)
	var height := deg_to_rad(8.0 + 30.0 * sin(climb * PI))
	sun.rotation = Vector3(-height, lerpf(1.9, -1.9, climb), 0.0)
	sun.light_energy = 1.35 * day * (1.0 - 0.75 * cloud)
	sun.light_color = DUSK.lerp(NOON, clampf(sin(climb * PI) * 2.2, 0.0, 1.0))
	sun.visible = day > 0.01

	# In steps, because the sky is drawn anew whenever this light changes.
	moon.light_energy = _moon_energy * snappedf((1.0 - day) * (1.0 - 0.7 * cloud), SKY_STEP) * (1.5 if full else 1.0)
	moon.visible = day < 0.99  # it would still cost its shadows
	moon.light_color = _moon_colour.lerp(RED_MOON, 0.55) if full else _moon_colour

	_now.ambient_light_color = _night.ambient_light_color.lerp(DAY_AMBIENT, day)
	_now.ambient_light_energy = lerpf(_night.ambient_light_energy, 1.15 - 0.25 * cloud, day)
	_now.fog_light_color = _night.fog_light_color.lerp(DAY_FOG * (1.0 - 0.3 * rain), day)
	_now.fog_density = lerpf(_night.fog_density, haze, day) + 0.035 * fog + 0.008 * rain
	_now.fog_sky_affect = maxf(lerpf(_night.fog_sky_affect, 0.25, day), 0.85 * fog)
	_now.volumetric_fog_density = _night.volumetric_fog_density * (1.0 - 0.7 * day) + 0.03 * fog
	_now.tonemap_exposure = lerpf(_night.tonemap_exposure, 1.0, day)
	for lamp in _lamps:
		if is_instance_valid(lamp):
			lamp.light_energy = _lamps[lamp] * lerpf(1.0, LAMPS_BY_DAY, day)

	_rain.emitting = rain > 0.15
	_rain.amount_ratio = clampf(rain, 0.05, 1.0)

	var look := day + cloud * 10.0 + (100.0 if full else 0.0)
	if at_once or absf(look - _drawn) > SKY_STEP:
		_drawn = look
		var sky := _now.sky.sky_material as ShaderMaterial if _now.sky else null
		if sky:
			sky.set_shader_parameter(&"daylight", day)
			sky.set_shader_parameter(&"overcast", cloud)
			sky.set_shader_parameter(&"moon_color", RED_MOON if full else Color(1.0, 0.86, 0.70))
			sky.set_shader_parameter(&"moon_radius", 0.046 if full else 0.034)
			sky.set_shader_parameter(&"waning", clampf(Clock.nights_from_full() * 0.055, 0.0, 0.7))


## Streaks falling in a box that goes along with the camera.
func _make_rain() -> GPUParticles3D:
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.55)
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(0.62, 0.68, 0.78, 0.22)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	drop.material = look
	var falling := ParticleProcessMaterial.new()
	falling.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	falling.emission_box_extents = Vector3(13, 0.5, 13)
	falling.direction = Vector3(0.06, -1, 0.03)
	falling.spread = 1.5
	falling.initial_velocity_min = 13.0
	falling.initial_velocity_max = 16.0
	falling.gravity = Vector3.ZERO
	var rain := GPUParticles3D.new()
	rain.name = "Rain"
	rain.top_level = true
	rain.amount = 1400
	rain.lifetime = 0.9
	rain.preprocess = 0.9
	rain.local_coords = false
	rain.draw_pass_1 = drop
	rain.process_material = falling
	rain.visibility_aabb = AABB(Vector3(-15, -16, -15), Vector3(30, 18, 30))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting = false
	return rain
