extends TestCase
## The conventions lint (docs/godot-port/phases/01-foundations.md, step E; godot/CLAUDE.md, "Porting rules"). Over
## every .gd under godot/src/ (comments and strings stripped first) it fails on:
## - a bare (unqualified: Godot's) call of round, roundf, roundi, sin, cos, tan, asin, acos, atan, atan2, exp, log, pow,
##   sqrt, tanh (and its siblings sinh, cosh, asinh, acosh, atanh), fmod, fposmod or posmod outside port/ (rule 3:
##   JsMath.<name>; in logic and drawing alike), or of a Godot maths helper the TS has no twin of (snapped, snappedf,
##   snappedi, ease, db_to_linear, linear_to_db, lerp_angle, angle_difference, rotate_toward: Godot's pow, log, fmod or
##   rounding inside); the operator ** outside port/ (JsMath.pow; `x ** 2` is `x * x`). A call is found across lines
##   (inside brackets or after a "\") and in any expression;
## - Godot's random numbers anywhere (randf, randi, randf_range, randi_range, randfn, randomize, rand_from_seed, seed,
##   RandomNumberGenerator, Array.shuffle, Array.pick_random: rule 4, SvRandom and Rng);
## - sort_custom or a bare .sort() outside port/stable_sort.gd (rule 5: StableSort);
## - Vector2/3/4(i), Rect2(i), Transform2D/3D or PackedVector2/3/4Array in systems/ (rule 3: positions are two floats);
## - JSON outside port/ (JsJson, phase 02);
## - an untyped var, for variable or parameter, or a func without its return type (rule 2), and a @warning_ignore of
##   the warnings project.godot makes errors (untyped_declaration, integer_division, shadowed_global_identifier)
##   outside port/ (JsMath's exact limb arithmetic divides ints on purpose);
## - a preload of art (res://art..., a relative .../art/ path, rule 10) or a uid:// reference;
## - outside config/, a float literal Godot's parser may misread: more than 15 significant digits ("0.016666666666666666"
##   and "9007199254740991.0" come out an ulp or more off), and also, measured in phase 01 against JS, more than 18
##   digits written in all (leading zeros counted: "0.000000000000000001" reads as 0) or a power of ten past 10^22 once
##   the fraction digits are moved into the exponent ("1.0e-300", "1.5e23": a few of these come out an ulp off; Godot
##   reads a literal exactly when its written digits, as an integer, are at most 2^53 and that power is within
##   10^-22..10^22). Write what the TS computes (`1.0 / 60.0`), an integer constant, or an exact quotient as config.gd
##   does. An integer literal past 2^63 - 1 (Godot logs an error and misreads it) is caught too;
## - a literal -0 ("-0.0"): GDScript merges a function's 0.0 and -0.0 literals into one constant (phase 02);
## - a file without its "## Port of src/<path>.ts" header naming its own path (rule 1), or "## STUB until phase NN"
##   (FILES.md, "Stubs"), except under port/, automation/ and config/ and for the few files elsewhere that FILES.md lists
##   under "New files with no TS twin" (NEW_FILES: edition.gd, main.gd, filter_stack.gd, s.gd), which start with
##   "## New, no TS twin"; since the switch-over (port phase 18) a file FILES.md does not map (added since: it has no TS
##   twin) starts instead with a "## " line saying what it is (not "## New, no TS twin", which stays the four's), while
##   every file FILES.md maps keeps its "## Port of" header.
## Over the whole project: a class_name used twice or naming a Godot class (ClassDB) or a built-in type (Color,
## Projection, Vector2...), an inner class named like one, a .tscn or .tres referring to art. A line ending in
## "# lint-ok: <reason>" is skipped (say why).

const MATHS: PackedStringArray = ["round", "roundf", "roundi", "sin", "cos", "tan", "asin", "acos", "atan", "atan2", "exp",
	"log", "pow", "sqrt", "tanh", "sinh", "cosh", "asinh", "acosh", "atanh", "fmod", "fposmod", "posmod"]
