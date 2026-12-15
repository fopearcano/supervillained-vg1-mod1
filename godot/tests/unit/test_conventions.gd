extends TestCase
## The conventions lint (docs/godot-port/phases/01-foundations.md, step E; godot/CLAUDE.md, "Porting rules"). Over
## every .gd under godot/src/ (comments and strings stripped first) it fails on:
## - a bare (unqualified: Godot's) call of round, roundf, roundi, sin, cos, tan, asin, acos, atan, atan2, exp, log, pow,
##   sqrt, tanh, fmod, fposmod or posmod outside port/ (rule 3: JsMath.<name>; in logic and drawing alike);
## - Godot's random numbers anywhere (randf, randi, randf_range, randi_range, randfn, randomize, rand_from_seed, seed,
##   RandomNumberGenerator: rule 4, SvRandom and Rng);
## - sort_custom or a bare .sort() outside port/stable_sort.gd (rule 5: StableSort);
## - Vector2, Vector2i, Rect2 or Rect2i in systems/ (rule 3: positions are two floats);
## - JSON outside port/ (JsJson, phase 02);
## - an untyped var, for variable or parameter, or a func without its return type (rule 2);
## - a preload of art (res://art..., rule 10) or a uid:// reference;
## - a float literal of more than 15 significant digits outside config/ (Godot's float parser is not correctly
##   rounded past them: "0.016666666666666666" and "9007199254740991.0" come out an ulp or more off; write what the TS
##   computes, `1.0 / 60.0`, an integer constant, or an exact quotient as config.gd does);
## - a file without its "## Port of src/<path>.ts" header naming its own path (rule 1), or "## STUB until phase NN"
##   (FILES.md, "Stubs"), except under port/, automation/ and config/.
## Over the whole project: a class_name used twice or naming a Godot class (ClassDB), an inner class named like a Godot
## class, a .tscn referring to art. A line ending in "# lint-ok: <reason>" is skipped (say why).

const MATHS: PackedStringArray = ["round", "roundf", "roundi", "sin", "cos", "tan", "asin", "acos", "atan", "atan2", "exp",
	"log", "pow", "sqrt", "tanh", "fmod", "fposmod", "posmod"]
const RANDOM: PackedStringArray = ["randf", "randi", "randf_range", "randi_range", "randfn", "randomize", "rand_from_seed",
	"seed"]
## The folders exempt from the header rule and from the maths and JSON rules (port/) or the header rule only.
const NO_HEADER: PackedStringArray = ["res://src/port/", "res://src/automation/", "res://src/config/"]

var _bare_maths: RegEx = RegEx.create_from_string("(?<![\\w.$@&^])(?<!func )\\b(%s)\\s*\\(" % "|".join(MATHS))
var _bare_random: RegEx = RegEx.create_from_string("(?<![\\w.$@&^])(?<!func )\\b(%s)\\s*\\(|\\bRandomNumberGenerator\\b" % "|".join(RANDOM))
var _sort_custom: RegEx = RegEx.create_from_string("\\.sort_custom\\s*\\(|\\.sort\\s*\\(\\s*\\)")
var _vector: RegEx = RegEx.create_from_string("\\b(Vector2i?|Rect2i?)\\b")
var _json: RegEx = RegEx.create_from_string("\\bJSON\\b")
var _untyped_var: RegEx = RegEx.create_from_string("\\bvar\\s+(\\w+)\\b(?!\\s*:)")
var _untyped_for: RegEx = RegEx.create_from_string("\\bfor\\s+(\\w+)\\s+in\\b")
var _func: RegEx = RegEx.create_from_string("\\bfunc\\b\\s*(\\w*)\\s*\\(")
var _art: RegEx = RegEx.create_from_string("preload\\s*\\(\\s*\"res://art|\"uid://")
var _float_literal: RegEx = RegEx.create_from_string("(?<![\\w.])(\\d+\\.\\d*(?:[eE][+-]?\\d+)?|\\d+[eE][+-]?\\d+)(?![\\w.])")
var _class_name: RegEx = RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
var _inner_class: RegEx = RegEx.create_from_string("(?m)^\\s*class\\s+(\\w+)")

