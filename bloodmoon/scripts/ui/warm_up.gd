class_name WarmUp
extends Node
## Gets a map and all its materials ready a little at a time, behind the loading screen.
##
## A graphics card needs every material's shader compiled the first time it is used. Left
## alone that happens all at once as a map opens, and on a Mac the game stands still for as
## long as it takes. Here each thing is drawn once, very small and out of sight, with a frame
## in between so the screen keeps moving. What was compiled is kept on disk, so only the
## first start is slow.

signal progressed(share: float)

## Things any map can have in it later, without them being there to begin with.
const LATER: Array[String] = [
	"res://assets/characters/hunter/hunter.glb",
	"res://assets/characters/hybrid/hybrid.tscn",
	"res://assets/characters/wolf/wolf.tscn",
	"res://assets/characters/hybrid/stranger.tscn",
	"res://assets/characters/watchman/watchman.tscn",
	"res://scenes/effects/hit_burst.tscn",
	"res://scenes/effects/change_burst.tscn",
	"res://scenes/effects/ground_burst.tscn",
	"res://scenes/effects/muzzle_flash.tscn",
	"res://scenes/effects/salt_burst.tscn",
	"res://scenes/effects/wolfsbane_smoke.tscn",
	"res://assets/characters/people/ada_ghost.tscn",
]
## Share of the bar for reading files.
const READING := 0.3
## Work this long, in thousandths of a second, before letting the screen move.
const SLICE := 30

## Keeps everything loaded, so it stays ready for the whole game.
static var _kept: Array[Resource] = []
static var _done: Array[String] = []

var _room: SubViewport
var _seen: Dictionary[Material, bool] = {}
var _looked_at: Dictionary[Resource, bool] = {}
var _airs: Array[Environment] = []
var _pieces: Array[Piece] = []
## Material, mesh layout and whether scattered, for every piece so far.
var _worn: Dictionary[Array, bool] = {}
var _slice_from := 0


## True once this map has been made ready, or where nothing is drawn at all.
static func is_ready_for(map: String) -> bool:
	return map in _done or DisplayServer.get_name() == "headless"


## Await it. Safe to call again: what is ready takes no time.
func run(map: String) -> void:
	var paths: Array[String] = [map]
	paths.append_array(LATER)
	Sounds.get_ready()
	for i in paths.size():
		await _read(paths[i], float(i) / paths.size(), 1.0 / paths.size())
	for path in paths:
		_collect(load(path))
	_build_room()
	var steps := float(_airs.size() + LATER.size() + _pieces.size())
	var done := 0
	for air in _airs:
		Graphics.apply_to(air)
		(_room.get_node("Air") as WorldEnvironment).environment = air
		await _next_frame()
		await _next_frame()
		done += 1
		_tell(done / steps)
	for path in LATER:
		var thing := (load(path) as PackedScene).instantiate() as Node3D
		_room.add_child(thing)
		if "characters" in path:
			HitFlash.on(thing)
		if "hunter" in path:
			await _next_frame()
			Tearing.wear(thing)
		await _next_frame()
		await _next_frame()
		if is_instance_valid(thing):
			thing.queue_free()
		done += 1
		_tell(done / steps)
	_slice_from = Time.get_ticks_msec()
	for piece in _pieces:
		_show(piece)
		done += 1
		if Time.get_ticks_msec() - _slice_from > SLICE or done % 12 == 0:
			_tell(done / steps)
			await _next_frame()
	await _next_frame()
	_room.queue_free()
	_done.append(map)
	progressed.emit(1.0)


func materials_seen() -> Array[Material]:
	return _seen.keys()


func _tell(share: float) -> void:
	progressed.emit(READING + (1.0 - READING) * minf(share, 1.0))


func _read(path: String, from: float, part: float) -> void:
	ResourceLoader.load_threaded_request(path)
	var how_far := []
	while ResourceLoader.load_threaded_get_status(path, how_far) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		progressed.emit(READING * (from + part * (how_far[0] as float)))
		await get_tree().process_frame
	var resource := ResourceLoader.load_threaded_get(path)
	if resource and resource not in _kept:
		_kept.append(resource)


func _next_frame() -> void:
	await get_tree().process_frame
	_slice_from = Time.get_ticks_msec()


