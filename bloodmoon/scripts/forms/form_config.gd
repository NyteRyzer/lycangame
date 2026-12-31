class_name FormConfig
extends Resource
## Everything that makes one form move and look different from another.
##
## The hunter, the hybrid and the full wolf share one player controller. Each is one of
## these resources in data/forms/.

@export var display_name: String = ""
@export var model: PackedScene

@export_group("Ground")
@export var walk_speed: float = 2.2
@export var sprint_speed: float = 5.8
@export var acceleration: float = 14.0
@export var deceleration: float = 18.0
## How fast the body turns to face where it is going, in radians per second.
@export var turn_speed: float = 11.0
## Ledges up to this height are walked over without slowing down.
@export var step_height: float = 0.35

@export_group("Air")
@export var jump_height: float = 1.1
@export var gravity: float = 19.0
@export var max_fall_speed: float = 30.0
## Share of ground acceleration available in the air.
@export_range(0.0, 1.0) var air_control: float = 0.35
## A jump still counts this long after walking off an edge, or this long before landing.
@export var jump_grace: float = 0.13

@export_group("Slide")
@export var slide_speed: float = 7.2
@export var slide_time: float = 0.75
@export var slide_cooldown: float = 0.6
## Speed when stuck low because there is no room to stand.
@export var crawl_speed: float = 1.1

@export_group("Climb")
@export var climb_min: float = 0.5
@export var climb_max: float = 1.7
## Seconds to climb a ledge one metre high.
@export var climb_time: float = 0.62

@export_group("Body")
@export var radius: float = 0.3
@export var stand_height: float = 1.8
@export var slide_height: float = 0.85
@export var hand_bone: StringName = &"hand_r"

@export_group("Animation")
## Which clip in the model plays for each role the code asks for.
@export var clips: Dictionary[StringName, StringName] = {}
## Ground speed at which the walk and sprint clips' feet do not skate.
@export var walk_clip_speed: float = 1.6
@export var sprint_clip_speed: float = 3.9


func jump_velocity() -> float:
	return sqrt(2.0 * gravity * jump_height)