# --- The rules over the project -----------------------------------------------------------------------------------

func test_godot_src_follows_the_conventions() -> void:
	var files: Array[String] = []
	_walk("res://src", ".gd", files)
	check(files.size() > 0, "no .gd under res://src")
	var all: Array[String] = []
	for path: String in files:
		all.append_array(_violations(path, FileAccess.get_file_as_string(path)))
	for v: String in all:
		failures.append("%s: %s" % [current, v])
	print("     conventions: %d files of godot/src linted, %d violations" % [files.size(), all.size()])

func test_class_names_are_unique_and_not_godot_classes() -> void:
	var files: Array[String] = []
	_walk("res://", ".gd", files)
	var seen: Dictionary = {}
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		for m: RegExMatch in _class_name.search_all(text):
			var name_found: String = m.get_string(1)
			if seen.has(name_found):
				failures.append("%s: class_name %s in %s and %s" % [current, name_found, seen[name_found], path])
			seen[name_found] = path
			if ClassDB.class_exists(name_found):
				failures.append("%s: class_name %s (%s) is a Godot class" % [current, name_found, path])
		for m: RegExMatch in _inner_class.search_all(_strip(text)[0]):
			if ClassDB.class_exists(m.get_string(1)):
				failures.append("%s: inner class %s (%s) is named like a Godot class" % [current, m.get_string(1), path])
	check(seen.size() > 0, "class_names found")

func test_scenes_refer_to_no_art() -> void:
	var scenes: Array[String] = []
	_walk("res://", ".tscn", scenes)
	for path: String in scenes:
		check(not FileAccess.get_file_as_string(path).contains("res://art"), "%s refers to art (rule 10: by path at run time)" % path)

# --- The lint proves itself on bad samples --------------------------------------------------------------------------

