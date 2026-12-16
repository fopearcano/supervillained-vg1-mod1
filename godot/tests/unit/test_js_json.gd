extends TestCase
## JsJson (godot/src/port/js_json.gd), Godot-only (no TS twin, as test_js_math.gd): JSON.stringify and JSON.parse
## against Chromium (scripts/godot/dump/jsjson.dump.ts).
## - `jsjson/stringify`: each value rebuilt from the fixture and written by JsJson: the same text as JSON.stringify's.
##   Every value whose numbers are integers must give the very text (the rule the files rely on); a value with other
##   numbers must give a text that reads back to the same doubles (README, D8: 17 significant digits at most, read back
##   within an ulp; no exact number text is needed). Its text is most often JS's too; it differs where Godot's
##   String.num_scientific gives other digits than JS's shortest ones (measured: 3 of the corpus's values, the double
##   1e23 written "9.999999999999999e+22", 984730841591954.2 as "...954.3", 719185.612630099 with a 16th digit): the
##   count is printed and held under 1 %.
## - `jsjson/parse`: what JSON.parse gives or refuses, the same: refused texts FAILED, values equal (numbers within
##   check_near: JsJson reads past Clinger's fast path through Godot's parser, within an ulp; -0 kept), keys in JS's order.
## Plus the cases the fixtures cannot hold: keys built in another order (index keys first), non-String keys, int,
## StringName, packed arrays, to_json(), what JSON.stringify leaves out or refuses, deep nesting, ToNumber.

func _has_fraction(v: Variant) -> bool:
	match typeof(v):
		TYPE_FLOAT:
			var x: float = v
			return not (is_finite(x) and x == floorf(x) and absf(x) <= JsJson.TWO53) or (x == 0.0 and JsMath.signbit_of(x))
		TYPE_ARRAY:
			for x: Variant in v:
				if _has_fraction(x):
					return true
		TYPE_DICTIONARY:
			for k: Variant in v:
				if _has_fraction(v[k]):
					return true
	return false

func test_stringify_matches_json_stringify() -> void:
	var rows: Variant = Fixtures.load("jsjson/stringify")
	check(rows != null, "fixture jsjson/stringify")
	if rows == null:
		return
	var integer_only: int = 0
	var differ: int = 0
	for row: Array in rows:
		var v: Variant = row[0]
		var want: String = row[1]
		var got: String = JsJson.stringify(v)
		if got == want:
			if not _has_fraction(v):
				integer_only += 1
			continue
		if not _has_fraction(v):
			check(false, "integer-only %s: got %s, expected %s" % [str(v), got, want])
			continue
		differ += 1
		# The same doubles once read back (JsJson.parse: exact on the fast path, else within an ulp).
		check(_same_doubles(JsJson.parse(got), JsJson.parse(want)), "%s reads back to the doubles of %s" % [got, want])
	print("     jsjson: %d texts, %d integer-only, %d with fractions written otherwise" % [(rows as Array).size(), integer_only, differ])
	check(differ * 100 < (rows as Array).size(), "%d texts with fractions differ from JSON.stringify's" % differ)
	check(integer_only > 100, "%d integer-only cases" % integer_only)

