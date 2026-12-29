class_name JsMath
extends RefCounted
## JavaScript's Math and number operators where GDScript differs (docs/godot-port/README.md, D8; godot/CLAUDE.md,
## rule 3). GDScript's float is the same IEEE double as a JS number, so + - * / give the same bits; what differs lives
## here, in one place.
##
## Exact, ported (checked bit for bit against fixtures dumped from the TS, godot/tests/unit/test_js_math.gd): `round`
## (halves toward +infinity), `trunc`, `sign`, `max`, `min` (NaN wins, +0 above -0), the 32-bit casts and shifts
## (`i32`, `u32`, `imul`, `shl`, `shr`, `ushr`), `rem` (JS's %), `hypot` (V8's algorithm), `to_fixed`
## (ECMAScript toFixed), and the typed arrays' stores: `u8_clamp` (Uint8ClampedArray) and `fround` (Float32Array).
##
## Wrapped, the platform's maths: `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `exp`, `log`, `sqrt`, `tanh` call
## Godot's built-ins and nothing else, but for JS's domain rule where Godot's differ (asin and acos give NaN outside
## [-1, 1]: Godot's clamp); `pow` adds JS's NaN rules and the exact cases of V8's pow (fdlibm: y = 2 gives
## x * x, so `x ** 2` is exact). Chromium's results may differ by an ulp or two (accepted: compared within 4 ulps).
## Every call of them in godot/src/ goes through here (test_conventions.gd), so an exact version could slot in later.
##
## What src/ uses (grep at phase 01, calls): Math.round 599, max 435, floor 344, min 272, hypot 204, PI 102, abs 98,
## sin 95, cos 51, random 49 (SvRandom), ceil 45, atan2 13, exp 12, imul 10, SQRT2 9, sqrt 7, sign 5, pow 3, tanh 2,
## tan 1, log 1, asin 1; the operator ** 24 (`x ** 2` in most). Math.floor, ceil and abs are Godot's floorf, ceilf and
## absf (the same IEEE results, -0 and NaN included); Math.max and min are maxf and minf only where no NaN and no
## signed zero can reach them (maxf(0.0, -0.0) is -0, JS's Math.max(0, -0) is 0; maxf(NaN, 1.0) is 1): else max/min.
## Number text: toFixed 13 calls (n = 1 to 4: debug states, `+x.toFixed(2)`, and a cache key, stage.ts), String(x)
## and padStart on integers, toString(16) once (color.ts): `to_fixed` here, `JsNumber.to_str` and
## `JsNumber.parse_decimal` (for `+x.toFixed(n)`).

const M32: int = 0xFFFFFFFF
const TWO32: float = 4294967296.0
## Math.SQRT2 (1.4142135623730951), as an exact quotient: Godot's float parser misreads some literals.
const SQRT2: float = 6369051672525773 / 1073741824.0 / 4194304.0
## Math.PI is GDScript's PI (the same double).

# --- Exact ---------------------------------------------------------------------------------------------------------

## Math.round: the nearest integer, halves toward +infinity (-2.5 gives -2, an x in [-0.5, 0) gives -0).
## V8's algorithm: ceil(x), less one when it is more than half above x.
static func round(x: float) -> float:
	var c: float = ceilf(x)
	if c - 0.5 <= x:
		return c
	return c - 1.0

## Math.trunc: toward zero (-0.5 gives -0).
static func trunc(x: float) -> float:
	return ceilf(x) if x < 0.0 else floorf(x)

## Math.sign: 1, -1, or x itself (0, -0, NaN).
static func sign(x: float) -> float:
	if x > 0.0:
		return 1.0
	if x < 0.0:
		return -1.0
	return x

## Math.max of two: NaN if either is NaN; +0 is above -0.
static func max(a: float, b: float) -> float:
	if is_nan(a) or is_nan(b):
		return NAN
	if a == b:
		return b if signbit_of(a) else a
	return a if a > b else b

