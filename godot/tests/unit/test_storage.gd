extends TestCase
## Storage (godot/src/core/state/storage.gd), Godot-only: the files that stand for localStorage. The TS's own storage
## cases (no localStorage, a throwing one) are in test_settings.gd; here the file side: a missing file, text that is no
## JSON, a round trip of every JSON value, remove, the folder made on the first write, what JSON.stringify refuses or
## leaves undefined.
## Each test works in a scratch folder (user://test-storage/storage/), removed after.
## Phase 17: the web import of the TS game's localStorage items (Storage.import_legacy_once), through a stand-in for the
## page's localStorage (Storage.legacy_items): what it brings, what it leaves, its mark, once and never again.

const SCRATCH: String = "user://test-storage/storage/"
const GAME_DIR: String = "user://storage/"

func _begin() -> void:
	_wipe("user://test-storage/storage/")
	Storage.dir = SCRATCH
	Storage.legacy_items = Callable()
	Storage._import_checked = ""

func _end() -> void:
	Storage.legacy_items = Callable()
	Storage._import_checked = ""
	_wipe("user://test-storage/storage/")
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = GAME_DIR

static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)

func _write(key: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var f: FileAccess = FileAccess.open(Storage.path_of(key), FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

func test_the_game_folder_and_file_names() -> void:
	check_eq(GAME_DIR, "user://storage/", "the game's folder")
	var saved: String = Storage.dir
	Storage.dir = GAME_DIR
	check_eq(Storage.path_of("settings"), "user://storage/settings.json")
	Storage.dir = saved

func test_a_missing_item_gives_the_fallback() -> void:
	_begin()
	check_eq(Storage.get_value("nothing", 42.0), 42.0)
	check(Storage.get_value("nothing", null) == null, "null fallback")
	check(not DirAccess.dir_exists_absolute(SCRATCH), "reading makes no folder")
	_end()

func test_text_that_is_no_json_gives_the_fallback() -> void:
	_begin()
	for text: String in ["", "{not json", "01", "[1,]", "undefined", "NaN", "{\"a\":1} x"]:
		_write("bad", text.to_utf8_buffer())
		check_eq(Storage.get_value("bad", "fallback"), "fallback", text)
	# Bytes that are no UTF-8 read as U+FFFD (nothing logged): still no JSON.
	_write("bad", PackedByteArray([0x7B, 0xFF, 0x7D]))
	check_eq(Storage.get_value("bad", "fallback"), "fallback", "invalid UTF-8")
	# A string with invalid UTF-8 inside: U+FFFD.
	_write("odd", PackedByteArray([0x22, 0x61, 0xFF, 0x62, 0x22]))
	check_eq(Storage.get_value("odd", "fallback"), "a�b", "U+FFFD in a string")
	_end()

func test_round_trips_every_json_value() -> void:
	_begin()
	var values: Array = [null, true, false, 0.0, -1.0, 0.25, 0.7, 1.0 / 3.0, 1e21, "x", "é \" \\ \n", [], {}, [1.0, "a", null, [true]],
		{"b": 1.0, "a": {"c": [2.0, 3.5]}, "2": "index"}]
	for v: Variant in values:
		Storage.set_value("v", v)
		var back: Variant = Storage.get_value("v", "missing")
		check(typeof(back) == typeof(v) and back == v, "%s came back as %s" % [JsJson.stringify(v), str(back)])
	# The file holds JSON.stringify's text.
	Storage.set_value("v", {"muted": true, "music": 0.5, "lives": 3.0})
	check_eq(FileAccess.get_file_as_string(Storage.path_of("v")), "{\"muted\":true,\"music\":0.5,\"lives\":3}")
	check(not FileAccess.file_exists(Storage.path_of("v") + ".tmp"), "no temporary file is left")
	_end()

func test_remove_forgets_an_item() -> void:
	_begin()
	Storage.set_value("gone", 5.0)
	check_eq(Storage.get_value("gone", 0.0), 5.0)
	Storage.remove("gone")
	check_eq(Storage.get_value("gone", 0.0), 0.0)
	Storage.remove("gone")
	Storage.remove("never")
	_end()

func test_the_folder_is_made_on_the_first_write() -> void:
	_begin()
	Storage.dir = SCRATCH + "deep/er/"
	check(not DirAccess.dir_exists_absolute(Storage.dir), "no folder yet")
	Storage.set_value("k", "v")
	check(DirAccess.dir_exists_absolute(Storage.dir), "the folder exists")
	check_eq(Storage.get_value("k", ""), "v")
	_end()

func test_what_json_stringify_refuses_or_leaves_undefined() -> void:
	_begin()
	Storage.set_value("k", 1.0)
	# A cycle (JSON.stringify throws, setItem never runs): the item stays as it was.
	var cyclic: Array = [1.0]
	cyclic.append(cyclic)
	Storage.set_value("k", cyclic)
	check_eq(Storage.get_value("k", 0.0), 1.0, "after a cycle")
	cyclic.clear()
	# A function (JSON.stringify gives undefined): setItem stores "undefined", which JSON.parse refuses: the fallback.
	Storage.set_value("k", func() -> void: pass)
	check_eq(FileAccess.get_file_as_string(Storage.path_of("k")), "undefined", "the item's text")
	check_eq(Storage.get_value("k", 0.0), 0.0, "after a function")
	_end()

# --- the web import (phase 17) -----------------------------------------------------------------------------------------

## A stand-in for the page's localStorage: `items` as JsLocalStorage.items gives them, the calls counted in `seen`.
static func _source(items: Dictionary, seen: Dictionary) -> Callable:
	return func() -> Dictionary:
		seen["calls"] = int(seen.get("calls", 0)) + 1
		return items

## A TS game's localStorage as the TS wrote it (JSON.stringify's texts), the keys without "supervillained:".
const TS_SETTINGS: String = "{\"muted\":true,\"music\":0.4,\"sounds\":0.9,\"textSpeed\":\"fast\",\"difficulty\":\"squire\",\"lives\":5,\"newArt\":false,\"world\":\"curved\",\"landscape\":false,\"runDefaultV2\":true}"
const TS_RECORDS: String = "{\"1\":{\"stars\":3,\"score\":1234,\"time\":87.5}}"

func test_off_the_web_nothing_is_read_or_written() -> void:
	_begin()
	# The stand-in empty: JsLocalStorage.items, which off the web is never called and gives nothing.
	check(not OS.has_feature("web"), "the tests run off the web")
	check_eq(Storage.import_legacy_once(), PackedStringArray(), "nothing brought")
	check_eq(Storage.get_value("settings", "none"), "none", "no item")
	check(not DirAccess.dir_exists_absolute(SCRATCH), "no folder, no mark")
	check_eq(JsLocalStorage.items(), {}, "localStorage reads as empty off the web")
	_end()

func test_the_ts_items_come_in_once_with_their_text_as_it_stands() -> void:
	_begin()
	var seen: Dictionary = {}
	Storage.legacy_items = _source({"settings": TS_SETTINGS, "records": TS_RECORDS, "coins": "17"}, seen)
	# The first read of any item brings every one in before it reads.
	check_eq(Storage.get_value("coins", 0.0), 17.0, "the coins, brought in")
	check_eq(int(seen.get("calls", 0)), 1, "localStorage read once")
	check_eq(FileAccess.get_file_as_string(Storage.path_of("settings")), TS_SETTINGS, "the settings' text, byte for byte")
	check_eq(FileAccess.get_file_as_string(Storage.path_of("records")), TS_RECORDS, "the records' text")
	check_eq(Storage.get_value("records", {}), {"1": {"stars": 3.0, "score": 1234.0, "time": 87.5}}, "read as the TS reads them")
	# The game's own reader of each, on the brought text: the TS's values.
	var settings: Settings = Settings.load_settings()
	check_eq(settings.muted, true, "SOUND off, from the TS save")
	check_bits(settings.music, 0.4, "MUSIC 0.4")
	check_eq(settings.text_speed, "fast", "TEXT fast")
	check_eq(settings.difficulty, "squire", "SQUIRE")
	check_eq(settings.new_art, false, "ART: CURRENT")
	check_eq(settings.world, "curved", "WORLD curved")
	check_eq(settings.landscape, false, "LANDSCAPE off")
	check_bits(Records.load_coins(), 17.0, "the coins")
	# The mark, with the keys it brought, and no temporary file left.
	check_eq(JsJson.parse(FileAccess.get_file_as_string(SCRATCH + Storage.WEB_IMPORT_MARK)), ["settings", "records", "coins"],
		"the mark lists what came in")
	for f: String in DirAccess.get_files_at(SCRATCH):
		check(not f.ends_with(".tmp"), "no temporary file (%s)" % f)
	# Later reads, writes and removes in this run: localStorage is not read again.
	Storage.set_value("coins", 18.0)
	Storage.remove("records")
	check_eq(int(seen.get("calls", 0)), 1, "still read once")
	_end()

func test_never_again_once_the_mark_is_there() -> void:
	_begin()
	var seen: Dictionary = {}
	Storage.legacy_items = _source({"settings": TS_SETTINGS, "coins": "17"}, seen)
	check_eq(Storage.import_legacy_once(), PackedStringArray(["settings", "coins"]), "brought in")
	Storage.remove("coins")
	# A new run (the next visit): the mark stops it; the removed item stays removed, localStorage is not read.
	Storage._import_checked = ""
	check_eq(Storage.get_value("coins", -1.0), -1.0, "a save removed stays removed")
	check_eq(int(seen.get("calls", 0)), 1, "not read on the next visit")
	check_eq(Storage.import_legacy_once(), PackedStringArray(), "nothing more")
	# Another folder is another storage: looked at on its own.
	Storage.dir = SCRATCH + "other/"
	check_eq(Storage.get_value("coins", -1.0), 17.0, "another folder gets its import")
	check_eq(int(seen.get("calls", 0)), 2, "read for that folder")
	_end()

func test_a_file_already_there_is_kept() -> void:
	_begin()
	Storage.set_value("settings", {"sound": true})
	# The Godot build wrote first (with nothing to bring then): the mark is made at that first use.
	check(FileAccess.file_exists(SCRATCH + Storage.WEB_IMPORT_MARK) == false, "no stand-in, off the web: no mark")
	Storage._import_checked = ""
	Storage.legacy_items = _source({"settings": TS_SETTINGS, "coins": "3"}, {})
	check_eq(Storage.import_legacy_once(), PackedStringArray(["coins"]), "only the missing one")
	check_eq(Storage.get_value("settings", {}), {"sound": true}, "the Godot file kept")
	_end()

func test_the_import_comes_before_a_first_write_or_remove() -> void:
	_begin()
	Storage.legacy_items = _source({"story": "{\"version\":3}", "coins": "4"}, {})
	# The first use a remove: everything is brought in first, then the item removed (so it never comes back).
	Storage.remove("story")
	check_bits(Storage.get_value("coins", 0.0), 4.0, "the other item came in")
	check(not FileAccess.file_exists(Storage.path_of("story")), "removed after it came in, and not brought back")
	_end()
	_begin()
	# A first write: the import before it or after it gives the same (a file there is kept), so the write wins.
	Storage.legacy_items = _source({"coins": "4"}, {})
	Storage.set_value("coins", 9.0)
	check_bits(Storage.get_value("coins", 0.0), 9.0, "a first write wins over the brought item")
	_end()

func test_what_the_import_refuses() -> void:
	_begin()
	var items: Dictionary = {".web-import": "[]", "": "1", "../out": "1", "a/b": "1", "sp ace": "1", "ok-key_1.x": "1",
		"num": 5.0, "story-v1-backup": "{}"}
	items[3] = "1"
	Storage.legacy_items = _source(items, {})
	check_eq(Storage.import_legacy_once(), PackedStringArray(["ok-key_1.x", "story-v1-backup"]),
		"only plain keys with text")
	check(not FileAccess.file_exists("user://test-storage/out.json"), "nothing written outside the folder")
	_end()
	_begin()
	# A source that gives no Dictionary (localStorage unreadable): nothing brought, the mark made all the same.
	Storage.legacy_items = func() -> Variant: return null
	check_eq(Storage.import_legacy_once(), PackedStringArray(), "nothing")
	check(FileAccess.file_exists(SCRATCH + Storage.WEB_IMPORT_MARK), "done: never looked at again")
	_end()