func test_the_lint_catches_each_rule() -> void:
	var good: String = "## Port of src/core/math/fake_thing.ts\nclass_name Good\nextends RefCounted\n\nstatic func f(a: float, b: int = 2) -> float:\n\tvar x: float = JsMath.round(a) + JsMath.sin(b)\n\tvar s: String = \"round(1) sin(2) randf()\" # round(3)\n\tfor k: int in 3:\n\t\tx += k\n\tvar g := func(v: float) -> float: return v\n\treturn x + g.call(1.0)\n"
	check_eq(_violations("res://src/core/math/fake_thing.gd", good), [] as Array[String], "a clean file")
	var cases: Dictionary = {
		"\tvar y: float = round(x)": "bare round",
		"\tvar y: float = sin(x) + 1.0": "bare sin",
		"\treturn atan2(y, x)": "bare atan2",
		"\tvar r: float = fposmod(a, b)": "bare fposmod",
		"\tvar r: float = randf()": "Godot's random",
		"\tvar g: RandomNumberGenerator = RandomNumberGenerator.new()": "Godot's random",
		"\tseed(42)": "Godot's random",
		"\tarr.sort_custom(f)": "sort_custom",
		"\tarr.sort()": "sort_custom",
		"\tvar d: Dictionary = JSON.parse_string(t)": "JSON",
		"\tvar u = 3": "untyped var",
		"\tfor k in items:": "untyped for",
		"static func h(a, b: int) -> void:": "untyped parameter",
		"static func h(a: int):": "no return type",
		"\tvar fn: Callable = func(v): return v": "untyped parameter",
		"\tvar t: Texture2D = preload(\"res://art/sprites/x.png\")": "art",
		"\tvar step: float = 0.016666666666666666": "significant digits",
		"\tvar big: float = 9007199254740991.0": "significant digits",
	}
	for line: String in cases:
		var text: String = good + line + "\n"
		var found: Array[String] = _violations("res://src/core/math/fake_thing.gd", text)
		check(found.size() > 0 and found.any(func(v: String) -> bool: return v.contains(cases[line])),
			"the lint misses %s in: %s (found %s)" % [cases[line], line.strip_edges(), found])
	# A Vector2 is fine in drawing code, not in systems/.
	var vec: String = good.replace("fake_thing", "systems_thing") + "\tvar p: Vector2 = Vector2.ZERO\n"
	check(_violations("res://src/core/math/systems_thing.gd", vec).is_empty(), "Vector2 outside systems/ is allowed")
	var sys: String = good.replace("core/math/fake_thing", "systems/world/fake_thing") + "\tvar p: Vector2 = Vector2.ZERO\n"
	check(_violations("res://src/systems/world/fake_thing.gd", sys).any(func(v: String) -> bool: return v.contains("Vector2")),
		"Vector2 in systems/ is caught")
	# The header names the file's own path.
	check(_violations("res://src/core/math/other.gd", good).any(func(v: String) -> bool: return v.contains("header")),
		"a header naming another file is caught")
	check(_violations("res://src/core/math/fake_thing.gd", good.substr(good.find("\n") + 1)).any(
		func(v: String) -> bool: return v.contains("header")), "a missing header is caught")
	var stub: String = "## STUB until phase 05\n" + good
	check(_violations("res://src/core/math/fake_thing.gd", stub).is_empty(), "a stub's first line")
	# port/ may call Godot's maths (JsMath wraps them) but not its random numbers.
	check(_violations("res://src/port/fake.gd", "class_name F\nstatic func s(x: float) -> float:\n\treturn sin(x)\n").is_empty(),
		"port/ wraps the maths")
	check(not _violations("res://src/port/fake.gd", "class_name F\nstatic func s() -> float:\n\treturn randf()\n").is_empty(),
		"port/ draws no Godot random number")
	# A line marked lint-ok is skipped.
	check(_violations("res://src/core/math/fake_thing.gd", good + "\tvar y: float = round(x) # lint-ok: a test\n").is_empty(),
		"lint-ok skips a line")
	# camelCase to snake_case, as FILES.md's targets: every row whose target is the plain mapping agrees.
	var listed: Dictionary = _files_md()
	check(listed.size() > 250, "FILES.md read (%d rows)" % listed.size())
	var plain: int = 0
	for ts: String in listed:
		var parts: PackedStringArray = ts.trim_suffix(".ts").split("/")
		for k: int in parts.size():
			parts[k] = _snake(parts[k])
		if "res://" + "/".join(parts) + ".gd" == listed[ts]:
			plain += 1
		else:
			# Registries and barrels keep a name of their own (README, "Naming"); the generated config is one file.
			check(ts.ends_with("index.ts") or ts.begins_with("src/config/") or listed[ts].get_file() != _snake(ts.get_file().trim_suffix(".ts")) + ".gd",
				"FILES.md maps %s to %s, not its snake_case path" % [ts, listed[ts]])
	check(plain > 250, "%d of FILES.md's rows are the plain mapping" % plain)
	check_eq(_snake("greenZoneScene"), "green_zone_scene")
	check_eq(_snake("ch1"), "ch1")
	check_eq(_snake("UIScene"), "ui_scene")

# --- The lint ---------------------------------------------------------------------------------------------------------

