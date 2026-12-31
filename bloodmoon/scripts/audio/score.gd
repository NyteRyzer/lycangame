class_name Score
extends Node
## The music. There is one of these for the whole game, outside the maps, so that a piece
## carries on from one to the next. Anybody can say what should be playing.

const QUIET := -60.0

static var _self: Score

var _playing: Dictionary[StringName, AudioStreamPlayer] = {}
var _wanted := &""
var _loud := 0.0
var _fade := 2.0


## Fades to this piece, or to nothing. Asking for what already plays changes nothing.
static func want(tree: SceneTree, piece: StringName, loud := -8.0, fade := 2.5) -> void:
	if not is_instance_valid(_self):
		_self = Score.new()
		_self.name = "Score"
		_self.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_self)
	_self._loud = loud
	_self._fade = fade
	if _self._wanted == piece:
		return
	_self._wanted = piece


static func now() -> StringName:
	return _self._wanted if is_instance_valid(_self) else &""


func _process(delta: float) -> void:
	if _wanted and _wanted not in _playing:
		_playing[_wanted] = Sounds.all_around(self, _wanted, QUIET, &"Music")
	for piece: StringName in _playing.keys():
		var speaker := _playing[piece]
		var to := db_to_linear(_loud) if piece == _wanted else 0.0
		var level := move_toward(db_to_linear(speaker.volume_db), to, delta / maxf(_fade, 0.05) * db_to_linear(-6.0))
		speaker.volume_db = linear_to_db(maxf(level, 0.001))
		if piece != _wanted and level <= 0.0:
			speaker.queue_free()
			_playing.erase(piece)
