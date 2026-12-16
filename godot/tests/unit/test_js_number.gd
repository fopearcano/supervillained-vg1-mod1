extends TestCase
## JsNumber (godot/src/port/js_number.gd) against the jsnumber fixtures (scripts/godot/dump/jsnumber.dump.ts):
## to_str gives exactly the TS's String(x) wherever JS writes at most 15 significant digits (every place the game shows
## a number), and otherwise a 17-digit text that JS reads back to x; parse_decimal is Number(text)
## bit for bit; the d: helpers round-trip random bit patterns over every exponent.

## Significant digits of a JS number text (sign, point and leading zeros apart; exponent forms do not occur here).
func _significant(t: String) -> int:
	var digits: String = t.replace("-", "").replace(".", "").lstrip("0")
	if "." in t:
		return digits.length()
	return digits.rstrip("0").length()

func test_to_str() -> void:
	var rows: Array = Fixtures.load("jsnumber/to_str")
	var short: int = 0
	var long: int = 0
	var long_as_js: int = 0
	for c: Array in rows:
		var x: float = Fixtures.num(c[0])
		var js: String = c[1]
		var got: String = JsNumber.to_str(x)
		# Integers below 1e21 always as JS writes them (the fewest digits that read back, up to 17).
		if js in ["NaN", "Infinity", "-Infinity"] or _significant(js) <= 15 or (x == floorf(x) and absf(x) < 1e21):
			short += 1
			check_eq(got, js, "String(%s)" % JsNumber.bits(x))
		else:
			long += 1
			# JS's own text, or a 17-digit text JS itself reads back to x (toPrecision breaks an exact tie upward,
			# printf to even).
			if got == js:
				long_as_js += 1
			else:
				check(got in (c[2] as Array), "the 17-digit text of %s: %s, not one of %s (JS writes %s)" % [JsNumber.bits(x), got, c[2], js])
	print("     to_str: %d values as JS writes them; %d needing 16 or 17 digits, %d of them as JS writes them, the others a 17-digit text JS reads back to x" % [short, long, long_as_js])
	check(long > 0, "the table holds values needing 16 or 17 digits")

func test_to_str_outside_its_range_logs_an_error() -> void:
	# The 17-digit text of 1.5e-7 (JS writes "1.5e-7"), with an error logged.
	expect_errors(1, func() -> void: check(JsNumber.to_str(1.5e-7).begins_with("0.000000149999999"), "17 digits"))
	expect_errors(1, func() -> void: JsNumber.to_str(-1e21))

func test_parse_decimal() -> void:
	for c: Array in Fixtures.load("jsnumber/parse"):
		check_bits(JsNumber.parse_decimal(c[0]), Fixtures.num(c[1]), "Number(%s)" % c[0])
	# toFixed and back, as the debug states do (`+x.toFixed(2)`).
	check_bits(JsNumber.parse_decimal(JsMath.to_fixed(2.345, 2)), 2.35)
	expect_errors(1, func() -> void: JsNumber.parse_decimal("1.2345678901234567"))
	# Not a plain decimal: an error each (Number() gives NaN, or reads a form the port does not).
	for bad: String in ["--5", "-+5", "+5", "1e5", "", "-", ".", "1.2.3", " 5", "0x10", "9007199254740993"]:
		expect_errors(1, func() -> void: JsNumber.parse_decimal(bad), "Number(\"%s\")" % bad)

func test_bits_round_trip() -> void:
	var nans: int = 0
	for c: Array in Fixtures.load("jsnumber/bits"):
		var s: String = "d:" + str(c[2])
		var x: float = JsNumber.from_bits(s)
		if c[3]:
			nans += 1
			check(is_nan(x), "%s is a NaN" % s)
			continue
		check_eq(JsNumber.bits(x), s)
		var raw: int = JsNumber.raw(x)
		check_eq((raw >> 32) & 0xFFFFFFFF, int(c[0]), "high word of " + s)
		check_eq(raw & 0xFFFFFFFF, int(c[1]), "low word of " + s)
	check(nans > 0, "NaN patterns in the table")
	expect_errors(1, func() -> void: check(is_nan(JsNumber.from_bits("d:12")), "a bad text gives NaN"))
	# A sign is not a hex digit (is_valid_hex_number would take it).
	for bad: String in ["d:-123456789abcdef", "d:+123456789abcdef", "d:0x23456789abcdef", "x:0123456789abcdef"]:
		expect_errors(1, func() -> void: check(is_nan(JsNumber.from_bits(bad)), "%s gives NaN" % bad))
	check_bits(JsNumber.from_bits("d:3FF0000000000000"), 1.0, "upper-case hex digits")

func test_ulps() -> void:
	check_eq(JsNumber.ulps(1.0, 1.0), 0)
	# -0 made at run time: GDScript merges the literals 0.0 and -0.0 of one function into one constant (godot/CLAUDE.md,
	# rule 3).
	check_eq(JsNumber.ulps(JsNumber.from_bits("d:8000000000000000"), 0.0), 0)
	check_eq(JsNumber.ulps(1.0, 1.0000000000000002), 1)
	# The smallest subnormals, from their bits (Godot's parser reads the literal 5e-324 as 0).
	check_eq(JsNumber.ulps(JsNumber.from_bits("d:8000000000000001"), JsNumber.from_bits("d:0000000000000001")), 2)
	check_eq(JsNumber.ulps(NAN, NAN), 0)
	check_eq(JsNumber.ulps(NAN, 1.0), 0x7FFFFFFFFFFFFFFF)
	check_eq(JsNumber.ulps(-INF, INF), 0x7FFFFFFFFFFFFFFF, "saturates")
