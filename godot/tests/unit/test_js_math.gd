extends TestCase
## JsMath (godot/src/port/js_math.gd) against the jsmath fixtures (scripts/godot/dump/jsmath.dump.ts, computed in the
## harness's Chromium): JS's exact rules bit for bit (round, trunc, sign, max, min, the 32-bit casts and shifts, %,
## hypot), toFixed as text, and the wrapped functions within check_near's tolerance (README, D8). Each wrapped table
## prints how many samples came out bit-exact and the largest distance in ulps.

func _rows(name: String) -> Array:
	var rows: Variant = Fixtures.load("jsmath/" + name)
	check(rows is Array and (rows as Array).size() > 0, "fixture jsmath/%s" % name)
	return rows if rows is Array else []

func _n(v: Variant) -> float:
	return Fixtures.num(v)

func test_round_trunc_sign_floor_ceil_abs() -> void:
	for c: Array in _rows("round"):
		var x: float = _n(c[0])
		var at: String = "x = %s" % JsNumber.bits(x)
		check_bits(JsMath.round(x), _n(c[1]), "round, " + at)
		check_bits(JsMath.trunc(x), _n(c[2]), "trunc, " + at)
		check_bits(JsMath.sign(x), _n(c[3]), "sign, " + at)
		# Math.floor, ceil and abs are Godot's floorf, ceilf and absf (the same IEEE results).
		check_bits(floorf(x), _n(c[4]), "floor, " + at)
		check_bits(ceilf(x), _n(c[5]), "ceil, " + at)
		check_bits(absf(x), _n(c[6]), "abs, " + at)

func test_max_min() -> void:
	var godot_differs: int = 0
	for c: Array in _rows("max_min"):
		var a: float = _n(c[0])
		var b: float = _n(c[1])
		var at: String = "(%s, %s)" % [JsNumber.bits(a), JsNumber.bits(b)]
		check_bits(JsMath.max(a, b), _n(c[2]), "max" + at)
		check_bits(JsMath.min(a, b), _n(c[3]), "min" + at)
		# maxf and minf agree with JS wherever no NaN and no signed zero meet (the header's rule).
		var same: bool = JsNumber.raw(maxf(a, b)) == JsNumber.raw(_n(c[2])) and JsNumber.raw(minf(a, b)) == JsNumber.raw(_n(c[3]))
		if not same:
			godot_differs += 1
			check(is_nan(a) or is_nan(b) or (a == 0.0 and b == 0.0), "maxf/minf differ from JS on %s" % at)
	check(godot_differs > 0, "the table holds the NaN and signed-zero cases where maxf and minf differ")

func test_int32_casts_and_shifts() -> void:
	for c: Array in _rows("int32"):
		var a: float = _n(c[0])
		var b: float = _n(c[1])
		var s: float = _n(c[2])
		var at: String = "a = %s, b = %s, s = %s" % [JsNumber.bits(a), JsNumber.bits(b), JsNumber.bits(s)]
		check_eq(JsMath.imul(a, b), int(c[3]), "imul, " + at)
		check_eq(JsMath.i32(a), int(c[4]), "| 0, " + at)
		check_eq(JsMath.u32(a), int(c[5]), ">>> 0, " + at)
		check_eq(JsMath.shl(a, s), int(c[6]), "<<, " + at)
		check_eq(JsMath.shr(a, s), int(c[7]), ">>, " + at)
		check_eq(JsMath.ushr(a, s), int(c[8]), ">>>, " + at)

func test_rem() -> void:
	for c: Array in _rows("rem"):
		var a: float = _n(c[0])
		var b: float = _n(c[1])
		check_bits(JsMath.rem(a, b), _n(c[2]), "%s %% %s" % [JsNumber.bits(a), JsNumber.bits(b)])

func test_hypot() -> void:
	for c: Array in _rows("hypot"):
		var args: PackedFloat64Array = PackedFloat64Array()
		for v: Variant in c[0]:
			args.append(_n(v))
		var want: float = _n(c[1])
		var at: String = "hypot%s" % [Array(args).map(func(v: float) -> String: return JsNumber.bits(v))]
		check_bits(JsMath.hypot_n(args), want, at)
		if args.size() == 2:
			check_bits(JsMath.hypot(args[0], args[1]), want, at)
		elif args.size() == 3:
			check_bits(JsMath.hypot3(args[0], args[1], args[2]), want, at)

func test_to_fixed() -> void:
	for c: Array in _rows("to_fixed"):
		var x: float = _n(c[0])
		var n: int = int(c[1])
		if absf(x) >= 1e21 and not is_inf(x):
			# JS writes these in its exponent form ("1e+21"), which the port does not write: an error is logged.
			expect_errors(1, func() -> void: JsMath.to_fixed(x, n), "(%s).toFixed(%d)" % [JsNumber.bits(x), n])
			continue
		check_eq(JsMath.to_fixed(x, n), str(c[2]), "(%s).toFixed(%d)" % [JsNumber.bits(x), n])

