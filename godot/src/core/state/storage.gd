## Port of src/core/state/storage.ts
## localStorage wrapper. Every access is guarded: storage can be unavailable (private mode,
## WebView settings, quota) and the game must keep working.
##
## REPLACE (docs/godot-port/FILES.md): localStorage becomes one file per key under `dir` (user://storage/ in the game),
## named after the TS key: the TS's item "supervillained:settings" is `settings.json`, holding the same JSON text
## (written and read with JsJson, JSON.stringify and JSON.parse as the TS has them). A missing file is a missing item;
## a file that cannot be read or is no JSON gives the fallback, as the TS's catch does; a write goes to a temporary file
## renamed over the old one (a write cut short leaves the old value, as a localStorage setItem would).
##
## Renamed: `get` and `set` (Object's own methods) are `get_value` and `set_value`. The TS's PREFIX
## ("supervillained:") named the game's items in the page's shared localStorage; the folder is the game's own.
class_name Storage
extends RefCounted

## Where the files live. The tests point it at a scratch folder (user://test-storage/...) and remove it after.
static var dir: String = "user://storage/"

## The file of a key.
static func path_of(key: String) -> String:
	return dir + key + ".json"

static func get_value(key: String, fallback: Variant) -> Variant:
	var path: String = path_of(key)
	if not FileAccess.file_exists(path):
		return fallback
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return fallback
	var raw: String = JsUrl.utf8_decode(f.get_buffer(f.get_length()))
	f.close()
	var v: Variant = JsJson.parse(raw)
	if JsJson.failed(v):
		return fallback
	return v

static func set_value(key: String, value: Variant) -> void:
	var text: String = JsJson.stringify(value)
	if text == "":
		# JSON.stringify gave undefined (a function): setItem stores String(undefined), "undefined", which reads back as
		# no JSON (the fallback). Otherwise it threw (a cycle): setItem never ran, the item stays as it was.
		if typeof(value) != TYPE_CALLABLE:
			return
		text = "undefined"
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return
	var path: String = path_of(key)
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(text.to_utf8_buffer())
	var ok: bool = f.get_error() == OK
	f.close()
	if not ok or DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)

static func remove(key: String) -> void:
	var path: String = path_of(key)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
