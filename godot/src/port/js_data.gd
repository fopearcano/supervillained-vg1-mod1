class_name JsData
extends RefCounted
## New, no TS twin: reads the game's data files (godot/data/*.json: exported from the TS in phases 03 to 15, the source
## since phase 16, written by the tools and godot/tools/export_tools_data.gd; docs/godot-port/README.md, section 7). They are JSON as the fixtures are: safe integers as JSON numbers (Godot's
## JSON reads every number as a float, exactly up to 2^53), every other double as the string "d:<16 hex digits>" (its
## IEEE-754 bits: Godot's decimal parser is not correctly rounded), decoded here to the double. Only a string of exactly
## that form is a number: any other string (a map row, a name) stays text. Keys keep the file's order (JS insertion
## order, as the exporter wrote them).

static var _bits: RegEx = RegEx.create_from_string("^d:[0-9a-f]{16}$")
## Files read once, by path: data never changes while the game runs.
static var _cache: Dictionary[String, Variant] = {}


## The file's value with every "d:" double decoded; logs an error and gives null when it is missing or unreadable.
## `path` is a res:// path ("res://data/manifest.json"). The same Variant is returned to every caller: do not change it.
static func load(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_error("JsData: no %s (godot/data/ holds the game's data)" % path)
		return null
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if raw == null:
		push_error("JsData: %s is not JSON" % path)
		return null
	var out: Variant = decode(raw)
	_cache[path] = out
	return out


## A data value with every "d:<16 hex digits>" string decoded (arrays and dictionaries walked, key order kept).
static func decode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_STRING:
			var s: String = v
			return JsNumber.from_bits(s) if s.length() == 18 and _bits.search(s) != null else s
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in v:
				out.append(decode(x))
			return out
		TYPE_DICTIONARY:
			var src: Dictionary = v
			var out: Dictionary = {}
			for k: Variant in src:
				out[k] = decode(src[k])
			return out
	return v
