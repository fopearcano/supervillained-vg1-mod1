class_name Fixtures
extends RefCounted
## Reads the fixtures the TS dumps wrote (godot/tests/fixtures/<area>/<name>.json, recorded from the TS game during the port, frozen goldens since the switch-over,
## scripts/godot/dump/run.mjs): `{"source": "src/...ts", "cases": ...}`, doubles as "d:<16 hex digits>" (their bits),
## safe integers as JSON numbers (Godot's JSON reads every number as a float, exactly up to 2^53).

const ROOT: String = "res://tests/fixtures/"

## The fixture's cases with every "d:" string decoded to its double; logs an error and gives null when it is missing
## or unreadable. `name` is "<area>/<name>" (no extension).
static func load(name: String) -> Variant:
	var data: Variant = _read(name)
	return null if data == null else decode((data as Dictionary)["cases"])

## The TS file the fixture's cases come from.
static func source(name: String) -> String:
	var data: Variant = _read(name)
	return "" if data == null else str((data as Dictionary)["source"])

## A fixture value with every "d:" string decoded (arrays and dictionaries walked, key order kept).
static func decode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_STRING:
			var s: String = v
			return JsNumber.from_bits(s) if s.begins_with("d:") else s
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

## A fixture value as a double: a "d:" string decoded, a number as it is.
static func num(v: Variant) -> float:
	if v is String:
		return JsNumber.from_bits(v)
	return float(v)

## A binary fixture (`<area>/<name>.bin`): little-endian float64s.
static func doubles(name: String) -> PackedFloat64Array:
	var path: String = ROOT + name
	if not FileAccess.file_exists(path):
		push_error("Fixtures: no %s (a committed golden: restore it from git)" % path)
		return PackedFloat64Array()
	return FileAccess.get_file_as_bytes(path).to_float64_array()

static func _read(name: String) -> Variant:
	var path: String = ROOT + name + ".json"
	if not FileAccess.file_exists(path):
		push_error("Fixtures: no %s (a committed golden: restore it from git)" % path)
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not (data as Dictionary).has("cases"):
		push_error("Fixtures: %s is not a fixture" % path)
		return null
	return data