## Somewhere to draw things the way the game draws them, too small to notice.
func _build_room() -> void:
	_room = SubViewport.new()
	_room.size = Vector2i(96, 96)
	_room.own_world_3d = true
	_room.msaa_3d = get_viewport().msaa_3d
	_room.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	_room.scaling_3d_scale = 0.75
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_room)
	var air := WorldEnvironment.new()
	air.name = "Air"
	_room.add_child(air)
	# A probe draws everything once more in its own format, which needs its own shaders.
	var probe := ReflectionProbe.new()
	probe.size = Vector3(60, 60, 60)
	probe.position = Vector3(0, 1, 3)
	probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
	probe.enable_shadows = true
	_room.add_child(probe)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1, 6)
	_room.add_child(camera)
	camera.make_current()
	for light: Light3D in [DirectionalLight3D.new(), OmniLight3D.new(), SpotLight3D.new()]:
		light.shadow_enabled = true
		light.position = Vector3(0, 3, 4)
		_room.add_child(light)


func _show(piece: Piece) -> void:
	var thing: GeometryInstance3D
	if piece.look is ParticleProcessMaterial:
		var dust := GPUParticles3D.new()
		dust.process_material = piece.look
		dust.draw_pass_1 = piece.mesh
		thing = dust
	elif piece.scattered:
		var many := MultiMeshInstance3D.new()
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.mesh = piece.mesh
		many.multimesh.instance_count = 1
		thing = many
	else:
		var part := MeshInstance3D.new()
		part.mesh = piece.mesh
		for i in piece.surfaces:
			part.set_surface_override_material(i, piece.surfaces[i])
		thing = part
	if not piece.look is ParticleProcessMaterial:
		thing.material_override = piece.look
	thing.extra_cull_margin = 1000.0  # some are drawn a long way from their own middle
	_room.add_child(thing)


# ------------------------------------------------------------- finding everything

## A mesh as some node wears it.
class Piece:
	extends RefCounted
	var mesh: Mesh
	## Replaces every surface's own material.
	var look: Material
	## Replaces single ones.
	var surfaces: Dictionary[int, Material] = {}
	var scattered := false


## Looks through a saved thing for materials, without having to build it.
func _collect(what: Variant) -> void:
	if what is Array or what is Dictionary:
		for item: Variant in (what if what is Array else (what as Dictionary).values()):
			_collect(item)
		return
	if not what is Resource:
		return
	var resource := what as Resource
	if resource in _looked_at or resource is Texture or resource is Script or resource is Animation or resource is Shape3D or resource is NavigationMesh:
		return
	_looked_at[resource] = true
	if resource is Environment:
		_airs.append(resource)
	elif resource is PackedScene:
		_collect_scene((resource as PackedScene).get_state())
	elif resource is Material:
		_add(null, resource, {}, false)
	elif not resource is Mesh:
		for property in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE and property.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
				_collect(resource.get(property.name))


func _collect_scene(state: SceneState) -> void:
	for node in state.get_node_count():
		_collect(state.get_node_instance(node))
		var mesh: Mesh
		var look: Material
		var surfaces: Dictionary[int, Material] = {}
		var scattered := false
		for i in state.get_node_property_count(node):
			var title := String(state.get_node_property_name(node, i))
			var value: Variant = state.get_node_property_value(node, i)
			if value is Mesh:
				mesh = value
			elif value is Material and title == "material_override":
				look = value
			elif value is Material and title.begins_with("surface_material_override/"):
				surfaces[title.get_slice("/", 1).to_int()] = value
			else:
				scattered = scattered or title == "spots"  # see Scatter
				_collect(value)
		if mesh or look or surfaces:
			_add(mesh, look, surfaces, scattered)


## Adds a piece if any of its materials has not been seen on a mesh laid out like this one.
func _add(mesh: Mesh, look: Material, surfaces: Dictionary[int, Material], scattered: bool) -> void:
	var piece := Piece.new()
	piece.mesh = mesh if mesh else QuadMesh.new()
	piece.look = look
	piece.surfaces = surfaces
	piece.scattered = scattered
	var fresh := false
	for i in piece.mesh.get_surface_count():
		var material := look if look else surfaces.get(i, piece.mesh.surface_get_material(i)) as Material
		if material == null or not _is_for_space(material):
			continue
		var layout := (piece.mesh as ArrayMesh).surface_get_format(i) if piece.mesh is ArrayMesh else 0
		var key := [material, layout, scattered]
		if key not in _worn:
			_worn[key] = true
			fresh = true
		_seen[material] = true
	if fresh:
		_pieces.append(piece)


func _is_for_space(material: Material) -> bool:
	if material is ShaderMaterial:
		var shader := (material as ShaderMaterial).shader
		return shader != null and shader.get_mode() in [Shader.MODE_SPATIAL, Shader.MODE_PARTICLES]
	return material is BaseMaterial3D or material is ParticleProcessMaterial