## Godot's maths helpers with no TS twin: a port that calls one has not ported the TS arithmetic.
const NO_TWIN: PackedStringArray = ["snapped", "snappedf", "snappedi", "ease", "db_to_linear", "linear_to_db", "lerp_angle",
	"angle_difference", "rotate_toward"]
const RANDOM: PackedStringArray = ["randf", "randi", "randf_range", "randi_range", "randfn", "randomize", "rand_from_seed",
	"seed"]
## The warnings project.godot raises to errors: a @warning_ignore of one would hide what rule 2 and rule 3 forbid.
const ERROR_WARNINGS: PackedStringArray = ["untyped_declaration", "integer_division", "shadowed_global_identifier"]
## The folders exempt from the header rule and from the maths and JSON rules (port/) or the header rule only.
const NO_HEADER: PackedStringArray = ["res://src/port/", "res://src/automation/", "res://src/config/"]
## The files outside those folders with no TS twin (FILES.md, "New files with no TS twin"): their first line is
## NEW_HEADER instead of the "## Port of" header. test_the_lint_catches_each_rule checks that FILES.md lists each.
const NEW_FILES: PackedStringArray = ["res://src/core/app/edition.gd", "res://src/main.gd",
	"res://src/core/render/filters/filter_stack.gd", "res://src/story/steps/s.gd"]
const NEW_HEADER: String = "## New, no TS twin"

## What may stand between a function's name and its "(": blanks, line breaks (inside brackets) and "\" continuations.
const GAP: String = "(?:\\s|\\\\\n)*"
var _bare_maths: RegEx = RegEx.create_from_string("(?<![\\w.$@&^])\\b(%s)%s\\(" % ["|".join(MATHS + NO_TWIN), GAP])
var _power: RegEx = RegEx.create_from_string("\\*\\*")
var _bare_random: RegEx = RegEx.create_from_string("(?<![\\w.$@&^])\\b(%s)%s\\(|\\bRandomNumberGenerator\\b|\\.(shuffle|pick_random)%s\\(" % ["|".join(RANDOM), GAP, GAP])
var _func_before: RegEx = RegEx.create_from_string("\\bfunc\\s+$")
var _sort_custom: RegEx = RegEx.create_from_string("\\.sort_custom%s\\(|\\.sort%s\\(\\s*\\)" % [GAP, GAP])
var _vector: RegEx = RegEx.create_from_string("\\b(Vector[234]i?|Rect2i?|Transform[23]D|PackedVector[234]Array)\\b")
var _json: RegEx = RegEx.create_from_string("\\bJSON\\b")
var _untyped_var: RegEx = RegEx.create_from_string("\\bvar\\s+(\\w+)\\b(?!\\s*:)")
var _untyped_for: RegEx = RegEx.create_from_string("\\bfor\\s+(\\w+)\\s+in\\b")
var _func: RegEx = RegEx.create_from_string("\\bfunc\\b\\s*(\\w*)\\s*\\(")
var _warning_ignore: RegEx = RegEx.create_from_string("@warning_ignore(?:_start)?\\s*\\(([^)]*)\\)")
var _art: RegEx = RegEx.create_from_string("preload\\s*\\(\\s*[\"']([^\"'\\n]*/)?art(-baked)?/|[\"']uid://")
## A float literal as GDScript writes one: digits with "_" separators, a point (a leading or trailing one too), an
## exponent; not an identifier's digits, a member, hex or binary.
var _float_literal: RegEx = RegEx.create_from_string("(?<![\\w.])(\\d[\\d_]*\\.[\\d_]*(?:[eE][+-]?\\d[\\d_]*)?|\\.\\d[\\d_]*(?:[eE][+-]?\\d[\\d_]*)?|\\d[\\d_]*[eE][+-]?\\d[\\d_]*)(?![\\w.])")
var _int_literal: RegEx = RegEx.create_from_string("(?<![\\w.])(\\d[\\d_]*)(?![\\w.])")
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
		for v: String in _class_violations(path, FileAccess.get_file_as_string(path), seen):
			failures.append("%s: %s" % [current, v])
	check(seen.size() > 0, "class_names found")

