extends TestCase
## Storage (godot/src/core/state/storage.gd), Godot-only: the files that stand for localStorage. The TS's own storage
## cases (no localStorage, a throwing one) are in test_settings.gd; here the file side: a missing file, text that is no
## JSON, a round trip of every JSON value, remove, the folder made on the first write, what JSON.stringify refuses or
## leaves undefined.
## Each test works in a scratch folder (user://test-storage/storage/), removed after.

const SCRATCH: String = "user://test-storage/storage/"
const GAME_DIR: String = "user://storage/"

func _begin() -> void:
	_wipe("user://test-storage/storage/")
	Storage.dir = SCRATCH

func _end() -> void:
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
