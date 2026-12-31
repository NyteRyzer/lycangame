class_name Sections
extends RefCounted
## Reads the game's plain text files: a [kind name] heading, then `key: value` lines, and
## everything else is that section's text. Lines that start with # are notes.

class Section:
	extends RefCounted
	var kind: StringName
	var name: StringName
	var fields: Dictionary[StringName, String] = {}
	var text := ""

	func field(key: StringName, otherwise := "") -> String:
		return fields.get(key, otherwise)

static var _read: Dictionary[String, Array] = {}


static func of(path: String) -> Array[Section]:
	var out: Array[Section] = []
	out.assign(_read.get_or_add(path, _parse(FileAccess.get_file_as_string(path))) as Array)
	return out


static func _parse(words: String) -> Array[Section]:
	var out: Array[Section] = []
	var key := RegEx.create_from_string("^([a-z_]+): ?(.*)$")
	for line in words.split("\n"):
		line = line.strip_edges()
		if line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			var section := Section.new()
			var heading := line.substr(1, line.length() - 2).split(" ", false)
			section.kind = heading[0]
			section.name = heading[1] if heading.size() > 1 else ""
			out.append(section)
			continue
		if out.is_empty():
			continue
		var found := key.search(line)
		if found:
			out[-1].fields[found.get_string(1)] = found.get_string(2)
		else:
			out[-1].text = (out[-1].text + "\n" + line).strip_edges(true, false)
	for section in out:
		section.text = section.text.strip_edges()
	return out