func test_scenes_refer_to_no_art() -> void:
	var scenes: Array[String] = []
	_walk("res://", ".tscn", scenes)
	_walk("res://", ".tres", scenes)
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
		# Every form a bare call takes: after an operator, in a default argument, in a lambda, across a "\" or a line
		# break inside brackets, inside another call, with a blank before "(", a function's own name called bare.
		"\tvar y: float = 1.0+round(x)": "bare round",
		"\tvar y: float = -sqrt(x)": "bare sqrt",
		"static func h(a: float = sqrt(2.0)) -> float:": "bare sqrt",
		"\tvar fn: Callable = func(v: float) -> float: return cos(v)": "bare cos",
		"\tvar y: float = 1.0 + \\\n\t\tsin(x)": "bare sin",
		"\tvar y: float = absf(maxf(1.0, tan(x)))": "bare tan",
		"\tvar y: float = round (x)": "bare round",
		"\tvar y: float = minf(1.0, sin\n\t\t(x))": "bare sin",
		"\tvar y: float = sin \\\n\t\t(x)": "bare sin",
		"static func round(x: float) -> float:\n\treturn round(x)": "bare round",
		"\tvar y: float = roundi(x) + posmod(a, b) + fmod(a, b) + exp(x) + log(x) + pow(x, 2.0) + tanh(x)": "bare tanh",
		"\tvar y: float = sinh(x)": "bare sinh",
		"\tvar y: float = snappedf(x, 0.01)": "no TS twin",
		"\tvar y: float = ease(x, 2.0)": "no TS twin",
		"\tvar y: float = x ** 2.0": "**",
		"\tvar i: int = randi_range(0, 3)": "Godot's random",
		"\trandomize()": "Godot's random",
		"\tarr.shuffle()": "Godot's random",
		"\tvar e: Variant = arr.pick_random()": "Godot's random",
		"\tarr.sort ( )": "sort_custom",
		"\tarr.sort_custom(func(a: int, b: int) -> bool: return a < b)": "sort_custom",
		"\tvar s: String = JSON.stringify(d)": "JSON",
		"\tvar j: JSON = JSON.new()": "JSON",
		"static var u = 3": "untyped var",
		"@export var u = 3": "untyped var",
		"\tvar a: int = 1; var b = 2": "untyped var b",
		"\tfor\tk\tin items:": "untyped for",
		"static func h(\n\t\ta: int,\n\t\tb) -> void:": "untyped parameter b",
		"static func h(a = 2) -> void:": "untyped parameter",
		"static func h(...rest) -> void:": "untyped parameter",
		"\tvar fn: Callable = func(): return 1": "no return type",
		"func _init():": "no return type",
		"@warning_ignore(\"untyped_declaration\")": "@warning_ignore",
		"\t@warning_ignore(\"integer_division\")": "@warning_ignore",
		"@warning_ignore_start(\"shadowed_global_identifier\")": "@warning_ignore",
		"\tvar t: Texture2D = preload('res://art/sprites/x.png')": "art",
		"\tvar t: Texture2D = preload(\"../../art-baked/x.png\")": "art",
		"\tvar t: Texture2D = load(\"uid://b1x2y3\")": "art",
		"\tvar t: Texture2D = load('uid://b1x2y3')": "art",
		"\tvar w: float = 1.23456789012345678e10": "significant digits",
		"\tvar w: float = 1_000.123_456_789_012_345": "significant digits",
		"\tvar w: float = .1234567890123456789": "significant digits",
		"\tvar w: float = 12345678901234567e3": "significant digits",
		"\tvar w: float = 0.000_000_000_000_000_001": "18 digits",
		"\tvar w: float = 0.000394210163124112": "18 digits",
		"\tvar w: float = 1.0e-300": "10^-301",
		"\tvar w: float = 3.473239844811e-89": "past 10^22",
		"\tvar w: float = 1.0e24": "past 10^22",
		"\tvar w: float = 1.23456789012345e-9": "past 10^22",
		"\tvar w: float = 0.1e24": "past 10^22",
		"\tvar n: float = 99999999999999999999": "past 2^63",
		"\tvar z: float = -0.0": "literal -0",
		"\tcheck_bits(f(x), -0.0)": "literal -0",
		"\tvar z: Array = [NAN, 0.0, - 0.]": "literal -0",
		"\tvar z: float = -0e5": "literal -0",
	}
	for line: String in cases:
		var text: String = good + line + "\n"
		var found: Array[String] = _violations("res://src/core/math/fake_thing.gd", text)
		check(found.size() > 0 and found.any(func(v: String) -> bool: return v.contains(cases[line])),
			"the lint misses %s in: %s (found %s)" % [cases[line], line.strip_edges(), found])
	# What the lint must not flag: method calls and definitions named like Godot's maths, longer names, max/min, banned
	# words in strings (escaped quotes, raw, triple-quoted over lines, &"" and ^"" literals, % formats) and comments,
	# typed declarations of every kind, art loaded by path, the literals Godot reads exactly (measured: at most 15
	# digits, their power of ten within 10^-22..10^22), hex and binary.
	var fine: PackedStringArray = [
		"\tvar y: float = JsMath.round(x) + JsMath.sqrt(x) + JsMath.pow(x, 2.0)",
		"\tvar v: Vector2 = Vector2(x, x).round()",
		"\tvar y: float = super.sin(x) + self.round(x) + Foo.seed(1)",
		"static func round(x: float) -> float:",
		"static  func  sin(x: float) -> float:",
		"\tvar y: float = around(x) + my_round(x) + sinus(x) + rounded(x) + logx(x) + shuffled(arr)",
		"\tvar y: float = maxf(1.0, x) + minf(1.0, x) + max(1, 2) + min(1, 2) + absf(x) + floorf(x)",
		"\tvar s: String = \"round(1) sin(2) randf() **\" + 'it\\'s cos(1)' + \"\\\"round(4)\\\" # not a comment\"",
		"\tvar s: String = \"\"\"cos(\nsqrt(3) var u = 1\nrandf()\"\"\" + '''pow(\n2)'''",
		"\tvar s: String = \"a\\\nround(1) b\"",
		"\tvar s: String = r\"\\d+ round(\" + r'\\'' + \"x\"",
		"\tvar n: StringName = &\"round\"",
		"\tvar p: NodePath = ^\"sin(x)\"",
		"\tvar s: String = \"%s round(%d) %.20f\" % [\"x\", 1, 2.0]",
		"\t# round(x) sort_custom JSON var u = 1 1.0e-300 preload(\"res://art/x.png\")",
		"\tvar y: float = x # sin(x) **",
		"## round(x) var u for k in a: 0.016666666666666666",
		"var u: int = 3",
		"var u := 3",
		"static var u: int = 3",
		"@export var u: float = 3.0",
		"@onready var u: Node2D = null",
		"const U = 3",
		"\tfor k: int in 3:",
		"static func h(a: int, b := 2, c: Array[int] = [], d: Dictionary = {\"k\": 1}) -> void:",
		"static func h(a: int,\n\t\tb: int)\\\n\t\t-> void:",
		"static func h(...rest: Array) -> void:",
		"@warning_ignore(\"unused_parameter\")",
		"\tvar t: Texture2D = load(\"res://art/sprites/x.png\")",
		"\tvar g: GDScript = preload(\"res://src/core/math/curve.gd\")",
		"\tvar w: float = 0.016666666666666 + 1.0e-5 + 1.5E+10 + 12345678901234.5 + 0.00000000000000001",
		"\tvar w: float = 1.0e22 + 1.23456789012345e-8 + 1_000.5 + .5 + 5. + 1.e3",
		"\tvar w: float = 9007199254740992 + 9223372036854775807 + 0x1234567890ABCDEF + 0b1010",
		"\tvar w: float = Vector2(1.5, 2.5).x + arr[1] + x1234567890123456789",
		"\tarr.sort_by(1)",
		"\tStableSort.sort(arr, func(a: int, b: int) -> int: return a - b)",
		"\tvar y: float = x * x",
		"\tvar z: float = x - 0.0 + a[1] - 0.0 + f(x) -0.0 + 10.0 - 0.5",
		"\tvar z: float = JsNumber.from_bits(\"d:8000000000000000\") + -0.5 + -10.0",
	]
	for line: String in fine:
		var found: Array[String] = _violations("res://src/core/math/fake_thing.gd", good + line + "\n")
		check(found.is_empty(), "the lint flags a fine line: %s (found %s)" % [line.strip_edges(), found])
	# A string with an escaped line break keeps every later line in place (a call after it is on its own line).
	var shifted: Array[String] = _violations("res://src/core/math/fake_thing.gd",
		good + "\tvar s: String = \"a\\\nb\"\n\tvar y: float = round(x)\n\treturn y\n")
	var last_line: int = good.count("\n") + 3
	check(shifted.size() == 1 and shifted[0].contains(":%d: bare round" % last_line),
		"a string's escaped line break keeps the line numbers (found %s)" % [shifted])
	# An unclosed string ends at its line (Godot refuses it; the lint does not lose its lines).
	check_eq(_violations("res://src/core/math/fake_thing.gd", good + "\tvar s: String = \"a\n\tvar y: float = round(x)\n").size(), 1,
		"an unclosed string")
	# A line break written as \r\n changes nothing.
	check(_violations("res://src/core/math/fake_thing.gd", good.replace("\n", "\r\n")).is_empty(), "\\r\\n line breaks")
	# Class names: twice, a Godot class, a built-in type, an inner class named like one.
	var seen: Dictionary = {}
	check(_class_violations("res://a.gd", "class_name Good\n", seen).is_empty(), "a fresh class_name")
	check(not _class_violations("res://b.gd", "class_name Good\n", seen).is_empty(), "a class_name used twice")
	for bad: String in ["class_name Curve\n", "class_name Projection\n", "class_name Color\n", "class_name Time\n",
			"class_name Good2\nclass Node:\n\tpass\n", "class_name Good3\n\tclass   Vector2:\n\t\tpass\n"]:
		check(not _class_violations("res://c.gd", bad, seen).is_empty(), "a Godot name: %s" % bad.c_escape())
	check(_class_violations("res://d.gd", "class_name Good4\nvar s: String = \"\"\"\nclass_name Good\nclass Node:\n\"\"\"\nclass Bend:\n\tpass\n", seen).is_empty(),
		"class names in a string and a fresh inner class")
	# A Vector2 is fine in drawing code, not in systems/.
	var vec: String = good.replace("fake_thing", "systems_thing") + "\tvar p: Vector2 = Vector2.ZERO\n"
	check(_violations("res://src/core/math/systems_thing.gd", vec).is_empty(), "Vector2 outside systems/ is allowed")
	var sys: String = good.replace("core/math/fake_thing", "systems/world/fake_thing") + "\tvar p: Vector2 = Vector2.ZERO\n"
	check(_violations("res://src/systems/world/fake_thing.gd", sys).any(func(v: String) -> bool: return v.contains("Vector2")),
		"Vector2 in systems/ is caught")
	for t: String in ["Rect2", "Vector2i", "Transform2D", "PackedVector2Array", "Vector3"]:
		check(_violations("res://src/systems/world/fake_thing.gd", sys.replace("Vector2.ZERO", "%s()" % t).replace(": Vector2", ": " + t)).any(
			func(v: String) -> bool: return v.contains("systems/")), "%s in systems/ is caught" % t)
	# The header names the file's own path.
	check(_violations("res://src/core/math/other.gd", good).any(func(v: String) -> bool: return v.contains("header")),
		"a header naming another file is caught")
	check(_violations("res://src/core/math/fake_thing.gd", good.substr(good.find("\n") + 1)).any(
		func(v: String) -> bool: return v.contains("header")), "a missing header is caught")
	var stub: String = "## STUB until phase 05\n" + good
	check(_violations("res://src/core/math/fake_thing.gd", stub).is_empty(), "a stub's first line")
	# A new file with no TS twin (NEW_FILES) has its own header, and only those files may: FILES.md lists each.
	var new_file: String = NEW_HEADER + " (FILES.md).\n" + good.substr(good.find("\n") + 1)
	check(_violations(NEW_FILES[0], new_file).is_empty(), "a new file's header")
	check(_violations(NEW_FILES[0], good.substr(good.find("\n") + 1)).any(func(v: String) -> bool: return v.contains("header")),
		"a new file without its header is caught")
	check(_violations("res://src/core/app/other_new.gd", new_file).any(func(v: String) -> bool: return v.contains("header")),
		"the new-file header elsewhere is caught")
	# Since the switch-over: a file FILES.md does not map (added since) says what it is in a "## " line; a file FILES.md
	# maps (ported) without its "## Port of" header is still caught.
	var added: String = "## The thing added after the port.\n" + good.substr(good.find("\n") + 1)
	check(_violations("res://src/core/app/added_since.gd", added).is_empty(), "a file added since the switch-over")
	check(_violations("res://src/core/app/added_since.gd", good.substr(good.find("\n") + 1)).any(
		func(v: String) -> bool: return v.contains("header")), "a file added since without its line is caught")
	var ported: String = String(_files_md().get("src/core/app/game.ts", ""))
	check(ported == "res://src/core/app/game.gd", "FILES.md maps game.ts (%s)" % ported)
	check(_violations(ported, added).any(func(v: String) -> bool: return v.contains("header")),
		"a ported file that lost its \"## Port of\" header is caught")
	var files_md: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/godot-port/FILES.md"))
	var new_table: String = files_md.substr(files_md.find("## New files with no TS twin"))
	for p: String in NEW_FILES:
		check(new_table.contains("`" + p.replace("res://", "godot/") + "`"), "FILES.md lists %s as new" % p)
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
	text = text.replace("\r\n", "\n")
	var in_port: bool = path.begins_with("res://src/port/")
	var stripped: Array = _strip(text)
	var code: String = stripped[0]
	var with_strings: String = stripped[1]
	var lines: PackedStringArray = code.split("\n")
	var raw: PackedStringArray = text.split("\n")
	var breaks: PackedInt32Array = _line_breaks(code)
	var skip: Dictionary = {}
	for i: int in raw.size():
		var at: int = raw[i].find("# lint-ok:")
		if at >= 0 and raw[i].substr(at + 10).strip_edges() != "":
			skip[i] = true
	var add: Callable = func(i: int, rule: String) -> void:
		if not skip.has(i):
			out.append("%s:%d: %s: %s" % [path, i + 1, rule, raw[i].strip_edges() if i < raw.size() else ""])
	# Calls, over the whole text: a call may span lines (inside brackets, or after a "\").
	if not in_port:
		for m: RegExMatch in _bare_maths.search_all(code):
			if _func_before.search(code.substr(maxi(0, m.get_start() - 40), mini(40, m.get_start()))) != null:
				continue # a definition (static func round), not a call
			var name_found: String = m.get_string(1)
			if name_found in NO_TWIN:
				add.call(_line_at(breaks, m.get_start()), "bare %s: Godot maths with no TS twin (port the TS arithmetic, JsMath)" % name_found)
			else:
				add.call(_line_at(breaks, m.get_start()), "bare %s (JsMath.%s)" % [name_found, name_found])
		for m: RegExMatch in _power.search_all(code):
			add.call(_line_at(breaks, m.get_start()), "operator ** (JsMath.pow; x ** 2 is x * x)")
	for m: RegExMatch in _bare_random.search_all(code):
		if _func_before.search(code.substr(maxi(0, m.get_start() - 40), mini(40, m.get_start()))) == null:
			add.call(_line_at(breaks, m.get_start()), "Godot's random (SvRandom or Rng)")
	if path != "res://src/port/stable_sort.gd":
		for m: RegExMatch in _sort_custom.search_all(code):
			add.call(_line_at(breaks, m.get_start()), "sort_custom or sort() (StableSort.sort)")
	if not in_port:
		var breaks_s: PackedInt32Array = _line_breaks(with_strings)
		for m: RegExMatch in _warning_ignore.search_all(with_strings):
			for w: String in ERROR_WARNINGS:
				if m.get_string(1).contains(w):
					add.call(_line_at(breaks_s, m.get_start()), "@warning_ignore of %s (an error in project.godot)" % w)
	for i: int in lines.size():
		var line: String = lines[i]
		if path.begins_with("res://src/systems/") and _vector.search(line) != null:
			add.call(i, "Vector2/Rect2 in systems/ (two floats)")
		if not in_port and _json.search(line) != null:
			add.call(i, "JSON outside port/ (JsJson)")
		for m: RegExMatch in _untyped_var.search_all(line):
			add.call(i, "untyped var %s" % m.get_string(1))
		if _untyped_for.search(line) != null:
			add.call(i, "untyped for variable %s" % _untyped_for.search(line).get_string(1))
		if not path.begins_with("res://src/config/"):
			for m: RegExMatch in _float_literal.search_all(line):
				var why: String = _misread(m.get_string(1))
				if why != "":
					add.call(i, "float literal %s %s (Godot may misread it)" % [m.get_string(1), why])
				if _negative_zero(line, m):
					add.call(i, "a literal -0 (GDScript merges a function's 0.0 and -0.0 into one constant: write JsNumber.from_bits(\"d:8000000000000000\"))")
			for m: RegExMatch in _int_literal.search_all(line):
				var digits: String = m.get_string(1).replace("_", "").lstrip("0")
				if digits.length() > 19 or (digits.length() == 19 and digits > "9223372036854775807"):
					add.call(i, "integer literal %s is past 2^63 - 1 (Godot misreads it)" % m.get_string(1))
	var lines_s: PackedStringArray = with_strings.split("\n")
	for i: int in lines_s.size():
		if _art.search(lines_s[i]) != null:
			add.call(i, "art preloaded or by uid (rule 10)")
	# Parameters and return types: each func's parentheses, which may span lines.
	for m: RegExMatch in _func.search_all(code):
		var open_at: int = m.get_end() - 1
		var close_at: int = _matching(code, open_at)
		var line_no: int = _line_at(breaks, m.get_start())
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
		var after: String = code.substr(close_at + 1, 64).replace("\\\n", " ").strip_edges()
		if not after.begins_with("->"):
			add.call(line_no, "no return type for func %s" % m.get_string(1))
	# The header.
	var exempt: bool = false
	for d: String in NO_HEADER:
		exempt = exempt or path.begins_with(d)
	if path in NEW_FILES:
		exempt = true
		if not (raw.size() > 0 and raw[0].begins_with(NEW_HEADER)):
			out.append("%s:1: header: a new file with no TS twin starts with \"%s\"" % [path, NEW_HEADER])
	if path.begins_with("res://src/") and not exempt:
		var first: String = raw[0] if raw.size() > 0 else ""
		# A file added since the switch-over: no TS twin and no FILES.md row; it says what it is in its first line.
		if not _files_md().values().has(path) and not first.begins_with("## Port of src/") \
				and not first.begins_with("## STUB until phase "):
			if not first.begins_with("## ") or first.begins_with(NEW_HEADER):
				out.append("%s:1: header: a file added since the switch-over starts with a \"## \" line saying what it is (not \"%s\")" % [path, NEW_HEADER])
			return out
		var port_line: String = ""
		for k: int in mini(3, raw.size()):
			if raw[k].begins_with("## Port of src/"):
				port_line = raw[k]
				break
		if first.begins_with("## STUB until phase ") and first.substr(20, 1).is_valid_int():
			pass
		elif not first.begins_with("## Port of src/"):
			out.append("%s:1: header: the first line must be \"## Port of src/<path>.ts\" or \"## STUB until phase NN\"" % path)
		if port_line != "":
			var ts: String = port_line.substr(11).get_slice(" ", 0).trim_suffix(":").trim_suffix(",").trim_suffix(".")
			if _godot_path(ts) != path:
				out.append("%s:1: header: %s maps to %s, not this file" % [path, ts, _godot_path(ts)])
	return out