## Math.min of two: NaN if either is NaN; -0 is below +0.
static func min(a: float, b: float) -> float:
	if is_nan(a) or is_nan(b):
		return NAN
	if a == b:
		return a if signbit_of(a) else b
	return a if a < b else b

## Whether x's sign bit is set (-0 and the negative numbers; a NaN's own bit).
static func signbit_of(x: float) -> bool:
	return JsNumber.raw(x) < 0

## ToUint32 (`x >>> 0`): the integer part of x modulo 2^32, in [0, 2^32); NaN and the infinities give 0.
static func u32(x: float) -> int:
	if is_nan(x) or is_inf(x):
		return 0
	var m: float = fmod(trunc(x), TWO32)
	if m < 0.0:
		m += TWO32
	return int(m)

## ToInt32 (`x | 0`): the integer part of x modulo 2^32, in [-2^31, 2^31).
static func i32(x: float) -> int:
	var u: int = u32(x)
	return u - 0x100000000 if u >= 0x80000000 else u

## An int already in [0, 2^32) as an int32 (the two's complement reading).
static func _signed(u: int) -> int:
	return u - 0x100000000 if u >= 0x80000000 else u

## Math.imul: the low 32 bits of the product of ToInt32(a) and ToInt32(b), as an int32.
static func imul(a: float, b: float) -> int:
	var x: int = u32(a)
	var y: int = u32(b)
	# Split so that no product leaves 64 bits: x < 2^32, each half of y < 2^16.
	var lo: int = x * (y & 0xFFFF)
	var hi: int = ((x * (y >> 16)) & 0xFFFF) << 16
	return _signed((lo + hi) & M32)

## a << b: ToInt32(a) shifted left by ToUint32(b) & 31, as an int32.
static func shl(a: float, b: float) -> int:
	return _signed((u32(a) << (u32(b) & 31)) & M32)

## a >> b: ToInt32(a) shifted right by ToUint32(b) & 31, the sign kept.
static func shr(a: float, b: float) -> int:
	return i32(a) >> (u32(b) & 31)

## a >>> b: ToUint32(a) shifted right by ToUint32(b) & 31, zeros in.
static func ushr(a: float, b: float) -> int:
	return u32(a) >> (u32(b) & 31)

## A store into a Uint8ClampedArray (ToUint8Clamp): NaN gives 0, the rest clamped to [0, 255] and rounded to the
## nearest integer, a tie to the even one (127.5 gives 128, 126.5 gives 126). A PackedByteArray stores what it gets.
static func u8_clamp(x: float) -> int:
	if is_nan(x) or x <= 0.0:
		return 0
	if x >= 255.0:
		return 255
	var f: float = floorf(x)
	if f + 0.5 < x:
		return int(f) + 1
	if x < f + 0.5:
		return int(f)
	return int(f) if int(f) % 2 == 0 else int(f) + 1

## Math.fround, and a store into a Float32Array: the nearest float32 (ties to even), read back as a double.
static var _f32: PackedFloat32Array = PackedFloat32Array([0.0])

static func fround(x: float) -> float:
	_f32[0] = x
	return _f32[0]

## JS's a % b on doubles: the remainder with the sign of the dividend (C's fmod; Godot's posmod differs).
static func rem(a: float, b: float) -> float:
	return fmod(a, b)

## Math.hypot of two (V8's algorithm: the largest magnitude, Infinity before NaN, 0 when all are 0, then a
## Kahan-compensated sum of the squares of each over it, in argument order; sqrt(sum) * max).
static func hypot(a: float, b: float) -> float:
	return hypot_n(PackedFloat64Array([a, b]))

## Math.hypot of three.
static func hypot3(a: float, b: float, c: float) -> float:
	return hypot_n(PackedFloat64Array([a, b, c]))