func test_to_fixed_up_to_100_digits() -> void:
	# Past 31 decimals String.num stops (at 32 decimals): the port writes the exact decimal from the bits.
	for c: Array in _rows("to_fixed_far"):
		var x: float = _n(c[0])
		var n: int = int(c[1])
		check_eq(JsMath.to_fixed(x, n), str(c[2]), "(%s).toFixed(%d)" % [JsNumber.bits(x), n])
	# JS throws a RangeError outside 0..100: an error, and "".
	expect_errors(1, func() -> void: check_eq(JsMath.to_fixed(1.0, 101), ""))
	expect_errors(1, func() -> void: check_eq(JsMath.to_fixed(1.0, -1), ""))

func test_typed_array_stores() -> void:
	for c: Array in _rows("typed"):
		var x: float = _n(c[0])
		check_eq(JsMath.u8_clamp(x), int(c[1]), "Uint8ClampedArray store of %s" % JsNumber.bits(x))
		check_bits(JsMath.fround(x), _n(c[2]), "Float32Array store of %s" % JsNumber.bits(x))
		check_bits(JsMath.fround(x), _n(c[3]), "Math.fround(%s)" % JsNumber.bits(x))

func test_constants() -> void:
	var c: Dictionary = Fixtures.load("jsmath/consts")
	check_bits(PI, _n(c["PI"]), "Math.PI is GDScript's PI")
	check_bits(JsMath.SQRT2, _n(c["SQRT2"]), "Math.SQRT2")

## The wrapped functions: within 4 ulps (or 1e-12 relative); prints the share of bit-exact samples.
func _wrapped(name: String, f: Callable, args: int = 1) -> void:
	var rows: Array = _rows(name)
	var exact: int = 0
	var worst: int = 0
	for c: Array in rows:
		var got: float
		var want: float
		if args == 1:
			got = f.call(_n(c[0]))
			want = _n(c[1])
		else:
			got = f.call(_n(c[0]), _n(c[1]))
			want = _n(c[2])
		if (is_nan(got) and is_nan(want)) or JsNumber.raw(got) == JsNumber.raw(want):
			exact += 1
			continue
		worst = maxi(worst, JsNumber.ulps(got, want))
		var at: Array = c.slice(0, args).map(func(v: Variant) -> String: return JsNumber.bits(_n(v)))
		check_near(got, want, "%s%s" % [name, at])
	print("     %s: %d samples, %d bit-exact, the others within %d ulp(s)" % [name, rows.size(), exact, worst])

func test_sin() -> void:
	_wrapped("sin", JsMath.sin)

func test_cos() -> void:
	_wrapped("cos", JsMath.cos)

func test_tan() -> void:
	_wrapped("tan", JsMath.tan)

func test_asin() -> void:
	_wrapped("asin", JsMath.asin)

func test_acos() -> void:
	_wrapped("acos", JsMath.acos)

func test_atan() -> void:
	_wrapped("atan", JsMath.atan)

func test_atan2() -> void:
	_wrapped("atan2", JsMath.atan2, 2)

func test_exp() -> void:
	_wrapped("exp", JsMath.exp)

func test_log() -> void:
	_wrapped("log", JsMath.log)

func test_sqrt() -> void:
	# IEEE makes sqrt exact everywhere: every sample bit for bit.
	for c: Array in _rows("sqrt"):
		check_bits(JsMath.sqrt(_n(c[0])), _n(c[1]), "sqrt(%s)" % JsNumber.bits(_n(c[0])))

func test_tanh() -> void:
	_wrapped("tanh", JsMath.tanh)

func test_pow() -> void:
	for c: Array in _rows("pow"):
		# Math.pow and ** are the same function in V8.
		check_bits(_n(c[2]), _n(c[3]), "Math.pow and ** agree in the page")
		var x: float = _n(c[1])
		# V8's exact cases (x ** 2 is x * x, ** 1, ** -1, ** 0.5 the square root) and JS's NaN rules: bit for bit.
		if x == 2.0 or absf(x) == 1.0 or x == 0.5 or x == 0.0 or is_nan(x) or is_inf(x):
			check_bits(JsMath.pow(_n(c[0]), x), _n(c[2]), "pow(%s, %s)" % [JsNumber.bits(_n(c[0])), JsNumber.bits(x)])
	_wrapped("pow", JsMath.pow, 2)

## Not a check: how long a million JsMath.round calls take (written in STATUS.md).
func test_round_speed() -> void:
	var t0: int = Time.get_ticks_usec()
	var acc: float = 0.0
	for k: int in 1000000:
		acc += JsMath.round(float(k) * 0.37 - 1000.0)
	var us: int = Time.get_ticks_usec() - t0
	print("     JsMath.round: 1,000,000 calls in %.1f ms (%.3f us a call)" % [us / 1000.0, us / 1000000.0])
	check(acc != 0.0, "the loop ran")