## Every violation in one file's text, "path:line: rule: code".
func _violations(path: String, text: String) -> Array[String]:
	var out: Array[String] = []
	var in_port: bool = path.begins_with("res://src/port/")
	var stripped: Array = _strip(text)
	var code: String = stripped[0]
	var with_strings: String = stripped[1]
	var lines: PackedStringArray = code.split("\n")
	var lines_s: PackedStringArray = with_strings.split("\n")
	var raw: PackedStringArray = text.split("\n")
	var skip: Dictionary = {}
	for i: int in raw.size():
		var at: int = raw[i].find("# lint-ok:")
		if at >= 0 and raw[i].substr(at + 10).strip_edges() != "":
			skip[i] = true
	var add: Callable = func(i: int, rule: String) -> void:
		if not skip.has(i):
			out.append("%s:%d: %s: %s" % [path, i + 1, rule, raw[i].strip_edges() if i < raw.size() else ""])
	for i: int in lines.size():
		var line: String = lines[i]
		if not in_port and _bare_maths.search(line) != null:
			add.call(i, "bare %s (JsMath.%s)" % [_bare_maths.search(line).get_string(1), _bare_maths.search(line).get_string(1)])
		if _bare_random.search(line) != null:
			add.call(i, "Godot's random (SvRandom or Rng)")
		if path != "res://src/port/stable_sort.gd" and _sort_custom.search(line) != null:
			add.call(i, "sort_custom or sort() (StableSort.sort)")
		if path.begins_with("res://src/systems/") and _vector.search(line) != null:
			add.call(i, "Vector2/Rect2 in systems/ (two floats)")
		if not in_port and _json.search(line) != null:
			add.call(i, "JSON outside port/ (JsJson)")
		for m: RegExMatch in _untyped_var.search_all(line):
			add.call(i, "untyped var %s" % m.get_string(1))
		if _untyped_for.search(line) != null:
			add.call(i, "untyped for variable %s" % _untyped_for.search(line).get_string(1))
		if _art.search(lines_s[i]) != null:
			add.call(i, "art preloaded or by uid (rule 10)")
		if not path.begins_with("res://src/config/"):
			for m: RegExMatch in _float_literal.search_all(line):
				if _significant_digits(m.get_string(1)) > 15:
					add.call(i, "float literal %s has more than 15 significant digits (Godot may misread it)" % m.get_string(1))
	# Parameters and return types: each func's parentheses, which may span lines.
	for m: RegExMatch in _func.search_all(code):
		var open_at: int = m.get_end() - 1
		var close_at: int = _matching(code, open_at)
		var line_no: int = code.substr(0, m.get_start()).count("\n")
		if close_at < 0:
			add.call(line_no, "unbalanced func parentheses")
			continue
		for param: String in _split_top(code.substr(open_at + 1, close_at - open_at - 1)):
			var p: String = param.strip_edges()
			if p == "":
				continue
			var name_end: int = p.find("=")
			var head: String = p if name_end < 0 else p.substr(0, name_end)
			if not head.contains(":") and not p.contains(":="):
				add.call(line_no, "untyped parameter %s" % p)
		var after: String = code.substr(close_at + 1, 64).strip_edges()
		if not after.begins_with("->"):
			add.call(line_no, "no return type for func %s" % m.get_string(1))
	# The header.
	var exempt: bool = false
	for d: String in NO_HEADER:
		exempt = exempt or path.begins_with(d)
	if path.begins_with("res://src/") and not exempt:
		var first: String = raw[0] if raw.size() > 0 else ""
		var port_line: String = ""
		for k: int in mini(3, raw.size()):
			if raw[k].begins_with("## Port of src/"):
				port_line = raw[k]
				break
		if first.begins_with("## STUB until phase"):
			pass
		elif not first.begins_with("## Port of src/"):
			out.append("%s:1: header: the first line must be \"## Port of src/<path>.ts\" or \"## STUB until phase NN\"" % path)
		if port_line != "":
			var ts: String = port_line.substr(11).get_slice(" ", 0).trim_suffix(":").trim_suffix(",").trim_suffix(".")
			if _godot_path(ts) != path:
				out.append("%s:1: header: %s maps to %s, not this file" % [path, ts, _godot_path(ts)])
	return out

## The significant digits of a float literal's mantissa (leading zeros apart; trailing zeros count: Godot reads them).
func _significant_digits(literal: String) -> int:
	var mantissa: String = literal.to_lower().get_slice("e", 0).replace(".", "").replace("_", "")
	return mantissa.lstrip("0").length()

