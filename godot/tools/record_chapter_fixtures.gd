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
## - with `--meta=<id>[,<id>]` (SV-Bowl prompt 02): the metadata of those sub-levels (id, title, happens, source) in
##   `campaign/chapters.json` replaced by the live one in place (the fixture's own line is edited, its other fields and the
##   file's format kept). `story_chapters/chapters.json` is NOT written: it is the TS's chapters as the TS's card layouts
##   were recorded on them (test_story_card_layout reads it); test_summary lists the deliberate differences. A sub-level
##   named here need not be scripted (1.0's script is empty by design) and counts as part of the `--literals` range, which
##   then starts at its function.
## - the `--literals` range may end at the chapter's last sub-level (the entries then run to the end of the file).
## - `--head` (SV-Bowl prompt 03): the range also takes the head of the chapter file, the strings above its first sub-level's
##   function (the level's errand tables, its intro and cast: ch2.gd's ALMS_ERRAND), whose first entries the TS recorded before
##   the first `happens`; only with the chapter's first sub-level in the range.
## - with `--chapter=<n>[,<n>]` (SV-Bowl prompt 13): those levels' `intro` and Professor's aside (`professor`) in
##   `campaign/chapters.json` replaced by the live ones in place (the level's line: its other fields and the file's format
##   kept); `story_chapters/chapters.json` is not written (test_summary lists the deliberate differences).
## `--check`: only compare (exit 1 if a file would change). Without `--meta` the `chapters.json` metadata is not written: a
## change of a title, `happens` or `source` is a separate deliberate act.
## The file format is the dump's: `{"source":...,"cases":[` then one case per line, `]}`; a case through JsJson.stringify.
##
## Named in the commit and in DECISIONS.md whenever it is used; a recorded fixture is never edited by hand.

const ROOT: String = "res://tests/fixtures/campaign/"
const CHAPTERS: String = "res://src/content/campaign/chapters/"
const TESTS: String = "res://tests/unit/test_chapter_scripts.gd"
const META_FILES: Array[String] = ["campaign/chapters.json"]
const FIXTURES: String = "res://tests/fixtures/"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var only: Array[String] = []
	var literals: Array[String] = []
	var meta: Array[String] = []
	var levels: Array[int] = []
	var check: bool = false
	var with_head: bool = false
	for a: String in args:
		if a.begins_with("--only="):
			only.assign(a.substr(7).split(",", false))
		elif a.begins_with("--literals="):
			literals.append(a.substr(11))
		elif a.begins_with("--meta="):
			meta.assign(a.substr(7).split(",", false))
		elif a.begins_with("--chapter="):
			for n: String in a.substr(10).split(",", false):
				levels.append(int(n))
		elif a == "--check":
			check = true
		elif a == "--head":
			with_head = true
		else:
			push_error("record_chapter_fixtures: unknown argument %s" % a)
			quit(2)
			return
	if only.is_empty() and meta.is_empty() and levels.is_empty():
		push_error("record_chapter_fixtures: --only=<id>[,<id>], --meta=<id> or --chapter=<n> is required")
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
	# The metadata the fixtures hold now (before they are rewritten): the literals' anchors may be the old `happens`.
	var old_happens: Dictionary = _fixture_happens()
	var range_ids: Array[String] = []
	range_ids.append_array(meta)
	for id: String in only:
		if not range_ids.has(id):
			range_ids.append(id)
	range_ids.sort_custom(func(a: String, b: String) -> bool: return _order(a) < _order(b))
	for stem: String in literals:
		changed += _literals(tests, stem, range_ids, old_happens, check, with_head)
	for id: String in meta:
		changed += _meta(id, old_happens, check)
	for n: int in levels:
		changed += _chapter_meta(n, check)
	print("record_chapter_fixtures: %s %d file(s)" % ["would change" if check else "wrote", changed])
	quit(1 if check and changed > 0 else 0)


## Sort key of a sub-level id ("1.5" -> 105).
static func _order(id: String) -> int:
	var n: PackedStringArray = id.split(".")
	return int(n[0]) * 100 + int(n[1])


## The `happens` the campaign/chapters.json fixture holds now, by sub-level id.
func _fixture_happens() -> Dictionary:
	var out: Dictionary = {}
	var old: String = FileAccess.get_file_as_string(FIXTURES + "campaign/chapters.json")
	var parsed: Variant = JSON.parse_string(old)
	if parsed is Dictionary:
		for c: Variant in (parsed as Dictionary)["cases"]:
			if c is Dictionary and (c as Dictionary).has("id"):
				out[(c as Dictionary)["id"]] = (c as Dictionary)["happens"]
	return out


