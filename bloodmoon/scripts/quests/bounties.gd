class_name Bounties
extends RefCounted
## The sheriff's list, from data/bounties.txt. Settling one sets `bounty_<id>`, and being paid
## for it `paid_<id>`.

const FILE := "res://data/bounties.txt"
const READ := &"bounties_read"


static func all() -> Array[Sections.Section]:
	return Sections.of(FILE)


static func is_settled(bounty: Sections.Section) -> bool:
	return Chronicle.has_flag("bounty_" + bounty.name)


static func owed() -> Array[Sections.Section]:
	return all().filter(func(each: Sections.Section) -> bool: return is_settled(each) and not Chronicle.has_flag("paid_" + each.name))


## For the journal.
static func in_words() -> String:
	var words := "From the board by the barricade. See Sheriff Haskins when something is off it.\n"
	for bounty in all():
		words += "\n%s  %s. %s" % ["✓" if is_settled(bounty) else "–", bounty.field(&"title"), bounty.text]
	return words
