extends SceneTree
## npm run record-chapters -- --only=1.3[,1.4...] [--literals=ch1] [--check]
##   godot --headless --path godot -s res://tools/record_chapter_fixtures.gd -- --only=1.3 --literals=ch1
##
## New since the switch-over (SV-Bowl prompt 01; docs/baselines/README.md, "Behaviour changes"): the chapters' frozen
## goldens (tests/fixtures/campaign/{skeleton,text,literals}) were recorded from the TypeScript game, and no Godot-side
## recorder existed. A deliberate change of a scene's script is re-recorded here, for the sub-levels named and no others:
## - `skeleton/<id>.json`: the script built with S recording, exactly as test_chapter_scripts.gd builds it (SvRandom seeded
##   with 1), one case a line, then the `{"script": [...]}` case;
## - `text/<id>.json`: the player-facing strings derived from those records (the test's `text_of`);
## - with `--literals=<chapter file stem>`: the entries of `literals/<stem>.json` that belong to the sub-levels named
##   (from the entry holding the first one's `happens` text up to the entry holding the next sub-level's `happens`)
##   replaced by the uppercase string literals of those sub-levels' own part of the chapter file, in the file's order,
##   numbered by their line in the .gd file (the other entries keep the TS's provenance). A sub-level's part of the file
##   runs from its `static func _sub_<N>_<M>()` to the next sub-level's. The result is stable: recording again changes
##   nothing.
## `--check`: only compare (exit 1 if a file would change). The `chapters.json` metadata (id, title, happens, source) is not
## written: a change of those is a separate deliberate act (it also moves story_chapters/chapters.json).
## The file format is the dump's: `{"source":...,"cases":[` then one case per line, `]}`; a case through JsJson.stringify.
##
## Named in the commit and in DECISIONS.md whenever it is used; a recorded fixture is never edited by hand.

const ROOT: String = "res://tests/fixtures/campaign/"
const CHAPTERS: String = "res://src/content/campaign/chapters/"
const TESTS: String = "res://tests/unit/test_chapter_scripts.gd"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var only: Array[String] = []
	var literals: Array[String] = []
	var check: bool = false
	for a: String in args:
		if a.begins_with("--only="):
			only.assign(a.substr(7).split(",", false))
		elif a.begins_with("--literals="):
			literals.append(a.substr(11))
		elif a == "--check":
			check = true
		else:
			push_error("record_chapter_fixtures: unknown argument %s" % a)
			quit(2)
			return
	if only.is_empty():
		push_error("record_chapter_fixtures: --only=<id>[,<id>] is required")
		quit(2)
		return
	var tests: GDScript = load(TESTS)
	var changed: int = 0
	for id: String in only:
		var sub: CampaignTypes.SubLevelDef = _sub_level(id)
		if sub == null or sub.green_zone != 0:
			push_error("record_chapter_fixtures: no scripted sub-level %s" % id)
			quit(2)
			return
		var rec: Dictionary = tests.call("_record", sub.script_fn)
		var cases: Array = (rec["records"] as Array).duplicate()
		cases.append({"script": rec["script"]})
		changed += _write("skeleton/%s.json" % id, cases, check)
		changed += _write("text/%s.json" % id, tests.call("text_of", rec["records"], rec["script"]), check)
	for stem: String in literals:
		changed += _literals(tests, stem, only, check)
	print("record_chapter_fixtures: %s %d file(s)" % ["would change" if check else "wrote", changed])
	quit(1 if check and changed > 0 else 0)


func _sub_level(id: String) -> CampaignTypes.SubLevelDef:
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			if s.id == id:
				return s
	return null


## Writes `cases` into the fixture `name` (its `source` kept); 1 if the file changed (or would), else 0.
func _write(name: String, cases: Array, check: bool) -> int:
	var path: String = ROOT + name
	var old: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var source: String = _source_of(old, "src/content/campaign/chapters/ch%s.ts" % name.get_file().get_basename().get_slice(".", 0))
	var lines: PackedStringArray = []
	for c: Variant in cases:
		lines.append(JsJson.stringify(c))
	var text: String = "{\"source\":%s,\"cases\":[\n%s\n]}\n" % [JsJson.quote(source), ",\n".join(lines)]
	if text == old:
		return 0
	if check:
		print("record_chapter_fixtures: %s would change" % name)
		return 1
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("record_chapter_fixtures: wrote %s (%d cases)" % [name, cases.size()])
	return 1