func _same_doubles(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT:
			return TestCase.near(a, b)
		TYPE_ARRAY:
			if (a as Array).size() != (b as Array).size():
				return false
			for k: int in (a as Array).size():
				if not _same_doubles(a[k], b[k]):
					return false
			return true
		TYPE_DICTIONARY:
			if (a as Dictionary).keys() != (b as Dictionary).keys():
				return false
			for k: Variant in a:
				if not _same_doubles(a[k], b[k]):
					return false
			return true
	return a == b

func test_parse_matches_json_parse() -> void:
	var rows: Variant = Fixtures.load("jsjson/parse")
	check(rows != null, "fixture jsjson/parse")
	if rows == null:
		return
	var refused: int = 0
	for row: Array in rows:
		var text: String = row[0]
		var ok: bool = row[1]
		var got: Variant = JsJson.parse(text)
		if not ok:
			refused += 1
			check(JsJson.failed(got), "JSON.parse refuses %s; JsJson gave %s" % [text.c_escape(), str(got)])
			continue
		check(not JsJson.failed(got), "JSON.parse reads %s; JsJson refused it" % text.c_escape())
		var want: Variant = row[2]
		check(_exact_json(got, want), "%s: got %s, expected %s" % [text.c_escape(), str(got), str(want)])
	check(refused > 40, "%d refused texts" % refused)

## Values equal with numbers within check_near (and -0 told from 0), dictionaries' keys in the same order.
func _exact_json(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT:
			var x: float = a
			var y: float = b
			return TestCase.near(x, y) and JsMath.signbit_of(x) == JsMath.signbit_of(y)
		TYPE_ARRAY:
			if (a as Array).size() != (b as Array).size():
				return false
			for k: int in (a as Array).size():
				if not _exact_json(a[k], b[k]):
					return false
			return true
		TYPE_DICTIONARY:
			if (a as Dictionary).keys() != (b as Dictionary).keys():
				return false
			for k: Variant in a:
				if not _exact_json(a[k], b[k]):
					return false
			return true
	return a == b

func test_numbers_on_the_fast_path_are_exact() -> void:
	for t: String in ["0.1", "0.7", "0.25", "123.456", "-0.5", "1e22", "1e23", "4.35", "0.016666666666666666", "9007199254740992"]:
		var x: Variant = JsJson.parse(t)
		check(typeof(x) == TYPE_FLOAT, t)
	check_bits(JsJson.parse("0.1"), 1.0 / 10.0)
	check_bits(JsJson.parse("0.7"), 7.0 / 10.0)
	check_bits(JsJson.parse("123.456"), 123456.0 / 1000.0)
	check_bits(JsJson.parse("1e23"), 1e22 * 10.0)
	# -0 made at run time: GDScript merges the literals 0.0 and -0.0 of one function into one constant (the first
	# written), so a function never writes both.
	var nz: float = JsNumber.from_bits("d:8000000000000000")
	check_bits(JsJson.parse("-0"), nz)
	check_bits(JsJson.parse("-0.0e5"), nz)
	check_bits(JsJson.parse("1e400"), INF)
	check_bits(JsJson.parse("-1e400"), -INF)
	check_bits(JsJson.parse("1e-400"), 0.0)

func test_stringify_cases_the_fixtures_cannot_hold() -> void:
	# Keys built in another order: JS writes the array indices first, ascending.
	check_eq(JsJson.stringify({"b": 1.0, "2": 2.0, "a": 3.0, "0": 0.0, "10": 10.0, "01": 1.0}), "{\"0\":0,\"2\":2,\"10\":10,\"b\":1,\"a\":3,\"01\":1}")
	# Keys that are no Strings: as JS's String(key).
	check_eq(JsJson.stringify({1: "a", 2.5: "b", &"name": "c", true: "d"}), "{\"1\":\"a\",\"2.5\":\"b\",\"name\":\"c\",\"true\":\"d\"}")
	# ints, StringNames, packed arrays.
	check_eq(JsJson.stringify([1, -7, &"sn", PackedFloat64Array([0.5, 2.0]), PackedStringArray(["x"]), PackedInt32Array([3])]),
		"[1,-7,\"sn\",[0.5,2],[\"x\"],[3]]")
	# toJSON: an object with to_json() is written as what it returns (Settings).
	var s: Settings = Settings.new()
	check_eq(JsJson.stringify(s), JsJson.stringify(s.to_json()))
	check(JsJson.stringify(s).begins_with("{\"muted\":false,\"music\":0.7,"), JsJson.stringify(s))
	# undefined: left out of an object, null in an array, "" at the top.
	var f: Callable = func() -> void: pass
	check_eq(JsJson.stringify({"a": 1.0, "f": f, "b": 2.0}), "{\"a\":1,\"b\":2}")
	check_eq(JsJson.stringify([1.0, f]), "[1,null]")
	check_eq(JsJson.stringify(f), "")
	# A cycle: JSON.stringify throws; "" here, at any depth, and the stack is left clean for the next call.
	var a: Array = [1.0]
	a.append({"inner": a})
	check_eq(JsJson.stringify(a), "")
	check_eq(JsJson.stringify({"x": [a]}), "")
	(a[1] as Dictionary).clear()
	a.clear()
	# The same container twice is no cycle.
	var shared: Array = [1.0]
	check_eq(JsJson.stringify([shared, shared, {"s": shared}]), "[[1],[1],{\"s\":[1]}]")
	# A value with no JSON twin logs an error (a port bug) and counts as undefined.
	expect_errors(1, func() -> void: check_eq(JsJson.stringify([Vector2(1, 2)]), "[null]"))
	# Strings: JS's escapes, lowercase \u00xx, non-ASCII as it is.
	check_eq(JsJson.stringify("a\"b\\c\nd\u0001\u000b\u001f\u007fé😀"), "\"a\\\"b\\\\c\\nd\\u0001\\u000b\\u001f\u007fé😀\"")
	# Numbers as JS writes them.
	for c: Array in [[0.0, "0"], [JsNumber.from_bits("d:8000000000000000"), "0"], [3.0, "3"], [-3.0, "-3"], [0.5, "0.5"], [NAN, "null"], [INF, "null"], [-INF, "null"],
			[1e21, "1e+21"], [1e-7, "1e-7"], [1.5e-7, "1.5e-7"], [1e-6, "0.000001"], [1e20, "100000000000000000000"],
			[JsJson.TWO53 * 2.0, "18014398509481984"], [123456789.0, "123456789"], [1.0 / 3.0, "0.3333333333333333"],
			[JsNumber.from_bits("d:0000000000000001"), "5e-324"], [JsNumber.from_bits("d:7fefffffffffffff"), "1.7976931348623157e+308"]]:
		check_eq(JsJson.number_text(c[0]), c[1], "number %s" % JsNumber.bits(c[0]))

func test_parse_keeps_js_semantics() -> void:
	# A repeated key keeps its first place and its last value; index keys come first.
	var d: Variant = JsJson.parse("{\"b\":1,\"a\":2,\"b\":3,\"7\":4}")
	check_eq((d as Dictionary).keys(), ["7", "b", "a"])
	check_eq(d["b"], 3.0)
	# Escapes: \u with surrogate pairs; a lone surrogate becomes U+FFFD.
	check_eq(JsJson.parse("\"\\ud83d\\ude00\\u00e9\\/\""), "😀é/")
	check_eq(JsJson.parse("\"x\\ud800y\""), "x�y")
	# Deep nesting needs no recursion.
	var deep: String = "[".repeat(3000) + "1" + "]".repeat(3000)
	var v: Variant = JsJson.parse(deep)
	var depth: int = 0
	while v is Array:
		v = (v as Array)[0]
		depth += 1
	check_eq(depth, 3000)
	check_eq(v, 1.0)
	# Nothing is logged for a refused text.
	expect_errors(0, func() -> void: check(JsJson.failed(JsJson.parse("{oops")), "refused"))
	check(not JsJson.failed(JsJson.parse("\"JsJson.FAILED\"")), "a String that reads like the sentinel is no failure")

func test_to_number_is_js_to_number() -> void:
	var cases: Array = [[null, 0.0], [true, 1.0], [false, 0.0], [2.5, 2.5], [" 12 ", 12.0], [" 7\n", 7.0], ["", 0.0], ["   ", 0.0],
		["0x10", 16.0], ["0X1f", 31.0], ["0o17", 15.0], ["0b101", 5.0], ["1e3", 1000.0], ["+5", 5.0], [".5", 0.5], ["5.", 5.0],
		["-2.5e-1", -0.25], ["Infinity", INF], ["-Infinity", -INF], ["+Infinity", INF], [[], 0.0], [[3.0], 3.0], [["5"], 5.0],
		[[null], 0.0], [[[4.0]], 4.0]]
	for c: Array in cases:
		check_bits(JsJson.to_number(c[0]), c[1], "ToNumber(%s)" % str(c[0]))
	for bad: Variant in ["abc", "-0x5", "1_0", "0x", "1e", "e5", ".", "infinity", "1 2", [1.0, 2.0], {"a": 1.0}, {}, "0b2", "0o8"]:
		check(is_nan(JsJson.to_number(bad)), "ToNumber(%s) is NaN" % str(bad))
	# -0 made at run time (GDScript merges this function's 0.0 and -0.0 literals).
	check_bits(JsJson.to_number("-0"), JsNumber.from_bits("d:8000000000000000"))
