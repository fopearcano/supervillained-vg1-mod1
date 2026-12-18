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
##
## Godot-only (docs/godot-port/README.md, D11; phases/17-platforms-release.md): on the web, the TS game's saves come in
## once. The Godot web build is served where the TS one was, so the page's localStorage may hold the TS game's items
## ("supervillained:<key>": the settings, the Green Zone's records and coins, the campaign and its backups). Before this
## build first reads, writes or removes an item (any of them), it brings those items in: each one whose file is missing
## is written with the TS's text as it stands (the same JSON, so loadSettings, loadCampaign and its migrations read it as
## the TS did), and a mark in the folder (WEB_IMPORT_MARK) records that it was done; with the mark there it is never done
## again (a save removed or replaced later stays so), and localStorage itself is never changed. No new UI. Off the web
## nothing is read and nothing is written (`legacy_items` empty, the default: JsLocalStorage.items, empty there).
class_name Storage
extends RefCounted

## Where the files live. The tests point it at a scratch folder (user://test-storage/...) and remove it after.
static var dir: String = "user://storage/"

## The mark of the web import, a file in `dir` holding the keys it brought in as JSON: no key's file (each ends in
## ".json"), and no hidden file (DirAccess.get_files_at leaves those out, so a folder emptied file by file keeps them).
const WEB_IMPORT_MARK: String = "web-import.mark"

## Where the TS game's items come from: a Callable returning {key: text}. Empty: JsLocalStorage.items (the page's
## localStorage on the web, nothing elsewhere). Tests set a stand-in.
static var legacy_items: Callable = Callable()

## The folder whose import was looked at already in this run (once a run and a folder: then a comparison only).
static var _import_checked: String = ""

## The file of a key.
static func path_of(key: String) -> String:
	return dir + key + ".json"

static func get_value(key: String, fallback: Variant) -> Variant:
	import_legacy_once()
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
	import_legacy_once()
	var text: String = JsJson.stringify(value)
	if text == "":
		# JSON.stringify gave undefined (a function): setItem stores String(undefined), "undefined", which reads back as
		# no JSON (the fallback). Otherwise it threw (a cycle): setItem never ran, the item stays as it was.
		if typeof(value) != TYPE_CALLABLE:
			return
		text = "undefined"
	_write_text(path_of(key), text)

static func remove(key: String) -> void:
	import_legacy_once()
	var path: String = path_of(key)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

## A file's text written whole or not at all: a temporary file renamed over the old one (the folder made first).
static func _write_text(path: String, text: String) -> bool:
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return false
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(text.to_utf8_buffer())
	var ok: bool = f.get_error() == OK
	f.close()
	if not ok or DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true

## A key the import may write: what the TS game names its items with (letters, digits, "-", "_" and "."), never one
## starting with a dot (a hidden file) nor one that would leave the folder.
static func _importable(key: String) -> bool:
	if key == "" or key.begins_with(".") or key.length() > 100:
		return false
	for c: String in key:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "-" or c == "_" or c == "."):
			return false
	return true

## The web import (the header): the TS game's items brought into `dir` once, before its first use in this run. Returns
## the keys it wrote this time (none when done before, off the web, or when localStorage holds nothing to bring).
static func import_legacy_once() -> PackedStringArray:
	var wrote: PackedStringArray = PackedStringArray()
	if _import_checked == dir:
		return wrote
	_import_checked = dir
	var source: Callable = legacy_items
	if not source.is_valid():
		if not OS.has_feature("web"):
			return wrote
		source = JsLocalStorage.items
	if FileAccess.file_exists(dir + WEB_IMPORT_MARK):
		return wrote
	var items: Variant = source.call()
	if items is Dictionary:
		for key: Variant in items:
			var text: Variant = items[key]
			if not (key is String and text is String and _importable(key)):
				continue
			if FileAccess.file_exists(path_of(key)):
				continue
			if _write_text(path_of(key), text):
				wrote.append(key)
	_write_text(dir + WEB_IMPORT_MARK, JsJson.stringify(Array(wrote)))
	return wrote
