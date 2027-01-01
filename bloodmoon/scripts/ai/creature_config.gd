class_name CreatureConfig
extends Resource
## What makes one enemy different from another: its body, how well it notices things, and
## how it behaves once it has. Files live in data/creatures/.

@export var display_name := ""
## Model, speeds, size, clips and attacks, in the same form as the hunter's own.
@export var body: FormConfig
@export var health := 10.0

## How much of a blow gets through, by what it is made of. Anything not here is 1.
@export var takes: Dictionary[StringName, float] = {}
## Stops healing, and cannot get up again, once hurt by one of these.
@export var ended_by: Array[StringName] = []
## Gets up again after lying there this long, unless ended by the right thing. 0 for never.
@export var rises_after := 0.0
## What brings it back to itself once beaten.
@export var calmed_by: Array[StringName] = []
## Nothing is left of it once it is settled.
@export var fades := false
## Nothing touches it while any of its bottles still hangs somewhere near. See Ward.
@export var warded := false
## Gets back this share of what its own blows do.
@export var drinks := 0.0
## Can be taken hold of below this share of its health, or whenever it is off balance. 1 for
## anybody, 0 for what there is nothing to hold of.
@export var held_below := 1.0
@export_group("Noticing")
## Farthest it can make somebody out, standing, at night.
@export var sight := 16.0
## Degrees to either side of straight ahead.
@export var sight_angle := 65.0
## Seconds of looking at somebody halfway to the limit before it is sure.
@export var notice_time := 1.3
## Next to a person's hearing.
@export var hearing := 1.0

@export_group("Fighting")
## Shortest and longest wait between attacks.
@export var rest := Vector2(0.9, 1.7)
## Blows thrown one after another before resting.
@export var combo := 1
## Keeps this far away and moves around while it waits. Zero to stand its ground.
@export var circles_at := 0.0
## Distances from which it uses the running attack.
@export var leaps_from := Vector2.ZERO
@export var leap_rest := 5.0
## Hangs back from anything that is not human, and runs from it once badly hurt.
@export var fears_beasts := false
## Share of health at which it runs.
@export var runs_below := 0.0

## Fights harder below this share of its health.
@export var rages_below := 0.0
## Turns up somewhere else this often while hunting. 0 for things that have to walk.
@export var blinks_every := 0.0

@export_group("Heard")
## Whose voice it has: man, beast, ghost, skin, pale, witch or deep. See EnemySounds.
@export var throat := &"man"
## What its gun sounds like, if it has one.
@export var gun := &"shotgun"

@export_group("Words")
## Said on coming into a mood, by the mood's name.
@export var words: Dictionary[StringName, String] = {}
