extends SceneTree
## npm run godot:licenses              godot/LICENSES.txt, the licences the game ships (every export packs it:
##                                     the presets' include_filter), written from the engine that runs this tool
## npm run godot:licenses -- --check   the same made in memory and compared with what is committed (exit 1 if stale)
##   godot --headless --path godot -s res://tools/write_licenses.gd [-- --check]
##
## New, no TS twin (docs/godot-port/phases/17-platforms-release.md, outputs). Godot is MIT-licensed and asks that its
## notice and its third-party components' notices travel with a game made with it ("Complying with licenses" in
## Godot's documentation); the game's pixel font, Press Start 2P, is under the SIL Open Font License, whose text must
## travel with the font (godot/art-baked/font/OFL.txt, the TS's src/core/assets/fonts/OFL.txt). The file holds, in this
## order: Godot's own licence (`Engine.get_license_text()`), every third-party component with its files, copyright
## lines and licence (`Engine.get_copyright_info()`), the text of each of those licences (`Engine.get_license_info()`,
## by name), then the font's OFL. Written by the editor binary, so it lists the components of the editor build, a
## superset of an export template's. A new Godot version changes it: `--check` (in verify) fails until it is run
## again. No visible credits line in the game unless the owner asks for one (docs/godot-port/README.md, section 11,
## question 8).

const OUT: String = "res://LICENSES.txt"
const OFL: String = "res://art-baked/font/OFL.txt"
const RULE: String = "================================================================================"


func _init() -> void:
	quit(2)
	var check: bool = OS.get_cmdline_user_args().has("--check")
	if not FileAccess.file_exists(OFL):
		push_error("write_licenses: no %s" % OFL)
		return
	var text: String = _text(FileAccess.get_file_as_string(OFL))
	# Text decoded twice shows as "Â" or "Ã" before a second non-ASCII character: never in a notice.
	var garbled: RegEx = RegEx.create_from_string("[\\x{00C2}\\x{00C3}][\\x{0080}-\\x{00BF}]")
	if garbled.search(text) != null:
		push_error("write_licenses: a notice is garbled (UTF-8 read as Latin-1): %s" % garbled.search(text).get_string())
		return
	var old: String = FileAccess.get_file_as_string(OUT) if FileAccess.file_exists(OUT) else ""
	if old == text:
		print("write_licenses: godot/LICENSES.txt is up to date (%d lines)" % text.count("\n"))
		quit(0)
		return
	if check:
		print("write_licenses: godot/LICENSES.txt is stale (npm run godot:licenses)")
		quit(1)
		return
	var f: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if f == null:
		push_error("write_licenses: cannot write %s" % OUT)
		return
	f.store_string(text)
	f.close()
	print("write_licenses: wrote godot/LICENSES.txt (%d lines)" % text.count("\n"))
	quit(0)


func _text(ofl: String) -> String:
	var v: Dictionary = Engine.get_version_info()
	var lines: PackedStringArray = []
	lines.append("SUPERVILLAINED: the licences of the software the game is made with and of its font")
	lines.append("")
	lines.append("The game is made with the Godot Engine %s (https://godotengine.org), which is MIT-licensed, and" % v.get("string", ""))
	lines.append("shows its text in the font Press Start 2P, under the SIL Open Font License 1.1. Both notices follow,")
	lines.append("with those of the third-party components the engine includes.")
	lines.append("")
	lines.append(RULE)
	lines.append("Godot Engine")
	lines.append(RULE)
	lines.append("")
	lines.append(Engine.get_license_text().strip_edges())
	lines.append("")
	lines.append(RULE)
	lines.append("Third-party components of the Godot Engine")
	lines.append(RULE)
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(String(component.get("name", "")))
		for part: Dictionary in component.get("parts", []):
			var files: PackedStringArray = part.get("files", PackedStringArray())
			if not files.is_empty():
				lines.append("  Files: " + ", ".join(files))
			for c: String in part.get("copyright", PackedStringArray()):
				lines.append("  Copyright: " + c)
			lines.append("  License: " + String(part.get("license", "")))
	lines.append("")
	lines.append(RULE)
	lines.append("The licences of the third-party components")
	lines.append(RULE)
	# By name, as text (keys that are StringNames would sort by identity), each with its own key's text, read as the
	# UTF-8 it is (the engine hands these bodies over decoded as Latin-1: "©" came out as "Â©").
	var licenses: Dictionary = Engine.get_license_info()
	var texts: Dictionary[String, String] = {}
	for key: Variant in licenses:
		texts[String(key)] = _as_utf8(String(licenses[key]))
	var names: Array[String] = []
	names.assign(texts.keys())
	names.sort()
	for license_name: String in names:
		lines.append("")
		lines.append("License: " + license_name)
		lines.append("")
		lines.append(texts[license_name].strip_edges())
	lines.append("")
	lines.append(RULE)
	lines.append("Press Start 2P (the game's pixel font)")
	lines.append(RULE)
	lines.append("")
	lines.append(ofl.replace("\r\n", "\n").strip_edges())
	return "\n".join(lines) + "\n"


## A text whose every character is a byte (UTF-8 read as Latin-1) read again as UTF-8; any other text as it is, and
## one whose bytes are no UTF-8 too.
static func _as_utf8(raw: String) -> String:
	var bytes: PackedByteArray = PackedByteArray()
	for i: int in raw.length():
		var c: int = raw.unicode_at(i)
		if c > 255:
			return raw
		bytes.append(c)
	var text: String = bytes.get_string_from_utf8()
	return text if text.to_utf8_buffer() == bytes else raw
