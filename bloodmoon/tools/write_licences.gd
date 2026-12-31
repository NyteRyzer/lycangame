extends SceneTree
## Writes the credits and licences that go into every download:
##   godot --headless --path . -s res://tools/write_licences.gd -- /somewhere/Licences.txt
func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	var line := "\n" + "=".repeat(78) + "\n"
	f.store_string("BLOODMOON 0.7: credits and licences\n\n")
	f.store_string("""Models and animation by Quaternius (https://quaternius.com), released under CC0 1.0
(public domain): Universal Base Characters, Universal Animation Library 2 and
Downtown City MegaKit. Everything else, sound and music included, was made for
this game.

Fonts: Barlow Condensed, Bebas Neue, Alfa Slab One and Covered By Your Grace
(SIL Open Font License 1.1); Special Elite and Yellowtail (Apache License 2.0).
Their licences are below.

Made with Godot Engine (https://godotengine.org). Its licence, and those of the
libraries inside it, are below.
""")
	for font: String in ["barlow_condensed", "bebas_neue", "alfa_slab_one", "covered_by_your_grace", "special_elite", "yellowtail"]:
		f.store_string(line + "Font: " + font.capitalize() + line + "\n" + FileAccess.get_file_as_string("res://assets/fonts/%s_LICENSE.txt" % font).strip_edges() + "\n")
	f.store_string(line + "Godot Engine" + line + "\n" + Engine.get_license_text().strip_edges() + "\n")
	f.store_string(line + "Parts of Godot Engine" + line)
	for part: Dictionary in Engine.get_copyright_info():
		f.store_string("\n" + part.name + "\n")
		for p: Dictionary in part.parts:
			for c: String in p.copyright: f.store_string("    Copyright (c) " + c + "\n")
			f.store_string("    Licence: " + p.license + "\n")
	var texts := Engine.get_license_info()
	for name: String in texts: f.store_string(line + name + line + "\n" + (texts[name] as String).strip_edges() + "\n")
	f.close(); quit()
