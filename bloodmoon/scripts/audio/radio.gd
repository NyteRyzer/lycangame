class_name Radio
extends Node
## The car's radio: a song, then somebody talking, then another song. What is said depends on
## what has happened, and is written out on the screen. It stays on from one map to the next.

const WORDS := "res://data/radio.txt"
const SONGS: Array[StringName] = [&"radio_country", &"radio_rock"]
const VOICES: Dictionary[String, StringName] = {"high": &"murmur_high", "low": &"murmur_low", "dead": &"murmur_high"}
const LOUD := -14.0
## Seconds a line stays, before its length is counted.
const LINE_TIME := 2.2
const PER_LETTER := 0.045

static var on := true
static var _heard: Dictionary[StringName, int] = {}
static var _song := 0

var _playing: Node
var _left := 0.0
var _lines: PackedStringArray = []
var _voice := ""
var _running := false


## Called as somebody gets in or out.
func run(running: bool) -> void:
	_running = running
	_quieten()
	if _running and on:
		_begin_song()


func switch() -> void:
	on = not on
	Sounds.here(get_tree(), &"light", -10.0, 0.8, &"Effects")
	_quieten()
	if on:
		_begin_song()
	var hud := Hud.of(self)
	if hud:
		hud.say("Radio on: WHCR 88.7" if on else "Radio off")


## What would be said next, or nothing. Counts as heard.
static func next_talk() -> Sections.Section:
	var best: Sections.Section = null
	for talk in Sections.of(WORDS):
		if not Conditions.met(talk.field(&"when")):
			continue
		var times: int = _heard.get(talk.name, 0)
		if talk.field(&"only") and times >= talk.field(&"only").to_int():
			continue
		if best == null or times < _heard.get(best.name, 0):
			best = talk
	if best:
		_heard[best.name] = _heard.get(best.name, 0) + 1
	return best


static func forget() -> void:
	_heard.clear()


func _process(delta: float) -> void:
	if not _running or not on:
		return
	_left -= delta
	if _left > 0.0:
		return
	if _lines:
		_say(_lines[0])
		_lines.remove_at(0)
	elif _voice:
		_begin_song()
	else:
		_begin_talk()


func _begin_song() -> void:
	_quieten()
	_voice = ""
	_song = (_song + 1) % SONGS.size()
	_play(SONGS[_song], LOUD)
	_left = Sounds.between(34.0, 40.0)


func _begin_talk() -> void:
	var talk := next_talk()
	if talk == null:
		_begin_song()
		return
	_quieten()
	_voice = talk.field(&"voice", "low")
	_lines = talk.text.split("\n", false)
	Sounds.here(get_tree(), &"choose", -22.0, 1.4, &"Effects")
	_play(VOICES[_voice], LOUD - 3.0)
	if _voice == "dead":
		Sounds.here(get_tree(), &"wail", -20.0, 0.8, &"Effects")
	_left = 0.0


func _say(line: String) -> void:
	_left = LINE_TIME + line.length() * PER_LETTER
	var hud := Hud.of(self)
	if hud:
		hud.say(line, _left)


func _play(name: StringName, loud: float) -> void:
	_playing = Sounds.all_around(self, name, loud, &"Effects")


func _quieten() -> void:
	_lines = []
	if is_instance_valid(_playing):
		_playing.queue_free()
	_playing = null
