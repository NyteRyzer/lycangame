class_name NoiseSource
extends Marker3D
## Something that makes a sound the hybrid can pick out, even through walls.

const GROUP := &"noise_sources"

## How far away it can be heard, in metres.
@export var carries := 20.0
## Seconds between sounds. Zero for a steady hum.
@export var every := 2.0


func _enter_tree() -> void:
	add_to_group(GROUP)