## Math.hypot of any number of values (V8's MathHypot, src/builtins/math.tq).
static func hypot_n(values: PackedFloat64Array) -> float:
	var n: int = values.size()
	if n == 0:
		return 0.0
	var abs_values: PackedFloat64Array = PackedFloat64Array()
	abs_values.resize(n)
	var one_arg_is_nan: bool = false
	var max_v: float = 0.0
	for i: int in n:
		var value: float = values[i]
		if is_nan(value):
			one_arg_is_nan = true
		else:
			var abs_value: float = absf(value)
			abs_values[i] = abs_value
			if abs_value > max_v:
				max_v = abs_value
	if max_v == INF:
		return INF
	elif one_arg_is_nan:
		return NAN
	elif max_v == 0.0:
		return 0.0
	# Kahan summation to avoid rounding errors; the numbers normalised to the largest to avoid overflow.
	var sum: float = 0.0
	var compensation: float = 0.0
	for i: int in n:
		var m: float = abs_values[i] / max_v
		var summand: float = m * m - compensation
		var preliminary: float = sum + summand
		compensation = (preliminary - sum) - summand
		sum = preliminary
	return sqrt(sum) * max_v

## Number.prototype.toFixed(n), n in 0..100: x's exact value rounded to n decimals, an exact tie going to the larger
## magnitude (where printf, and Godot's String.num, round ties to even); "-" when x < 0 (so -0.4 gives "-0", -0 gives
## "0"); "NaN"; |x| >= 1e21 gives JsNumber.to_str(x). An n outside 0..100 (JS throws a RangeError) logs an error and
## gives "".
## On Windows String.num can round 0.995 to "1.00" and drop low digits of integers above 2^53.
## The usual game values need just one multiply. Up through 10^22 the scale is exact, and below
## 2^52 each half-integer is representable. Rounding the product cannot cross that boundary.
## A product landing exactly on it could have rounded there from either side, so use the bits.
static func to_fixed(x: float, n: int) -> String:
	if n < 0 or n > 100:
		push_error("JsMath.to_fixed: %d digits (JS throws a RangeError outside 0..100)" % n)
		return ""
	if is_nan(x):
		return "NaN"
	if absf(x) >= 1e21:
		return JsNumber.to_str(x)
	var ax: float = absf(x)
	var minus: String = "-" if x < 0.0 else ""
	if n <= 22:
		var scaled: float = ax * JsNumber._pow10[n]
		if scaled < float(1 << 52):
			var lower: float = floorf(scaled)
			var part: float = scaled - lower
			if part != 0.5:
				var digits: String = str(int(lower) + (1 if part > 0.5 else 0))
				if n == 0:
					return minus + digits
				digits = digits.pad_zeros(n + 1)
				return minus + digits.insert(digits.length() - n, ".")
	return minus + _exact_fixed(ax, n)

## ax = M * 2^-k. For positive k, build M * 5^k and put the point k digits from the end.
## For nonpositive k, build the integer M * 2^(-k). Both use base 10^9, low limb first.
static func _exact_fixed(ax: float, n: int) -> String:
	const BASE: int = 1000000000
	if ax == 0.0:
		return _pad("0", n)
	var raw: int = JsNumber.raw(ax)
	var biased: int = (raw >> 52) & 0x7FF
	var mant: int = raw & 0xFFFFFFFFFFFFF
	var k: int = 1074
	if biased > 0:
		mant |= 0x10000000000000
		k = 1075 - biased
	@warning_ignore("integer_division")
	var limbs: PackedInt64Array = PackedInt64Array([mant % BASE, mant / BASE])
	var left: int = absi(k)
	var factor: int = 5 if k > 0 else 2
	while left > 0:
		# 5^13 < 2^31: a limb times it, plus the carry, stays below 2^61.
		var step: int = mini(left, 13)
		var f: int = 1
		for i: int in step:
			f *= factor
		var carry: int = 0
		for i: int in limbs.size():
			var v: int = limbs[i] * f + carry
			limbs[i] = v % BASE
			@warning_ignore("integer_division")
			carry = v / BASE
		while carry > 0:
			limbs.append(carry % BASE)
			@warning_ignore("integer_division")
			carry = carry / BASE
		left -= step
	var digits: String = ""
	for i: int in range(limbs.size() - 1, -1, -1):
		digits += str(limbs[i]).pad_zeros(9)
	if k <= 0:
		return _pad(digits.lstrip("0"), n)
	if digits.length() < k + 1:
		digits = "0".repeat(k + 1 - digits.length()) + digits
	var whole: String = digits.substr(0, digits.length() - k).lstrip("0")
	var frac: String = digits.substr(digits.length() - k)
	if whole.is_empty():
		whole = "0"
	if n >= k:
		return whole + "." + frac + "0".repeat(n - k)
	var kept: String = whole if n == 0 else whole + "." + frac.substr(0, n)
	return _raise_last(kept) if frac[n] >= "5" else kept

