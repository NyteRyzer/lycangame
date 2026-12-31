class_name NoiseSource
extends Marker3D
## Something that makes a sound the hybrid can pick out, even through walls.

const GROUP := &"noise_sources"

## How far away it can be heard, in metres.
@export var carries := 20.0
## Seconds between sounds. Zero for a steady hum.
@export var every := 2.0
## What it sounds like, for ordinary ears too. Nothing if something else makes the sound.
@export var sound := &""
@export var loud := -8.0

var _in := 0.4


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	set_process(sound != &"" and every > 0.0)
	if sound and every == 0.0:
		Sounds.going_on(self, sound, loud, carries * 1.4)


func _process(delta: float) -> void:
	_in -= delta
	if _in <= 0.0:
		_in = every
		if is_visible_in_tree():
			Sounds.from(self, sound, loud, carries * 1.4, 1.0, 0.0)
