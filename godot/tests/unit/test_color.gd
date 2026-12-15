## Tests of godot/src/core/util/color.gd (ColorUtil), the port of src/core/util/color.ts, which has no TS test.
extends TestCase
## A few direct cases, then the color fixtures (scripts/godot/dump/color.dump.ts, computed in the harness's Chromium):
## mixHex, lerpColor, rgba (in call order: its cache keyed by `hex + a`), hex and alphaOf tables. Only integer
## arithmetic, + - * and Math.round make these results: every one must be exact (check_bits, string equality).

# --- Direct cases ---------------------------------------------------------------------------------------------------

func test_rgba_packs_abgr() -> void:
	check_eq(ColorUtil.rgba("#ff8040"), 0xff4080ff)
	check_eq(ColorUtil.rgba("#ff8040", 0), 0x004080ff)
	check_eq(ColorUtil.rgba("#000000", 128), 0x80000000)
	# a & 255: 256 is 0, -1 is 255, 127.5 is 127.
	check_eq(ColorUtil.rgba("#102030", 256), 0x00302010)
	check_eq(ColorUtil.rgba("#102030", -1), 0xff302010)
	check_eq(ColorUtil.rgba("#102030", 127.5), 0x7f302010)
	check_eq(ColorUtil.CLEAR, 0)

func test_rgba_reads_malformed_strings_as_parseint_does() -> void:
	# parseInt('zz', 16) is NaN, and NaN << 16 is 0.
	check_eq(ColorUtil.rgba("#ff00zz", 0), 0x000000ff)
	# Only the first '#' goes: "#ff0000" then reads '#f' as NaN for red.
	check_eq(ColorUtil.rgba("##ff0000z", 0), 0x00000000 | (0xf0 << 8) | (0x00 << 16))

func test_mix_hex_mixes_and_rounds_halves_up() -> void:
	check_eq(ColorUtil.mix_hex("#000000", "#ffffff", 0.5), "#808080")
	check_eq(ColorUtil.mix_hex("#ff0000", "#0000ff", 0.0), "#ff0000")
	check_eq(ColorUtil.mix_hex("#ff0000", "#0000ff", 1.0), "#0000ff")

func test_mix_hex_writes_a_negative_value_as_js_does() -> void:
	# t outside [0, 1]: the blue channel is -5, v is -5, its text "-5", padded in front to "0000-5".
	check_eq(ColorUtil.mix_hex("#000005", "#000000", 2.0), "#0000-5")
	# Every channel -127 (255 - 382.5 rounded up): v is -127, "-7f", padded to "000-7f".
	check_eq(ColorUtil.mix_hex("#ffffff", "#000000", 1.5), "#000-7f")
	# NaN mixes to 0 (NaN << 16 is 0).
	check_eq(ColorUtil.mix_hex("#ffffff", "#123456", NAN), "#000000")

func test_hex_and_alpha_of() -> void:
	check_bits(ColorUtil.hex("#ffe23a"), 16769594.0)
	check(is_nan(ColorUtil.hex("#")), "hex('#') is NaN")
	check(is_nan(ColorUtil.hex("#zz")), "hex('#zz') is NaN")
	check_bits(ColorUtil.hex("#1g"), 1.0)
	check_bits(ColorUtil.hex("#-0"), -0.0)
	check_bits(ColorUtil.hex("# \t0xff"), 255.0)
	check_eq(ColorUtil.alpha_of(ColorUtil.rgba("#123456", 200)), 200)
	check_eq(ColorUtil.alpha_of(-1.0), 255)

func test_lerp_color() -> void:
	check_eq(ColorUtil.lerp_color(0x000000, 0xffffff, 0.5), 0x808080)
	check_eq(ColorUtil.lerp_color(0xff0000, 0x00ff00, 0.25), 0xbf4000)

# --- The fixtures ---------------------------------------------------------------------------------------------------

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("color/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture color/%s" % name)
	return rows if rows is Array else []

func test_fixture_mix_hex() -> void:
	var n: int = 0
	for c: Array in _rows("mix_hex"):
		var got: String = ColorUtil.mix_hex(c[0], c[1], Fixtures.num(c[2]))
		if got != c[3]:
			check_eq(got, c[3], "mixHex(%s, %s, %s)" % [c[0], c[1], JsNumber.bits(Fixtures.num(c[2]))])
		n += 1
	check(n > 3000, "mix_hex cases: %d" % n)

func test_fixture_lerp_color() -> void:
	var n: int = 0
	for c: Array in _rows("lerp_color"):
		var a: float = Fixtures.num(c[0])
		var b: float = Fixtures.num(c[1])
		var t: float = Fixtures.num(c[2])
		var got: float = ColorUtil.lerp_color(a, b, t)
		if JsNumber.raw(got) != JsNumber.raw(Fixtures.num(c[3])):
			check_bits(got, Fixtures.num(c[3]), "lerpColor(%s, %s, %s)" % [JsNumber.bits(a), JsNumber.bits(b), JsNumber.bits(t)])
		n += 1
	check(n > 2000, "lerp_color cases: %d" % n)

## In the TS's call order: the cache (keyed by hex + a) makes a later call return an earlier one's value when their
## texts join to the same key. The static cache is cleared first: the fixture's malformed keys are ones no game colour
## makes, and a well-formed key gives the same value whoever cached it.
func test_fixture_rgba() -> void:
	ColorUtil._parse_cache.clear()
	var n: int = 0
	for c: Array in _rows("rgba"):
		var got: int = ColorUtil.rgba(c[0]) if c[1] == null else ColorUtil.rgba(c[0], Fixtures.num(c[1]))
		var want: float = Fixtures.num(c[2])
		if float(got) != want:
			check_bits(float(got), want, "rgba(%s, %s)" % [c[0], str(c[1])])
		n += 1
	check(n > 1200, "rgba cases: %d" % n)

func test_fixture_hex() -> void:
	var n: int = 0
	for c: Array in _rows("hex"):
		var got: float = ColorUtil.hex(c[0])
		var want: float = Fixtures.num(c[1])
		if not (is_nan(got) and is_nan(want)) and JsNumber.raw(got) != JsNumber.raw(want):
			check_bits(got, want, "hex(%s)" % c[0])
		n += 1
	check(n > 600, "hex cases: %d" % n)

func test_fixture_alpha_of() -> void:
	var n: int = 0
	for c: Array in _rows("alpha_of"):
		var x: float = Fixtures.num(c[0])
		var got: int = ColorUtil.alpha_of(x)
		if got != int(c[1]):
			check_eq(got, int(c[1]), "alphaOf(%s)" % JsNumber.bits(x))
		n += 1
	check(n > 1000, "alpha_of cases: %d" % n)