## An integer with exactly n decimal places.
static func _pad(s: String, n: int) -> String:
	return s if n == 0 else s + "." + "0".repeat(n)

## The decimal text with its last digit raised by one (carried through nines; "9.9" gives "10.0").
static func _raise_last(s: String) -> String:
	var chars: PackedStringArray = s.split("")
	var k: int = chars.size() - 1
	while k >= 0:
		if chars[k] == ".":
			k -= 1
			continue
		if chars[k] == "9":
			chars[k] = "0"
			k -= 1
			continue
		chars[k] = str(int(chars[k]) + 1)
		return "".join(chars)
	return "1" + "".join(chars)

# --- Wrapped: the platform's maths --------------------------------------------------------------------------------

## Some Windows builds lose the quadrant for very large angles. Once binary64 no
## longer resolves individual radians, use tan's argument reduction. Taking the
## reciprocal in the outer quadrants keeps the square bounded even near a pole.
static func _half_angle(x: float, cosine: bool) -> float:
	var t: float = tan(x * 0.5)
	var outer: bool = absf(t) > 1.0
	if outer:
		t = 1.0 / t
	var square: float = t * t
	if cosine:
		return (square - 1.0 if outer else 1.0 - square) / (1.0 + square)
	return 2.0 * t / (1.0 + square)

static func sin(x: float) -> float:
	# At the end of a half turn Windows also loses low bits in sin(PI - epsilon).
	# The pad animation uses that residual as its resting rotation.
	if absf(absf(x) - PI) < 1e-8 or (absf(x) >= JsNumber.TWO53 and is_finite(x)):
		return _half_angle(x, false)
	return sin(x)

static func cos(x: float) -> float:
	if absf(x) >= JsNumber.TWO53 and is_finite(x):
		return _half_angle(x, true)
	return cos(x)

static func tan(x: float) -> float:
	return tan(x)

## Math.asin: NaN outside [-1, 1] (Godot's asin clamps its argument to [-1, 1] and gives +-PI/2 there).
static func asin(x: float) -> float:
	if absf(x) > 1.0:
		return NAN
	return asin(x)

## Math.acos: NaN outside [-1, 1] (Godot's acos clamps, giving 0 or PI).
static func acos(x: float) -> float:
	if absf(x) > 1.0:
		return NAN
	return acos(x)

static func atan(x: float) -> float:
	return atan(x)

static func atan2(y: float, x: float) -> float:
	return atan2(y, x)

static func exp(x: float) -> float:
	return exp(x)

static func log(x: float) -> float:
	return log(x)

static func sqrt(x: float) -> float:
	return sqrt(x)

static func tanh(x: float) -> float:
	return tanh(x)

## Math.pow and x ** y: JS's rules where C's pow differs (a NaN exponent gives NaN; 1 or -1 to an infinite power gives
## NaN, where C gives 1), V8's exact cases (fdlibm: y = 1 gives x, y = -1 gives 1 / x, y = 2 gives x * x, y = 0.5 gives
## sqrt(x) for x >= +0), then Godot's pow.
static func pow(x: float, y: float) -> float:
	if is_nan(y):
		return NAN
	if y == 0.0:
		return 1.0
	if is_inf(y) and absf(x) == 1.0:
		return NAN
	if y == 1.0:
		return x
	if y == -1.0:
		return 1.0 / x
	if y == 2.0:
		return x * x
	if y == 0.5 and not signbit_of(x) and not is_inf(x):
		return sqrt(x)
	return pow(x, y)
