class_name SaveFile
extends RefCounted
## Writes the Chronicle to disk and reads it back.
##
## A save goes to a new file first and then takes the old one's place, and the old one is
## kept as a spare. Losing power halfway can cost one save, never both.

static var path := "user://save.json"


static func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(_spare())


static func write() -> bool:
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(Chronicle.to_dictionary(), "\t"))
	var written := file.get_error() == OK
	file.close()
	if not written:
		return false
	if not _parse(path).is_empty():
		DirAccess.rename_absolute(path, _spare())
	return DirAccess.rename_absolute(fresh, path) == OK


## False if there is nothing that can be read. The Chronicle is then left as it was.
static func read() -> bool:
	for from: String in [path, _spare()]:
		var data := _parse(from)
		if data:
			Chronicle.from_dictionary(data)
			return true
	return false


static func remove() -> void:
	for each: String in [path, _spare(), path + ".new"]:
		if FileAccess.file_exists(each):
			DirAccess.remove_absolute(each)


static func _spare() -> String:
	return path + ".bak"


static func _parse(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var json := JSON.new()  # unlike JSON.parse_string, says nothing about a broken file
	if json.parse(FileAccess.get_file_as_string(from)) != OK or not json.data is Dictionary:
		return {}
	var data := json.data as Dictionary
	return data if int(data.get("version", 0)) in range(1, Chronicle.VERSION + 1) else {}