## The Godot path of a TS path: FILES.md's target where it lists the file (a registry or a barrel may have another
## name), else every segment in snake_case, .ts to .gd (README, "Naming").
func _godot_path(ts: String) -> String:
	var listed: Dictionary = _files_md()
	if listed.has(ts):
		return listed[ts]
	var parts: PackedStringArray = ts.trim_suffix(".ts").split("/")
	for k: int in parts.size():
		parts[k] = _snake(parts[k])
	return "res://" + "/".join(parts) + ".gd"

## camelCase to snake_case as FILES.md writes it: an underscore before a capital that follows a small letter or a
## digit, or that starts a word after an acronym ("UIScene" is ui_scene); digits stay attached ("ch1"; Godot's own
## to_snake_case writes "ch_1").
func _snake(s: String) -> String:
	var out: String = ""
	for k: int in s.length():
		var c: String = s[k]
		var upper: bool = c != c.to_lower()
		if upper and k > 0:
			var prev: String = s[k - 1]
			var prev_upper: bool = prev != prev.to_lower()
			var next_lower: bool = k + 1 < s.length() and s[k + 1] != s[k + 1].to_upper()
			if (not prev_upper and prev != "_") or (prev_upper and next_lower):
				out += "_"
		out += c.to_lower()
	return out

var _files_md_cache: Dictionary = {}

## FILES.md's rows "| `src/...ts` | lines | `godot/src/...gd` |": TS path -> res:// path.
func _files_md() -> Dictionary:
	if not _files_md_cache.is_empty():
		return _files_md_cache
	var path: String = ProjectSettings.globalize_path("res://").path_join("../docs/godot-port/FILES.md")
	var row: RegEx = RegEx.create_from_string("(?m)^\\| `(src/[^`]+\\.ts)` \\| [0-9,]+ \\| `godot/(src/[^`]+\\.gd)`")
	for m: RegExMatch in row.search_all(FileAccess.get_file_as_string(path)):
		_files_md_cache[m.get_string(1)] = "res://" + m.get_string(2)
	return _files_md_cache

## [code without comments and strings, code without comments]: each string's contents removed (its quotes kept) in the
## first, kept in the second; line breaks kept in both so line numbers stay.
func _strip(text: String) -> Array:
	var code: String = ""
	var keep: String = ""
	var i: int = 0
	var n: int = text.length()
	while i < n:
		var c: String = text[i]
		if c == "#":
			while i < n and text[i] != "\n":
				i += 1
			continue
		if c == "\"" or c == "'":
			var triple: bool = text.substr(i, 3) == c.repeat(3)
			var quote: String = c.repeat(3) if triple else c
			code += quote
			keep += quote
			i += quote.length()
			while i < n:
				if text[i] == "\\":
					keep += text.substr(i, 2)
					i += 2
					continue
				if text.substr(i, quote.length()) == quote:
					break
				if text[i] == "\n":
					code += "\n"
					if not triple:
						break
				keep += text[i]
				i += 1
			if i < n and text.substr(i, quote.length()) == quote:
				code += quote
				keep += quote
				i += quote.length()
			continue
		code += c
		keep += c
		i += 1
	return [code, keep]

## The index of the parenthesis closing the one at `open_at`, or -1.
func _matching(code: String, open_at: int) -> int:
	var depth: int = 0
	for k: int in range(open_at, code.length()):
		var c: String = code[k]
		if c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
			if depth == 0:
				return k
	return -1

## A parameter list split at its top-level commas.
func _split_top(s: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var depth: int = 0
	var start: int = 0
	for k: int in s.length():
		var c: String = s[k]
		if c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
		elif c == "," and depth == 0:
			out.append(s.substr(start, k - start))
			start = k + 1
	out.append(s.substr(start))
	return out

func _walk(dir: String, ext: String, out: Array[String]) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or (dir == "res://" and d in ["art", "art-baked", "android", "build"]):
			continue
		_walk(dir.path_join(d), ext, out)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
