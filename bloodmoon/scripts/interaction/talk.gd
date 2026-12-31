class_name Talk
extends RefCounted
## A conversation with choices, read from data/talk/. One file per person:
##
##   [start]
##   if met_dale -> again          jumps when a condition holds
##   DALE: You're not from here.   a line; "> text" describes instead
##   do met_dale clue:claw_marks   an effect, see Effects
##   ? Ask about Joanna -> joanna {!clue:jacket}     a choice, and when it is offered
##   -> start                      carries on somewhere else. "-> end" stops
##
## Choices written together are offered together. A section that runs out ends the talk.

const START := &"start"
const END := &"end"

class Step:
	extends RefCounted
	enum Kind { LINE, CHOICE, EFFECT, JUMP }
	var kind := Kind.LINE
	var speaker := ""
	var text := ""
	var to := &""
	var when := ""

static var _read: Dictionary[String, Talk] = {}

var sections: Dictionary[StringName, Array] = {}


static func from(path: String) -> Talk:
	if not _read.has(path):
		var talk := Talk.new()
		talk._parse(FileAccess.get_file_as_string(path))
		_read[path] = talk
	return _read[path]


## Goes through the whole conversation. Await it. False if something cut it short.
func play(hud: Hud) -> bool:
	hud.take_interruption()
	var section := START
	var at := 0
	while section != END and sections.has(section):
		var steps := sections[section]
		if at >= steps.size():
			break
		var step := steps[at] as Step
		match step.kind:
			Step.Kind.JUMP:
				if Conditions.met(step.when):
					section = step.to
					at = 0
				else:
					at += 1
			Step.Kind.EFFECT:
				Effects.apply(step.text)
				at += 1
			Step.Kind.LINE:
				var lines: Array[SpokenLine] = []
				while at < steps.size() and (steps[at] as Step).kind == Step.Kind.LINE:
					var line := SpokenLine.new()
					line.speaker = (steps[at] as Step).speaker
					line.text = (steps[at] as Step).text
					lines.append(line)
					at += 1
				hud.show_lines(lines)
				await hud.closed
			Step.Kind.CHOICE:
				var offered: Array[Step] = []
				while at < steps.size() and (steps[at] as Step).kind == Step.Kind.CHOICE:
					if Conditions.met((steps[at] as Step).when):
						offered.append(steps[at])
					at += 1
				if offered.is_empty():
					continue
				var words: Array[String] = []
				for each in offered:
					words.append(each.text)
				var picked: int = await hud.ask(words)
				if picked >= 0:
					section = offered[picked].to
					at = 0
		if hud.take_interruption():
			return false
	return true


func _parse(words: String) -> void:
	var here := START
	for line in words.split("\n"):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			here = StringName(line.substr(1, line.length() - 2))
			sections[here] = []
			continue
		sections.get_or_add(here, []).append(_step(line))


func _step(line: String) -> Step:
	var step := Step.new()
	if line.begins_with("? "):
		step.kind = Step.Kind.CHOICE
		var rest := line.substr(2)
		if rest.ends_with("}"):
			step.when = rest.get_slice("{", 1).trim_suffix("}")
			rest = rest.get_slice("{", 0).strip_edges()
		step.text = rest.get_slice(" -> ", 0)
		step.to = StringName(rest.get_slice(" -> ", 1))
	elif line.begins_with("do "):
		step.kind = Step.Kind.EFFECT
		step.text = line.substr(3)
	elif line.begins_with("if ") or line.begins_with("-> "):
		step.kind = Step.Kind.JUMP
		step.when = line.get_slice("-> ", 0).trim_prefix("if ").strip_edges()
		step.to = StringName(line.get_slice("-> ", 1).strip_edges())
	elif line.begins_with("> "):
		step.text = line.substr(2)
	else:
		step.speaker = line.get_slice(": ", 0)
		step.text = line.substr(step.speaker.length() + 2)
	return step
