class_name LoadingScreen
extends CanvasLayer
## Covers the screen while a map is made ready, with a bar that keeps moving, and uncovers
## it once the map has been drawn. Maps that are ready already open straight away.

const SCENE := "res://scenes/ui/loading_screen.tscn"
const UNCOVER_TIME := 0.8
const HINTS: Array[String] = [
	"Nothing hides from a nose. Hands open doors.",
	"Beasts are heard from farther off than people.",
	"Silver, for wolves and for those who wear another's skin.",
	"Salt and iron, for the dead.",
	"Turning human again costs nothing.",
	"People tell each other what they have seen.",
	"The moon is full on Sunday.",
]

@onready var _bar: ThinBar = %Bar
@onready var _hint: Label = %Hint
@onready var _cover: Control = %Cover


## Leaves the current map for another.
static func open(tree: SceneTree, map: String) -> void:
	if WarmUp.is_ready_for(map):
		tree.change_scene_to_file(map)
		return
	var screen := (load(SCENE) as PackedScene).instantiate() as LoadingScreen
	tree.root.add_child(screen)
	screen._go(map)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bar.start_at(0.0)
	_hint.text = HINTS.pick_random()


func _go(map: String) -> void:
	var warm := WarmUp.new()
	warm.progressed.connect(func(share: float) -> void: _bar.share = share)
	add_child(warm)
	await warm.run(map)
	GameLog.note("Everything ready")
	get_tree().change_scene_to_file(map)
	for i in 4:  # the first frames of a map are slow, so they stay covered
		await get_tree().process_frame
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, UNCOVER_TIME)
	await tween.finished
	queue_free()
