class_name Papers
extends RefCounted
## The twelve papers lying about the county. Read from data/papers.txt. Every fourth one found
## teaches something.

const FILE := "res://data/papers.txt"
const TEACHES := 4


static func all() -> Array[Sections.Section]:
	return Sections.of(FILE)


static func found() -> Array[Sections.Section]:
	return all().filter(func(each: Sections.Section) -> bool: return has(each.name))


static func has(id: StringName) -> bool:
	return Chronicle.has_flag(_flag(id))


static func named(id: StringName) -> Sections.Section:
	for paper in all():
		if paper.name == id:
			return paper
	return null


static func add(id: StringName) -> void:
	if has(id) or named(id) == null:
		return
	Chronicle.set_flag(_flag(id))
	if found().size() % TEACHES == 0:
		Chronicle.earn_point()


static func _flag(id: StringName) -> StringName:
	return StringName("paper_%s" % id)
