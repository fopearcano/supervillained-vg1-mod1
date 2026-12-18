extends SceneTree
## npm run record-config              the config lock's golden written again from Config: tests/fixtures/config/config.json
## npm run record-config -- --check   the same made in memory and compared with the committed file (exit 1 if they differ)
##   godot --headless --path godot -s res://tools/record_config.gd [-- --check]   (after an import: the class cache)
##
## New at the switch-over (docs/godot-port/phases/18-switch-over.md): until then the fixture was dumped from the
## TypeScript config (tests/fixtures/config.json) and config.gd generated from it; since then config.gd is edited by
## hand and test_config_lock.gd holds it to this golden bit for bit. A deliberate change of a tuning number is config.gd
## edited, then this run, both committed together, the change named in the commit and in DECISIONS.md.
##
## The file keeps the dump's format (scripts/godot/dump/_lib.ts and run.mjs of the port, tag web-ts-final): `{"source":
## ..., "cases":{` then one top-level key of Config to a line, `"KEY":<JSON>`, then `}}`; the keys in the committed
## golden's order (the TS config's: Godot lists a class's plain constants before its inner classes), a key the golden
## lacks after them in Config's order, a key Config lacks left out; a safe integer as a JSON number
## and every other double (a fraction, -0, NaN, an infinity, an integer past 2^53) as "d:<16 hex digits>", a boolean as
## JSON's, a string as JSON.stringify writes it (JsJson.quote). The `source` line is kept as it is.

const FIXTURE: String = "res://tests/fixtures/config/config.json"
const CONFIG: String = "res://src/config/config.gd"
const TWO53: float = 9007199254740991

func _init() -> void:
	var check: bool = OS.get_cmdline_user_args().has("--check")
	var config: GDScript = load(CONFIG)
	if config == null:
		push_error("record_config: %s does not load" % CONFIG)
		quit(2)
		return
	var old: String = FileAccess.get_file_as_string(FIXTURE) if FileAccess.file_exists(FIXTURE) else ""
	var source: String = "tests/fixtures/config.json"
	var order: Variant = null
	if old != "":
		var parsed: Variant = JsJson.parse(old)
		if not JsJson.failed(parsed) and parsed is Dictionary:
			if (parsed as Dictionary).get("source") is String:
				source = (parsed as Dictionary)["source"]
			order = (parsed as Dictionary).get("cases")
	var lines: PackedStringArray = []
	var members: Dictionary = config.get_script_constant_map()
	for k: String in _keys(members, order):
		lines.append("%s:%s" % [JsJson.quote(k), _text(members[k], k, _sub(order, k))])
	var text: String = "{\"source\":%s,\"cases\":{\n%s\n}}\n" % [JsJson.quote(source), ",\n".join(lines)]
	if text == old:
		print("record_config: up to date (%d keys)" % lines.size())
		quit(0)
		return
	if check:
		print("record_config: %s differs from Config: run npm run record-config (and say why in DECISIONS.md)" %
			ProjectSettings.globalize_path(FIXTURE))
		quit(1)
		return
	var f: FileAccess = FileAccess.open(FIXTURE, FileAccess.WRITE)
	if f == null:
		push_error("record_config: cannot write %s" % FIXTURE)
		quit(2)
		return
	f.store_string(text)
	f.close()
	print("record_config: written %s (%d keys)" % [ProjectSettings.globalize_path(FIXTURE), lines.size()])
	quit(0)


## The keys of `members` (a constant map or a Dictionary, keys as Strings): first those of `order` (the golden's object
## at this place, or null) that `members` has, in its order, then the rest in `members`' own order.
func _keys(members: Dictionary, order: Variant) -> Array[String]:
	var out: Array[String] = []
	var have: Dictionary = {}
	for k: Variant in members:
		have[str(k)] = k
	if order is Dictionary:
		for k: Variant in order:
			if have.has(str(k)):
				out.append(str(k))
	for k: String in have:
		if not out.has(k):
			out.append(k)
	return out


## The golden's value at key `k` of `order`, or null.
func _sub(order: Variant, k: Variant) -> Variant:
	if order is Dictionary:
		return (order as Dictionary).get(k)
	if order is Array and k is int and int(k) < (order as Array).size():
		return (order as Array)[int(k)]
	return null


## A value as the dump wrote it (`JSON.stringify(enc(v))`): objects and arrays walked; `order` is the golden's value at
## the same place (its key order is kept).
func _text(v: Variant, path: String, order: Variant) -> String:
	if v is GDScript or v is Dictionary:
		var members: Dictionary = {}
		if v is GDScript:
			members = (v as GDScript).get_script_constant_map()
		else:
			for k: Variant in v:
				members[str(k)] = (v as Dictionary)[k]
		var by_text: Dictionary = {}
		for k: Variant in members:
			by_text[str(k)] = members[k]
		var parts: PackedStringArray = []
		for k: String in _keys(by_text, order):
			parts.append("%s:%s" % [JsJson.quote(k), _text(by_text[k], "%s.%s" % [path, k], _sub(order, k))])
		return "{%s}" % ",".join(parts)
	if v is Array or (typeof(v) >= TYPE_PACKED_BYTE_ARRAY and typeof(v) <= TYPE_PACKED_COLOR_ARRAY):
		var parts: PackedStringArray = []
		var i: int = 0
		for x: Variant in v:
			parts.append(_text(x, "%s[%d]" % [path, i], _sub(order, i)))
			i += 1
		return "[%s]" % ",".join(parts)
	if v is bool:
		return "true" if v else "false"
	if v is int:
		return _number(float(v))
	if v is float:
		return _number(v)
	if v is String or v is StringName:
		return JsJson.quote(str(v))
	push_error("record_config: %s holds a %s, which the fixture cannot hold" % [path, type_string(typeof(v))])
	return "null"


## A number as `d` of the dump's _lib.ts: a safe integer (not -0) as a JSON number, anything else as its bits.
func _number(x: float) -> String:
	var whole: bool = is_finite(x) and floorf(x) == x and absf(x) <= TWO53
	if whole and not (x == 0.0 and JsNumber.bits(x) != "d:0000000000000000"):
		return JsJson.number_text(x)
	if is_nan(x):
		return "\"d:7ff8000000000000\""
	return "\"%s\"" % JsNumber.bits(x)