## `id`'s metadata in both metadata fixtures replaced by the live sub-level's (the quoted `"id","title","happens","source"`
## run edited in place). 1 per file changed.
func _meta(id: String, old_happens: Dictionary, check: bool) -> int:
	var sub: CampaignTypes.SubLevelDef = _sub_level(id)
	if sub == null:
		push_error("record_chapter_fixtures: no sub-level %s" % id)
		return 0
	var changed: int = 0
	for name: String in META_FILES:
		var path: String = FIXTURES + name
		var old: String = FileAccess.get_file_as_string(path)
		var head: String = "{\"id\":%s,\"title\":" % JsJson.quote(id)
		var at: int = old.find(head)
		if at < 0 or old.find(head, at + 1) >= 0:
			push_error("record_chapter_fixtures: %s: the run for %s is not there exactly once" % [name, id])
			return changed
		# The old run: up to the end of the source string.
		var s_at: int = old.find(",\"source\":", at)
		var end: int = _string_end(old, s_at + 10)
		var fresh: String = "%s%s,\"happens\":%s,\"source\":%s" % [head, JsJson.quote(sub.title), JsJson.quote(sub.happens),
			JsJson.quote(sub.source)]
		var text: String = old.substr(0, at) + fresh + old.substr(end)
		if text == old:
			continue
		changed += 1
		if check:
			print("record_chapter_fixtures: %s would change" % name)
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("record_chapter_fixtures: wrote %s (%s)" % [name, id])
	return changed


## Level `n`'s `intro` and `professor` in campaign/chapters.json replaced by the live chapter's (the run from `"intro":`
## to the end of its string, and from `"professor":` to `,"subLevels":`, edited in place on the level's line). 1 if the
## file changed (or would).
func _chapter_meta(n: int, check: bool) -> int:
	var ch: CampaignTypes.ChapterDef = null
	for c: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if c.number == n:
			ch = c
	if ch == null:
		push_error("record_chapter_fixtures: no level %d" % n)
		return 0
	var name: String = META_FILES[0]
	var path: String = FIXTURES + name
	var old: String = FileAccess.get_file_as_string(path)
	var head: String = "{\"number\":%d," % n
	var at: int = old.find(head)
	if at < 0 or old.find(head, at + 1) >= 0:
		push_error("record_chapter_fixtures: %s: the line of level %d is not there exactly once" % [name, n])
		return 0
	var line_end: int = old.find("\n", at)
	var i_at: int = old.find(",\"intro\":", at)
	var p_at: int = old.find(",\"professor\":", at)
	var s_at: int = old.find(",\"subLevels\":", at)
	if i_at < 0 or p_at < 0 or s_at < 0 or s_at > line_end or not (i_at < p_at and p_at < s_at):
		push_error("record_chapter_fixtures: %s: level %d's intro, professor or subLevels not found" % [name, n])
		return 0
	var i_end: int = _string_end(old, i_at + 9)
	var text: String = old.substr(0, i_at) + ",\"intro\":" + JsJson.quote(ch.intro) + old.substr(i_end, p_at - i_end) \
		+ ",\"professor\":" + JsJson.stringify(ch.professor) + old.substr(s_at)
	if text == old:
		return 0
	if check:
		print("record_chapter_fixtures: %s would change (level %d)" % [name, n])
		return 1
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("record_chapter_fixtures: wrote %s (level %d)" % [name, n])
	return 1


## The index just past the JSON string that starts at `from` (its opening quote).
static func _string_end(text: String, from: int) -> int:
	var k: int = from + 1
	while k < text.length():
		var c: String = text[k]
		if c == "\\":
			k += 2
			continue
		if c == "\"":
			return k + 1
		k += 1
	return text.length()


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
func _literals(tests: GDScript, stem: String, only: Array[String], old_happens: Dictionary, check: bool,
		with_head: bool = false) -> int:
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
	if first_sub == null:
		push_error("record_chapter_fixtures: --literals needs consecutive sub-levels")
		return 0
	var a: int = -1
	var b: int = -1
	for k: int in entries.size():
		var text: String = (entries[k] as Array)[2]
		if a < 0 and (text == first_sub.happens or text == str(old_happens.get(first_sub.id, ""))):
			a = k
		elif a >= 0 and after != null and (text == after.happens or text == str(old_happens.get(after.id, ""))):
			b = k
			break
	if after == null and a >= 0:
		b = entries.size()
	if a < 0 or b < 0:
		push_error("record_chapter_fixtures: the happens of %s or of the sub-level after the last is not in literals/%s.json" % [only[0], stem])
		return 0
	if with_head:
		a = 0
	# The part of the file: from the first named sub-level's function (with `--head`: the file's first line) to the function
	# after the last one.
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
	if with_head:
		begin_line = 1
	if after == null:
		end_line = lines.size() + 1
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
