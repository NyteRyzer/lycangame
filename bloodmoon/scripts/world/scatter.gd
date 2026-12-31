class_name Scatter
extends MultiMeshInstance3D
## Many copies of one small mesh, drawn together. Placed when the map loads.

@export var mesh: Mesh
## One copy each: X, Z, turn in radians, size.
@export var spots: PackedVector4Array = []
## Height of the ground under each. Empty where it is level.
@export var heights: PackedFloat32Array = []


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = spots.size()
	for i in spots.size():
		var spot := spots[i]
		var turned := Basis(Vector3.UP, spot.z).scaled(Vector3.ONE * spot.w)
		multimesh.set_instance_transform(i, Transform3D(turned, Vector3(spot.x, heights[i] if heights else 0.0, spot.y)))
