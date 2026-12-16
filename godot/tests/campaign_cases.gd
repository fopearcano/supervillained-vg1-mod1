class_name CampaignCases
extends RefCounted
## The campaign tests' helpers (test_campaign.gd, test_band.gd, test_dream_costume.gd): a scratch storage standing for
## the TS tests' memory localStorage, the harness's fixed clock, chapters built from the fixture
## (scripts/godot/dump/campaign_rules.dump.ts, `progression`), and a deep comparison of JSON-like values.

## Where the tests' storage lives (Storage.dir), emptied before and removed after each test that uses it.
const SCRATCH: String = "user://test-storage/campaign/"
const GAME_DIR: String = "user://storage/"
## The harness's Date.now() (scripts/harness.mjs FIXED_NOW, Date.UTC(2026, 0, 1, 12, 0, 0)).
const FIXED_NOW: float = 1767268800000

## The TS tests' `memoryStorage()`: an empty storage (a scratch folder) and the fixed clock.
static func begin() -> void:
	wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	CampaignSave.clock = func() -> float: return FIXED_NOW

## The game's storage and clock back, the scratch folder gone.
static func end() -> void:
	wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = GAME_DIR
	CampaignSave.clock = Callable()

static func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	DirAccess.remove_absolute(path)

## localStorage.setItem('supervillained:' + key, text); null removes it.
static func put(key: String, text: Variant) -> void:
	var path: String = Storage.path_of(key)
	if text == null:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer((text as String).to_utf8_buffer())
	f.close()

## localStorage.getItem('supervillained:' + key): the text, or null.
static func item(key: String) -> Variant:
	var path: String = Storage.path_of(key)
	if not FileAccess.file_exists(path):
		return null
	return FileAccess.get_file_as_string(path)

## JSON.parse(localStorage.getItem(...)!): the item parsed (JsJson), or null when there is none.
static func parsed(key: String) -> Variant:
	var t: Variant = item(key)
	return null if t == null else JsJson.parse(t)

## The stored items' keys (`mem.size`, `mem.has`).
static func keys() -> Array[String]:
	var out: Array[String] = []
	if DirAccess.dir_exists_absolute(Storage.dir):
		for f: String in DirAccess.get_files_at(Storage.dir):
			if f.ends_with(".json"):
				out.append(f.trim_suffix(".json"))
	out.sort()
	return out

## Chapters as the fixture holds them ({number, title, subLevels: [{id, title}]}): ChapterDefs with those fields.
static func chapters(list: Array) -> Array[CampaignTypes.ChapterDef]:
	var out: Array[CampaignTypes.ChapterDef] = []
	for c: Dictionary in list:
		var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
		ch.number = int(c["number"])
		ch.title = str(c["title"])
		for s: Dictionary in c["subLevels"]:
			ch.sub_levels.append(CampaignTypes.SubLevelDef.new(str(s["id"]), str(s["title"])))
		out.append(ch)
	return out

## Where `got` differs from `want` (JSON-like values, as a fixture holds them): "" when they are the same. Objects are
## compared key-order free, or with their keys in the same order when `ordered` (what is saved: JSON.stringify writes an
## object's keys in its own order); a whole number (and the zeros, by sign) exactly, any other number within
## check_near's rule (any NaN equals any NaN); strings, booleans and null exactly; a String and a StringName alike.
static func diff(got: Variant, want: Variant, path: String = "", ordered: bool = false) -> String:
	var tw: int = typeof(want)
	var tg: int = typeof(got)
	match tw:
		TYPE_NIL:
			return "" if tg == TYPE_NIL else "%s: expected null, got %s" % [path, str(got)]
		TYPE_BOOL:
			return "" if tg == TYPE_BOOL and got == want else "%s: expected %s, got %s" % [path, str(want), str(got)]
		TYPE_FLOAT, TYPE_INT:
			if tg != TYPE_FLOAT and tg != TYPE_INT:
				return "%s: expected the number %s, got %s" % [path, str(want), str(got)]
			var w: float = float(want)
			var g: float = float(got)
			var whole: bool = is_finite(w) and w == floorf(w)
			var same: bool = JsNumber.raw(g) == JsNumber.raw(w) if whole else TestCase.near(g, w)
			return "" if same else "%s: expected %s (%s), got %s (%s)" % [path, str(w), JsNumber.bits(w), str(g), JsNumber.bits(g)]
		TYPE_STRING, TYPE_STRING_NAME:
			if tg != TYPE_STRING and tg != TYPE_STRING_NAME:
				return "%s: expected the string \"%s\", got %s" % [path, str(want), str(got)]
			return "" if str(got) == str(want) else "%s: expected \"%s\", got \"%s\"" % [path, str(want), str(got)]
		TYPE_ARRAY:
			if tg != TYPE_ARRAY:
				return "%s: expected an array, got %s" % [path, str(got)]
			var a: Array = got
			var b: Array = want
			if a.size() != b.size():
				return "%s: expected %d items, got %d (%s)" % [path, b.size(), a.size(), str(got)]
			for k: int in b.size():
				var d: String = diff(a[k], b[k], "%s[%d]" % [path, k], ordered)
				if d != "":
					return d
			return ""
		TYPE_DICTIONARY:
			if tg != TYPE_DICTIONARY:
				return "%s: expected an object, got %s" % [path, str(got)]
			var a: Dictionary = got
			var b: Dictionary = want
			for k: Variant in b:
				if not a.has(k):
					return "%s: missing key %s" % [path, str(k)]
			for k: Variant in a:
				if not b.has(k):
					return "%s: extra key %s" % [path, str(k)]
			if ordered and key_list(a) != key_list(b):
				return "%s: keys in the order %s, expected %s" % [path, str(key_list(a)), str(key_list(b))]
			for k: Variant in b:
				var d: String = diff(a[k], b[k], "%s.%s" % [path, str(k)], ordered)
				if d != "":
					return d
			return ""
	return "%s: unexpected %s" % [path, str(want)]

## The keys of an object in order (a JS object's own key order, where the TS's order matters).
static func key_list(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in d:
		out.append(str(k))
	return out