func _source_of(old: String, fallback: String) -> String:
	if old != "":
		var parsed: Variant = JSON.parse_string(old)
		if parsed is Dictionary and (parsed as Dictionary).get("source") is String:
			return (parsed as Dictionary)["source"]
	return fallback


## The literal entries of `<stem>.json` that belong to the sub-levels `only` (one chapter, consecutive) replaced by those of
## their part of `<stem>.gd`.
func _literals(tests: GDScript, stem: String, only: Array[String], check: bool) -> int:
	var path: String = ROOT + "literals/%s.json" % stem
	var old: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(old)
	var entries: Array = (parsed as Dictionary)["cases"]
	var src: String = FileAccess.get_file_as_string(CHAPTERS + stem + ".gd")
	var lits: Array = tests.call("string_literals", src)
	# The anchors: the first sub-level's `happens`, and the `happens` of the sub-level after the last one.
	var first_sub: CampaignTypes.SubLevelDef = _sub_level(only[0])
	var last_sub: CampaignTypes.SubLevelDef = _sub_level(only[only.size() - 1])
	var after: CampaignTypes.SubLevelDef = null
	var ch: CampaignTypes.ChapterDef = null
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if c.sub_levels.has(last_sub):
			ch = c
	if ch != null:
		var k: int = ch.sub_levels.find(last_sub)
		if k + 1 < ch.sub_levels.size():
			after = ch.sub_levels[k + 1]
	if first_sub == null or after == null:
		push_error("record_chapter_fixtures: --literals needs consecutive sub-levels that are not the chapter's last")
		return 0
	var a: int = -1
	var b: int = -1
	for k: int in entries.size():
		var text: String = (entries[k] as Array)[2]
		if a < 0 and text == first_sub.happens:
			a = k
		elif a >= 0 and text == after.happens:
			b = k
			break
	if a < 0 or b < 0:
		push_error("record_chapter_fixtures: the happens of %s or of the sub-level after the last is not in literals/%s.json" % [only[0], stem])
		return 0
	# The part of the file: from the first named sub-level's function to the function after the last one.
	var begin_line: int = 0
	var end_line: int = 0
	var lines: PackedStringArray = src.split("\n")
	var n_first: PackedStringArray = only[0].split(".")
	var n_last: PackedStringArray = only[only.size() - 1].split(".")
	var head: String = "static func _sub_%s_%s()" % [n_first[0], n_first[1]]
	var next: String = "static func _sub_%s_%s()" % [n_last[0], str(int(n_last[1]) + 1)]
	for k: int in lines.size():
		if lines[k].begins_with(head):
			begin_line = k + 1
		elif lines[k].begins_with(next):
			end_line = k + 1
	if begin_line == 0 or end_line <= begin_line:
		push_error("record_chapter_fixtures: no part of %s for %s" % [stem, ",".join(only)])
		return 0
	var mine: Array = []
	for l: Dictionary in lits:
		var text: String = l["text"]
		var line: int = int(l["line"])
		if line < begin_line or line >= end_line:
			continue
		if text.to_upper() != text or text.strip_edges() == "" or not _has_letter(text) or text.begins_with("#"):
			continue
		mine.append([float(line), "s", text])
	var out: Array = []
	out.append_array(entries.slice(0, a))
	out.append_array(mine)
	out.append_array(entries.slice(b))
	var source: String = str((parsed as Dictionary)["source"])
	var rows: PackedStringArray = []
	for e: Variant in out:
		rows.append(JsJson.stringify(e))
	var text_out: String = "{\"source\":%s,\"cases\":[\n%s\n]}\n" % [JsJson.quote(source), ",\n".join(rows)]
	if text_out == old:
		return 0
	if check:
		print("record_chapter_fixtures: literals/%s.json would change" % stem)
		return 1
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text_out)
	f.close()
	print("record_chapter_fixtures: wrote literals/%s.json (%d entries replaced by %d)" % [stem, b - a, mine.size()])
	return 1


static func _has_letter(s: String) -> bool:
	for k: int in s.length():
		var c: int = s.unicode_at(k)
		if c >= 65 and c <= 90:
			return true
	return false
