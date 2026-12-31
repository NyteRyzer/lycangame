class_name OneShot
extends Node3D
## Plays every particle system inside once, then removes itself.


static func play(scene: PackedScene, parent: Node, at: Vector3) -> void:
	var effect := scene.instantiate() as Node3D
	parent.add_child(effect)
	effect.global_position = at


func _ready() -> void:
	var longest := 0.0
	for child in get_children():
		var particles := child as GPUParticles3D
		if particles:
			particles.restart()
			longest = maxf(longest, particles.lifetime)
	get_tree().create_timer(longest + 0.5, false).timeout.connect(queue_free)