## A file's class names against those seen so far (path by name, filled here): a class_name used twice, a class_name
## or an inner class named like a Godot class or built-in type (Godot refuses those too, with a parse error).
func _class_violations(path: String, text: String, seen: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var code: String = _strip(text.replace("\r\n", "\n"))[0]
	for m: RegExMatch in _class_name.search_all(code):
		var name_found: String = m.get_string(1)
		if seen.has(name_found):
			out.append("class_name %s in %s and %s" % [name_found, seen[name_found], path])
		seen[name_found] = path
		if _is_godot_type(name_found):
			out.append("class_name %s (%s) is a Godot class" % [name_found, path])
	for m: RegExMatch in _inner_class.search_all(code):
		if _is_godot_type(m.get_string(1)):
			out.append("inner class %s (%s) is named like a Godot class" % [m.get_string(1), path])
	return out

## A Godot class (ClassDB: Node, Curve, Input, Time...) or a built-in type (Color, Projection, Vector2...).
func _is_godot_type(type_name: String) -> bool:
	if ClassDB.class_exists(type_name):
		return true
	for t: int in TYPE_MAX:
		if type_string(t) == type_name:
			return true
	return false

## The positions of the line breaks of a text, for _line_at.
func _line_breaks(text: String) -> PackedInt32Array:
	var out: PackedInt32Array = []
	var at: int = text.find("\n")
	while at >= 0:
		out.append(at)
		at = text.find("\n", at + 1)
	return out

## The 0-based line of a position, from _line_breaks.
func _line_at(breaks: PackedInt32Array, pos: int) -> int:
	return breaks.bsearch(pos)

## A float literal of value zero written with a unary minus before it ("-0.0", "(-0.)", "= - 0e3"): GDScript keeps
## one constant for the literals 0.0 and -0.0 of a function (measured in 4.8: whichever comes first wins, a named
## `const` too), so the sign is lost or given to the other. A binary minus (`x - 0.0`) is fine.
func _negative_zero(line: String, m: RegExMatch) -> bool:
	var digits: String = m.get_string(1).to_lower().get_slice("e", 0).replace("_", "").replace(".", "")
	if digits.strip_edges().is_empty() or not digits.replace("0", "").is_empty():
		return false
	var before: String = line.substr(0, m.get_start()).strip_edges(false, true)
	if not before.ends_with("-"):
		return false
	var prev: String = before.substr(0, before.length() - 1).strip_edges(false, true)
	if prev.is_empty():
		return true
	var c: String = prev.substr(prev.length() - 1)
	return not (c == ")" or c == "]" or c == "_" or c.is_valid_identifier() or c.is_valid_int())


## Why Godot's parser may misread a float literal ("" when it reads it exactly as JS does). Measured in phase 01 against
## JS on 18,000 literals: Godot's tokenizer reads the written digits (every zero, "_" apart) as an integer M and moves
## the fraction digits into the exponent (value = M * 10^X); the result is correctly rounded when M has at most 18
## digits, M <= 2^53 and -22 <= X <= 22 (one exact multiply or divide), and is often off otherwise.
func _misread(literal: String) -> String:
	if _significant_digits(literal) > 15:
		return "has more than 15 significant digits"
	var lower: String = literal.to_lower().replace("_", "")
	var mantissa: String = lower.get_slice("e", 0)
	var exponent: int = lower.get_slice("e", 1).to_int() if lower.contains("e") else 0
	var fraction: String = mantissa.get_slice(".", 1) if mantissa.contains(".") else ""
	if mantissa.replace(".", "").length() > 18:
		return "has more than 18 digits written (leading zeros count)"
	var power: int = exponent - fraction.length()
	if power < -22 or power > 22:
		return "is its digits times 10^%d, past 10^22" % power
	return ""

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
					# An escape (in a raw string too, as GDScript reads \" there); an escaped line break is still one.
					keep += text.substr(i, 2)
					if text.substr(i + 1, 1) == "\n":
						code += "\n"
					i += 2
					continue
				if text.substr(i, quote.length()) == quote:
					break
				if text[i] == "\n":
					if not triple:
						break # an unclosed string ends at its line (the loop below keeps the break in both)
					code += "\n"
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
