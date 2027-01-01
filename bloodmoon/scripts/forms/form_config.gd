class_name FormConfig
extends Resource
## Everything that makes one form move, fight and look different from another.
##
## The hunter, the hybrid and the full wolf share one player controller. Each is one of
## these resources in data/forms/.

## What this form can do with its hands. See Interactable.needs.
enum Hands { NONE, CLAWS, HUMAN }

@export var display_name: String = ""
@export var model: PackedScene
## Outline shown in the form selector.
@export var icon: Texture2D
@export var hands := Hands.HUMAN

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
## How far a long body reaches ahead of and behind its middle. Zero for an upright one.
## It leans away from walls and tilts with the ground.
@export var nose: float = 0.0
@export var rump: float = 0.0
@export var hand_bone: StringName = &"hand_r"

@export_group("Animation")
## Which clip in the model plays for each role the code asks for.
@export var clips: Dictionary[StringName, StringName] = {}
## Ground speed at which the walk and sprint clips' feet do not skate.
@export var walk_clip_speed: float = 1.6
@export var sprint_clip_speed: float = 3.9

@export_group("Attack")
## Pressing attack again carries on to the next of these.
@export var attacks: Array[AttackConfig] = []
## Used instead when attacking at a run. Leave empty for none.
@export var running_attack: AttackConfig

@export_group("Close fighting")
## Strikes everything around it at once. `reach` is how far to every side. None for a person.
@export var around: AttackConfig
## Instinct it takes.
@export var around_cost: float = 14.0
## Anyone afraid of beasts runs when closer than this.
@export var frightens: float = 0.0
## How far off it can take hold of somebody. 0 for a form that can't.
@export var grasp: float = 0.0
## Throws what it holds. Otherwise it shakes it.
@export var throws: bool = true

@export_group("Health")
## Share of each blow that gets through to this form.
@export var softness: float = 1.0
## Strain it takes to stagger. A punch is 1.
@export var footing: float = 2.0
## Health won back every second after a few quiet ones, out of 10.
@export var healing: float = 0.18
## How far its footsteps carry, next to a person's.
@export var footfall: float = 1.0

@export_group("Sense")
## A scene whose root is a Sense.
@export var sense: PackedScene

@export_group("Changing")
## Bones that swell as this body gives way, and by how much. A body that has just appeared
## starts from `unready` instead and grows into its own shape.
@export var strain: Dictionary[StringName, float] = {}
@export var unready: Dictionary[StringName, float] = {}
@export_group("Instinct")
## Spent on changing into this form.
@export var instinct_cost: float = 0.0
## Spent every second in this form. Below zero, it comes back instead.
@export var instinct_drain: float = 0.0

@export_group("Camera")
@export var camera_distance: float = 3.1
## Height of the point the camera turns around, standing and sliding.
@export var camera_height: float = 1.58
@export var camera_low_height: float = 0.72


func jump_velocity() -> float:
	return sqrt(2.0 * gravity * jump_height)
